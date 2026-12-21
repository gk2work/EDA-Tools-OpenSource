# Changelog

All notable changes to **eda-tools-opensource** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-21

### Changed
- Re-architected all installer and verification scripts from scratch around a shared helper module (`lib/common.sh`) with unified logging, workspace validation, Homebrew detection, and repository helpers.
- Added defensive `validate_workspace()` checks for `LABROOT` rejecting empty values, relative paths, traversal segments, `$HOME`, and system directories before any filesystem modification.
- Switched analog SKY130 launchers to non-destructive helper binaries (`xschem-sky130`, `magic-sky130`) on both macOS and Linux so system and Homebrew-managed executables remain untouched.
- Updated `Makefile`, `eda-tools`, and Homebrew formula to package and install `lib/common.sh`.
- Rewrote `README.md` around upstream project docs and the `eda-tools` CLI.

## [1.0.0] - 2026-12-21

### Added
- Initial packaged release with `eda-tools` CLI wrapper, `Makefile`, Homebrew formula, MIT license, and cross-platform scripts for macOS, Ubuntu, and WSL2.
