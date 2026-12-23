# Changelog

All notable changes are recorded here following
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-12-23

### Added

- Bash CLI with a guided menu, read-only diagnostics and dry-run previews.
- A1843 International English ISO configuration and generic Apple keyboard
  detection, Bluetooth pairing guidance and UPower battery reporting.
- GNOME list merging, system-wide Apple driver settings, private backups,
  retryable initramfs updates, restore and uninstall.
- Isolated regression tests, CI, security guidance and hardware test plan.

### Fixed

- Recognize a paired, connected Bluetooth A1843 by vendor `004C` and
  product `026C`. Detection and configuration now work without USB when
  BlueZ supplies these IDs. Added a regression test for the observed
  Bluetooth modalias and a 100% battery reading.

### Security

- Removed personal identifiers and fixed-device connection behavior from
  the original script. Added input, snapshot and driver file checks.
