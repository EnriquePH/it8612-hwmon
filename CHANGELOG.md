# Changelog

All notable changes to this project are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.4.1] - 2026-12-18

No change in what the driver reads: documentation, licensing and tooling.

### Added

- REUSE 3.3: an SPDX licence and copyright header in every file that takes
  comments, `REUSE.toml` for the rest (and for the template's `Makefile`),
  and the licence text in `LICENSES/`; `make lint`, and so CI, runs
  `reuse lint` before checkpatch.
- README: what the HP 2B35 BIOS (module `SmartFan`) writes to the chip:
  base addresses, tachometers, temperature modes (temperature 3 from the
  APU over SB-TSI), automatic PWM and fan curves.
- README: what the HP 2B35 firmware's ACPI code does with the chip. It
  reserves the ports, has no operation region on the environment
  controller (no resource conflict), and uses the configuration ports only
  for device status and suspend and resume. The `0x4e` enter key appears in
  that code too.

### Changed

- `make dkms-install` builds a scratch copy before it touches DKMS: if the
  build fails, the installed version is kept, also when reinstalling the same
  version.
- CI takes `checkpatch.pl` from the kernel tag `v6.12` instead of `master`, so
  a change upstream cannot turn it red.
- `CITATION.cff`: the author is Enrique Pérez Herrero (was ENERGYCODE).

## [0.4.0] - 2026-12-08

### Changed

- The README shows three badges (build, tested kernel, licence).
- A fan whose counter changes on every one of the three reads returns `-EAGAIN` instead of a value
  that may mix two counts.
- The temperature register is read as a raw byte: `0x80` (no sensor) is checked before it is taken
  as a signed value.
- `make dkms-install` removes other versions only after the new one has installed, and can be run
  again for the same version (it no longer fails in `dkms add`).
- `make release` rejects a version that is not `x.y.z`, also sets it in `CITATION.cff` and checks
  that every file has it.
- CONTRIBUTING asks for the driver and kernel versions and the log of a reload.
- README: `ignore_resource_conflict` only skips the ACPI check; the ports must still be free.

### Added

- `make dkms-purge` removes every version of the module from DKMS.

## [0.3.1] - 2026-11-27

### Changed

- README: install the kernel headers metapackage (`linux-headers-amd64`, `linux-headers-generic`), not
  `linux-headers-$(uname -r)`, so that DKMS can rebuild the module for the next kernel.
- `make dkms-install` warns if no kernel headers metapackage is installed.

## [0.3.0] - 2026-11-24

### Changed

- Fan counts are read again if the chip updates the counter between its two byte reads.
- `force_id` only applies to ITE chips (ID `0x86xx` or `0x87xx`) and logs a warning; a base address of
  `0xfff8` (unset) is rejected; ignoring an ACPI conflict logs a warning.
- `read` rejects attributes the driver does not provide; register masks and constants have names; the
  rpm conversion is a function of its own.
- CI: `actions/checkout@v5` (Node 24).

### Documentation

- README: what is checked on the HP 2B35 and what is inferred from the IT87 family; Linux 6.4 or later.

## [0.2.0] - 2026-11-22

### Added

- Continuous integration (GitHub Actions): build, `W=1` and `checkpatch.pl --strict` on Ubuntu, and a `W=1` build
  against the Debian 13 kernel headers, on every push.
- `CONTRIBUTING.md` (how to report a board) and a Troubleshooting section in the README.

### Changed

- `make dkms-install` removes any other installed version of the module first, so upgrading is one command;
  the README explains how to upgrade.

### Fixed

- A fan count of `0` is now reported as no data (`N/A`), as in `it87`, instead of 0 rpm; `0xffff` still reads 0 rpm.

## [0.1.0] - 2026-11-21

### Added

- Read-only hwmon driver for the ITE IT8612E Super I/O (chip ID `0x8612`): `temp1_input`–`temp3_input` and
  `fan1_input`–`fan3_input`, found through the Super I/O configuration space; disabled tachometers are hidden.
- DKMS support (`dkms.conf`, `make dkms-install`, `make dkms-remove`).
- Sensor labels for the HP 2B35 board (`sensors.d/hp-2b35.conf`).
- Build with `make build` (`make` lists the targets: `lint` runs `checkpatch.pl`, `test` builds with `W=1`); the
  kernel build is described in `Kbuild`.

[Unreleased]: https://github.com/EnriquePH/it8612-hwmon/compare/v0.4.1...HEAD
[0.4.1]: https://github.com/EnriquePH/it8612-hwmon/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/EnriquePH/it8612-hwmon/compare/v0.3.1...v0.4.0
[0.3.1]: https://github.com/EnriquePH/it8612-hwmon/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/EnriquePH/it8612-hwmon/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/EnriquePH/it8612-hwmon/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/EnriquePH/it8612-hwmon/releases/tag/v0.1.0
