# Changelog

All notable changes are recorded here following
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
[Semantic Versioning](https://semver.org/).

## [Unreleased]

Target milestone **0.1.0**.

### Added

- Bash CLI with a guided menu, read-only diagnostics and dry-run previews.
- A1843 International English ISO configuration and generic Apple keyboard
  detection, Bluetooth pairing guidance and UPower battery reporting.
- GNOME list merging, system-wide Apple driver settings, private backups,
  retryable initramfs updates, restore and uninstall.
- Isolated regression tests, CI, security guidance and hardware test plan.

### Security

- Removed personal identifiers and fixed-device connection behavior from
  the original script. Added input, snapshot and driver file checks.
