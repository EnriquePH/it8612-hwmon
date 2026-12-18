# SPDX-License-Identifier: GPL-2.0-or-later
# SPDX-FileCopyrightText: 2026 Enrique Pérez Herrero
# Project-specific make settings and targets (the repo owns this file).
# The Makefile (managed by the template) includes it first; any *_CMD set here
# is what its target runs (empty = not applicable). Extra targets: add "## help".

MODULE_VERSION := 0.4.1

# Kernel to build against (the running one by default)
KVER ?= $(shell uname -r)
KDIR ?= /lib/modules/$(KVER)/build
KBUILD := $(MAKE) -C $(KDIR) M=$(CURDIR)

# checkpatch.pl from the kernel tree; set CHECKPATCH=/path/to/linux/scripts/checkpatch.pl
CHECKPATCH ?= $(firstword $(wildcard $(KDIR)/scripts/checkpatch.pl) \
	$(shell command -v checkpatch.pl 2>/dev/null))

BUILD_CMD := $(KBUILD) modules
CLEAN_CMD := $(KBUILD) clean
# lint: licence headers (REUSE 3.3), then kernel coding style, without
# the kernel tree
REUSE := $(shell command -v uvx >/dev/null && echo uvx reuse || echo pipx run reuse)
LINT_CMD := $(REUSE) lint -q && \
	if [ -n "$(CHECKPATCH)" ]; then \
	$(CHECKPATCH) --no-tree --strict -f it8612.c; \
	else echo "checkpatch.pl not found: make lint CHECKPATCH=/path/to/linux/scripts/checkpatch.pl"; exit 1; fi
# test: no unit tests for a hardware driver; build with extra warnings (W=1) and fail on any compiler
# warning in the source or modpost warning (not on kbuild's notes about the toolchain, e.g. a different gcc)
WARNING_RE := \.[ch]:[0-9]+:[0-9]+: warning:|WARNING: modpost
TEST_CMD := out=$$($(KBUILD) W=1 modules 2>&1) || { echo "$$out"; exit 1; }; echo "$$out"; ! grep -Eq '$(WARNING_RE)' <<<"$$out"
# release: check the version format, set it in the source, dkms.conf,
# CITATION.cff and here, then check that every file has it
VERSION_CMD := [[ "$(VERSION)" =~ ^[0-9]+\.[0-9]+\.[0-9]+$$ ]] || \
		{ echo "VERSION must be x.y.z, got '$(VERSION)'"; exit 1; }; \
	sed -i 's/MODULE_VERSION("[^"]*")/MODULE_VERSION("$(VERSION)")/' it8612.c && \
	sed -i 's/^PACKAGE_VERSION=.*/PACKAGE_VERSION="$(VERSION)"/' dkms.conf && \
	sed -i 's/^version: .*/version: $(VERSION)/' CITATION.cff && \
	sed -i 's/^MODULE_VERSION := .*/MODULE_VERSION := $(VERSION)/' project.mk && \
	grep -q 'MODULE_VERSION("$(VERSION)")' it8612.c && \
	grep -qx 'PACKAGE_VERSION="$(VERSION)"' dkms.conf && \
	grep -qx 'version: $(VERSION)' CITATION.cff && \
	grep -qx 'MODULE_VERSION := $(VERSION)' project.mk || \
		{ echo "The version was not set in every file"; exit 1; }

DKMS_SRC := /usr/src/it8612-$(MODULE_VERSION)

.PHONY: dkms-install dkms-remove dkms-purge

# Versions of it8612 registered in DKMS on this machine (shell code)
DKMS_VERSIONS = $$(dkms status -m it8612 2>/dev/null | \
	sed -n 's|^it8612/\([^,:]*\).*|\1|p' | sort -u)

dkms-install: ## Install with DKMS (as root); other versions are removed only after this one installs
	@# Build a scratch copy first: if it fails, DKMS is left as it was
	@tmp=$$(mktemp -d) && \
	trap '[ -d "$$tmp" ] && rm -rf -- "$$tmp"' EXIT && \
	cp it8612.c Kbuild "$$tmp"/ && \
	out=$$($(MAKE) -C $(KDIR) M="$$tmp" modules 2>&1) || \
		{ echo "$$out"; echo "it8612 does not build: DKMS not changed"; \
		exit 1; }
	@if [ -n "$$(dkms status -m it8612 -v $(MODULE_VERSION) 2>/dev/null)" ]; then \
		echo "Reinstalling it8612 $(MODULE_VERSION)"; \
		dkms remove -m it8612 -v $(MODULE_VERSION) --all; \
	fi
	rm -rf $(DKMS_SRC)
	mkdir -p $(DKMS_SRC)
	cp it8612.c Kbuild Makefile project.mk dkms.conf $(DKMS_SRC)/
	dkms add -m it8612 -v $(MODULE_VERSION)
	dkms install -m it8612 -v $(MODULE_VERSION)
	@for v in $(DKMS_VERSIONS); do \
		if [ "$$v" != "$(MODULE_VERSION)" ]; then \
			echo "Removing it8612 $$v"; \
			dkms remove -m it8612 -v "$$v" --all && rm -rf "/usr/src/it8612-$$v"; \
		fi; \
	done
	@if command -v dpkg-query >/dev/null && ! dpkg-query -W -f='$${db:Status-Abbrev} $${Package}\n' 'linux-headers-*' 2>/dev/null \
		| awk '$$1 == "ii" && $$2 !~ /[0-9]+\.[0-9]+/ { found = 1 } END { exit !found }'; then \
		echo "WARNING: no kernel headers metapackage (linux-headers-amd64, linux-headers-generic...) is installed:"; \
		echo "         DKMS will not rebuild it8612 for the next kernel. Install the one for your distribution."; \
	fi

dkms-remove: ## Remove this version from DKMS (as root)
	dkms remove -m it8612 -v $(MODULE_VERSION) --all
	rm -rf $(DKMS_SRC)

dkms-purge: ## Remove every version of it8612 from DKMS (as root)
	@for v in $(DKMS_VERSIONS); do \
		echo "Removing it8612 $$v"; \
		dkms remove -m it8612 -v "$$v" --all && rm -rf "/usr/src/it8612-$$v"; \
	done
