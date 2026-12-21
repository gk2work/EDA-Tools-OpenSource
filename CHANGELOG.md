# Changelog

All notable changes to **eda-tools-opensource** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed
- Removed `.github/workflows/ci.yml` so verification runs locally via `make test` with no GitHub Actions billing or scheduled workflows.
- Documented local verification status in `README.md` and `CONTRIBUTING.md`.

## [1.2.0] - 2026-12-21

### Changed
- Adopted standard CLI repository layout: `bin/eda-tools`, `lib/common.sh`, `scripts/{openlane,analog,digital,verify}.sh`, `tests/test_suite.sh`, `Formula/`, and `.github/`.
- Updated `Makefile` and Homebrew formula to install `bin/`, `lib/`, and `scripts/` cleanly.

### Added
- Automated test suite (`tests/test_suite.sh`) covering syntax, CLI contract, `LABROOT` guards, staged install resolution, and Homebrew formula syntax.
- GitHub Actions CI matrix (`.github/workflows/ci.yml`) testing on `ubuntu-latest` and `macos-latest` with ShellCheck and archive verification.
- Repository standards: `CONTRIBUTING.md`, `SECURITY.md`, `.editorconfig`, `.shellcheckrc`, structured issue templates, and PR template.

## [1.1.0] - 2026-12-21

### Changed
- Re-architected all installer and verification scripts around a shared helper module (`lib/common.sh`).
- Added defensive `validate_workspace()` checks for `LABROOT`.
- Switched SKY130 launchers to non-destructive helpers (`xschem-sky130`, `magic-sky130`).

## [1.0.0] - 2026-12-21

### Added
- Initial packaged release with `eda-tools` CLI wrapper, `Makefile`, Homebrew formula, MIT license, and cross-platform scripts for macOS, Ubuntu, and WSL2.
