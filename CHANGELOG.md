# Changelog

All notable changes to **EDA-Tools-OpenSource** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-21

### Added
- Cross-platform **OpenLane** installer (`openlaneinstall.sh`) supporting macOS (Apple Silicon `arm64` & Intel `x86_64`), Ubuntu 22.04/24.04, VirtualBox, and WSL2.
- Cross-platform **Analog Design & SKY130 OpenPDKs** installer (`pdk.sh`) for Ngspice, OpenTimer, Xschem, Magic VLSI, Netgen, and SKY130 PDK, plus `xschem-sky130` and `magic-sky130` launcher helpers.
- Unified **Digital RTL-to-GDSII** installer (`install_digital.sh`) for Yosys, Verilator, Icarus Verilog, GTKWave, KLayout, RISC-V GCC, OpenROAD, and OpenSTA with `--skip-openroad` and `--build-openroad` options.
- Cross-platform verification utility (`verify.sh`) reporting installed tool locations, versions, and SKY130 PDK paths.
- Unified `eda-tools` CLI wrapper (`install`, `verify`, `--version`, `--help`).
- `Makefile` for packaging (`make dist`), system installation (`make install` / `make uninstall`), and validation (`make test`).
- Homebrew formula (`Formula/eda-tools-opensource.rb`) for package installation on macOS and Linux.
- MIT License (`LICENSE`).
