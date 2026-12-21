# EDA-Tools-OpenSource

[![Release](https://img.shields.io/github/v/release/gk2work/EDA-Tools-OpenSource)](https://github.com/gk2work/EDA-Tools-OpenSource/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platforms](https://img.shields.io/badge/Platforms-macOS%20%7C%20Linux%20%7C%20WSL2-brightgreen.svg)](#supported-platforms)

A lightweight, modular CLI package for provisioning and verifying an open-source **VLSI / ASIC RTL-to-GDSII** toolchain on **macOS** (Apple Silicon & Intel), **Ubuntu Linux**, and **WSL2**.

All scripts are structured around a shared utility module (`lib/common.sh`) and follow the official upstream build and package guidelines for each tool.

---

## Supported Platforms

| Platform | Package Manager | Default Workspace (`LABROOT`) |
| :--- | :--- | :--- |
| macOS (Apple Silicon `arm64`) | Homebrew (`/opt/homebrew`) + XQuartz + Docker Desktop | `~/eda-lab` |
| macOS (Intel `x86_64`) | Homebrew (`/usr/local`) + XQuartz + Docker Desktop | `~/eda-lab` |
| Ubuntu 22.04 / 24.04 LTS & VirtualBox | APT + Docker Engine CE | `/labroot` |
| WSL2 (Windows 10/11) | APT + Docker Engine CE | `/labroot` |

Override the workspace directory on any command with `LABROOT=/path/to/workspace`. Paths are validated to prevent accidental writes to `$HOME` or system directories.

---

## Tool Matrix

| Category | Tools |
| :--- | :--- |
| **Digital RTL & Simulation** | [Yosys](https://github.com/YosysHQ/yosys), [Verilator](https://github.com/verilator/verilator), [Icarus Verilog](https://github.com/steveicarus/iverilog), [GTKWave](https://github.com/gtkwave/gtkwave), RISC-V GCC |
| **Physical Design & Timing** | [OpenLane](https://github.com/The-OpenROAD-Project/OpenLane), [OpenROAD](https://github.com/The-OpenROAD-Project/OpenROAD), [OpenSTA](https://github.com/parallaxsw/OpenSTA), [OpenTimer](https://github.com/OpenTimer/OpenTimer), [KLayout](https://www.klayout.de/) |
| **Analog / Custom IC** | [Ngspice](https://ngspice.sourceforge.io/), [Xschem](https://github.com/StefanSchippers/xschem), [Magic VLSI](https://github.com/RTimothyEdwards/magic), [Netgen](https://github.com/RTimothyEdwards/netgen) |
| **PDK** | [SKY130 OpenPDKs](https://github.com/RTimothyEdwards/open_pdks) |

---

## Installation

### Homebrew (macOS & Linux)

```bash
git clone https://github.com/gk2work/EDA-Tools-OpenSource.git
cd EDA-Tools-OpenSource
brew install --formula ./Formula/eda-tools-opensource.rb
```

### Release Tarball (`make install`)

```bash
curl -LO https://github.com/gk2work/EDA-Tools-OpenSource/releases/download/v1.1.0/eda-tools-opensource-1.1.0.tar.gz
curl -LO https://github.com/gk2work/EDA-Tools-OpenSource/releases/download/v1.1.0/eda-tools-opensource-1.1.0.tar.gz.sha256
shasum -a 256 -c eda-tools-opensource-1.1.0.tar.gz.sha256
tar -xzf eda-tools-opensource-1.1.0.tar.gz
cd eda-tools-opensource-1.1.0
make install
```

Set `PREFIX=/custom/path` to change the installation root, and `make uninstall` to remove it.

---

## Usage

```bash
eda-tools verify                          # Report installed tools, versions, and SKY130 PDK paths
eda-tools install openlane                # Set up Docker + OpenLane + `openlane` launcher
eda-tools install analog                  # Build Ngspice/OpenTimer/Xschem/Magic/Netgen + SKY130 PDK
eda-tools install digital                 # Install digital RTL-to-GDSII toolchain
eda-tools install digital --skip-openroad # Linux: skip native OpenROAD & OpenSTA builds
eda-tools install digital --build-openroad # macOS: opt into native OpenROAD & OpenSTA builds
eda-tools install all                     # Run openlane, analog, and digital installers sequentially
eda-tools --version                       # Show package version
eda-tools path                            # Print path to packaged installer modules
```

### Launcher Helpers Created
- `openlane` — Starts OpenLane via `make mount` using a per-user workspace at `~/openlane-workspace`.
- `xschem-sky130` — Launches Xschem in `~/xschem-sky130` with the SKY130B `xschemrc`.
- `magic-sky130` — Launches Magic VLSI in `~/magic-sky130` with `sky130B.magicrc`.

*(System and Homebrew-managed `xschem` and `magic` binaries are never overwritten.)*

---

## Platform Notes

### macOS
- Install Xcode Command Line Tools (`xcode-select --install`) and [Homebrew](https://brew.sh).
- For GUI tools (Magic, Xschem, Docker X11 forwarding), log out and back in once after **XQuartz** installs, and enable *"Allow connections from network clients"* in XQuartz Preferences → Security if launching GUI apps inside Docker.
- **OpenROAD & OpenSTA** are skipped by default on macOS because rolling Homebrew libraries often drift; use `eda-tools install openlane` (Docker) or opt in with `--build-openroad`.
- For prebuilt macOS binaries of many digital tools in a single archive, see [YosysHQ OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build).
- The RISC-V compiler formula on macOS installs `riscv64-elf-gcc` (vs. `riscv64-unknown-elf-gcc` on Ubuntu).

### Ubuntu / WSL2
- Windows 11 WSL2 includes **WSLg** out of the box. Windows 10 users need an X server (e.g., VcXsrv or Xming) with `export DISPLAY=:0`.
- After `eda-tools install openlane`, log out and back in so your session picks up the `docker` group.
- Pin a different Verilator version on Linux with `VERILATOR_TAG=v5.xxx eda-tools install digital`.

---

## Repository Layout

```text
EDA-Tools-OpenSource/
├── eda-tools                        # Unified CLI entrypoint
├── lib/
│   └── common.sh                    # Shared logging, OS, workspace guard, and tool-check helpers
├── openlaneinstall.sh               # OpenLane + Docker setup
├── pdk.sh                           # Analog IC tools + SKY130 OpenPDKs setup
├── install_digital.sh               # Digital RTL-to-GDSII toolchain setup
├── verify.sh                        # Environment verification report
├── Makefile                         # test / verify / install / uninstall / dist targets
├── Formula/
│   └── eda-tools-opensource.rb      # Homebrew formula
├── VERSION
├── CHANGELOG.md
├── LICENSE
└── README.md
```

---

## Hardware Guidelines

| Resource | Minimum | Recommended |
| :--- | :--- | :--- |
| CPU | 4 cores | 8+ cores / Apple M-series Pro+ |
| RAM | 8 GB | 16 GB+ |
| Disk | 100 GB free | 150 GB free |
| Python | 3.10+ | 3.11+ |

---

## Author & License

Created and maintained by **Gautam Kumar** ([@gk2work](https://github.com/gk2work)).  
Licensed under the [MIT License](LICENSE). Provided **as is**, without warranty of any kind — review scripts before running them on your system.

---

## Tags

`#EDA` `#VLSI` `#ASIC` `#ASICDesign` `#ChipDesign` `#RTLtoGDSII` `#OpenSourceEDA` `#OpenSourceVLSI` `#OpenLane` `#OpenROAD` `#SKY130` `#OpenPDKs` `#Yosys` `#Verilator` `#IcarusVerilog` `#GTKWave` `#OpenSTA` `#OpenTimer` `#RISCV` `#MagicVLSI` `#Xschem` `#Ngspice` `#Netgen` `#KLayout` `#Verilog` `#SystemVerilog` `#StaticTimingAnalysis` `#PhysicalDesign` `#AnalogICDesign` `#DigitalDesign` `#macOS` `#AppleSilicon` `#Ubuntu` `#Linux` `#WSL2` `#Homebrew` `#Docker`
