# EDA-Tools-OpenSource

[![Release](https://img.shields.io/github/v/release/gk2work/EDA-Tools-OpenSource)](https://github.com/gk2work/EDA-Tools-OpenSource/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platforms](https://img.shields.io/badge/Platforms-macOS%20%7C%20Linux%20%7C%20WSL2-brightgreen.svg)](#supported-platforms)
[![Local Tests](https://img.shields.io/badge/Local%20Tests-30%20passed-brightgreen.svg)](#local-verification)

Modular, cross-platform CLI package for provisioning and verifying an open-source **VLSI / ASIC RTL-to-GDSII** toolchain on **macOS** (Apple Silicon & Intel), **Ubuntu Linux**, and **WSL2**.

---

## Quick Start

### Homebrew (macOS & Linux)

```bash
git clone https://github.com/gk2work/EDA-Tools-OpenSource.git
cd EDA-Tools-OpenSource
brew install --formula ./Formula/eda-tools-opensource.rb
eda-tools verify
```

### Release Tarball (`make install`)

```bash
curl -LO https://github.com/gk2work/EDA-Tools-OpenSource/releases/download/v1.2.0/eda-tools-opensource-1.2.0.tar.gz
curl -LO https://github.com/gk2work/EDA-Tools-OpenSource/releases/download/v1.2.0/eda-tools-opensource-1.2.0.tar.gz.sha256
shasum -a 256 -c eda-tools-opensource-1.2.0.tar.gz.sha256
tar -xzf eda-tools-opensource-1.2.0.tar.gz
cd eda-tools-opensource-1.2.0
make install
```

*(Override destination with `make install PREFIX=/custom/path`; remove with `make uninstall`.)*

---

## Usage

```bash
eda-tools verify                           # Report installed tools, versions & SKY130 PDK paths
eda-tools install openlane                 # Set up Docker + OpenLane + `openlane` launcher
eda-tools install analog                   # Build Ngspice/OpenTimer/Xschem/Magic/Netgen + SKY130
eda-tools install digital                  # Install digital RTL-to-GDSII toolchain
eda-tools install digital --skip-openroad  # Linux: skip native OpenROAD & OpenSTA builds
eda-tools install digital --build-openroad # macOS: opt into native OpenROAD & OpenSTA builds
eda-tools install all                      # Run openlane, analog, and digital installers
eda-tools path                             # Print path to packaged scripts and libraries
eda-tools --version                        # Print version
```

### Architecture

```mermaid
flowchart LR
    CLI["bin/eda-tools"] --> LIB["lib/common.sh"]
    CLI --> OL["scripts/openlane.sh"]
    CLI --> AN["scripts/analog.sh"]
    CLI --> DG["scripts/digital.sh"]
    CLI --> VF["scripts/verify.sh"]
    OL --> LIB
    AN --> LIB
    DG --> LIB
    VF --> LIB
```

### Non-Destructive Launchers Created
- `openlane` — Runs OpenLane via `make mount` with a per-user workspace (`~/openlane-workspace`).
- `xschem-sky130` — Launches Xschem in `~/xschem-sky130` with the SKY130B `xschemrc`.
- `magic-sky130` — Launches Magic VLSI in `~/magic-sky130` with `sky130B.magicrc`.

*(Existing system and Homebrew-managed `xschem` / `magic` binaries are never overwritten.)*

---

## Supported Platforms

| Platform | Package Manager | Default `LABROOT` |
| :--- | :--- | :--- |
| macOS (Apple Silicon `arm64`) | Homebrew (`/opt/homebrew`) + XQuartz + Docker Desktop | `~/eda-lab` |
| macOS (Intel `x86_64`) | Homebrew (`/usr/local`) + XQuartz + Docker Desktop | `~/eda-lab` |
| Ubuntu 22.04 / 24.04 LTS & VirtualBox | APT + Docker Engine CE | `/labroot` |
| WSL2 (Windows 10/11) | APT + Docker Engine CE | `/labroot` |

Override the workspace directory with `LABROOT=/path/to/dir`. `validate_workspace()` rejects empty paths, relative paths, traversal segments, `$HOME`, and system directories.

---

## Tool Matrix

| Category | Tools |
| :--- | :--- |
| **Digital RTL & Simulation** | [Yosys](https://github.com/YosysHQ/yosys), [Verilator](https://github.com/verilator/verilator), [Icarus Verilog](https://github.com/steveicarus/iverilog), [GTKWave](https://github.com/gtkwave/gtkwave), RISC-V GCC |
| **Physical Design & Timing** | [OpenLane](https://github.com/The-OpenROAD-Project/OpenLane), [OpenROAD](https://github.com/The-OpenROAD-Project/OpenROAD), [OpenSTA](https://github.com/parallaxsw/OpenSTA), [OpenTimer](https://github.com/OpenTimer/OpenTimer), [KLayout](https://www.klayout.de/) |
| **Analog / Custom IC** | [Ngspice](https://ngspice.sourceforge.io/), [Xschem](https://github.com/StefanSchippers/xschem), [Magic VLSI](https://github.com/RTimothyEdwards/magic), [Netgen](https://github.com/RTimothyEdwards/netgen) |
| **PDK** | [SKY130 OpenPDKs](https://github.com/RTimothyEdwards/open_pdks) |

---

## Repository Layout

```text
EDA-Tools-OpenSource/
├── bin/
│   └── eda-tools                      # CLI entrypoint
├── lib/
│   └── common.sh                      # Shared logging, OS, safety & repo helpers
├── scripts/
│   ├── openlane.sh                    # OpenLane + Docker setup
│   ├── analog.sh                      # Analog IC tools + SKY130 OpenPDKs setup
│   ├── digital.sh                     # Digital RTL-to-GDSII toolchain setup
│   └── verify.sh                      # Environment verification report
├── Formula/
│   └── eda-tools-opensource.rb        # Homebrew formula
├── tests/
│   └── test_suite.sh                  # Automated test suite
├── .github/
│   ├── ISSUE_TEMPLATE/                # Bug & feature forms
│   └── pull_request_template.md
├── .editorconfig
├── .shellcheckrc
├── Makefile
├── VERSION
├── CHANGELOG.md
├── CONTRIBUTING.md
├── SECURITY.md
├── LICENSE
└── README.md
```

---

<details>
<summary><strong>Platform Notes &amp; Hardware Guidelines</strong></summary>

### macOS
- Install Xcode Command Line Tools (`xcode-select --install`) and [Homebrew](https://brew.sh).
- Log out and back in once after **XQuartz** installs; enable *"Allow connections from network clients"* in XQuartz Preferences → Security if launching GUI apps inside Docker.
- **OpenROAD & OpenSTA** are skipped by default on macOS because rolling Homebrew libraries often drift; use `eda-tools install openlane` (Docker) or opt in with `--build-openroad`.
- For a single-archive prebuilt digital bundle on macOS, see [YosysHQ OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build).
- Homebrew installs `riscv64-elf-gcc` on macOS (vs. `riscv64-unknown-elf-gcc` on Ubuntu).

### Ubuntu / WSL2
- Windows 11 WSL2 includes **WSLg**; Windows 10 requires an X server (e.g., VcXsrv or Xming) with `export DISPLAY=:0`.
- After `eda-tools install openlane`, log out and back in so your session picks up the `docker` group.
- Pin a Verilator release on Linux with `VERILATOR_TAG=v5.xxx eda-tools install digital`.

### Hardware Guidelines
| Resource | Minimum | Recommended |
| :--- | :--- | :--- |
| CPU | 4 cores | 8+ cores / Apple M-series Pro+ |
| RAM | 8 GB | 16 GB+ |
| Disk | 100 GB free | 150 GB free |
| Python | 3.10+ | 3.11+ |

</details>

---

## Local Verification

This repository intentionally uses **local verification** instead of GitHub Actions or scheduled CI workflows (zero hosted CI usage/billing). Run `make test` locally before pushing changes or cutting a release and update the status below:

| Date | Platform | Command | Result |
| :--- | :--- | :--- | :--- |
| 2026-12-21 | macOS (`Darwin arm64`) | `make test` | **30 passed, 0 failed** |
| 2026-12-21 | macOS (`Darwin arm64`) | `make dist` | **OK** (`tar.gz` + `.sha256` built) |

*(Checks cover `bash -n` syntax on all scripts, CLI contracts, `LABROOT` path guards, staged `DESTDIR` install + `eda-tools verify`, and `ruby -c` on the Homebrew formula. Earlier Ubuntu ShellCheck pass confirmed zero warnings after `744f5f8`.)*

---

## Contributing, Security & License

- Contributions welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) and run `make test` before opening a PR.
- Report vulnerabilities privately via [SECURITY.md](SECURITY.md).
- Maintained by **Gautam Kumar** ([@gk2work](https://github.com/gk2work)) under the [MIT License](LICENSE). Provided **as is**, without warranty of any kind.

---

## Tags

`#EDA` `#VLSI` `#ASIC` `#ASICDesign` `#ChipDesign` `#RTLtoGDSII` `#OpenSourceEDA` `#OpenSourceVLSI` `#OpenLane` `#OpenROAD` `#SKY130` `#OpenPDKs` `#Yosys` `#Verilator` `#IcarusVerilog` `#GTKWave` `#OpenSTA` `#OpenTimer` `#RISCV` `#MagicVLSI` `#Xschem` `#Ngspice` `#Netgen` `#KLayout` `#Verilog` `#SystemVerilog` `#StaticTimingAnalysis` `#PhysicalDesign` `#AnalogICDesign` `#DigitalDesign` `#macOS` `#AppleSilicon` `#Ubuntu` `#Linux` `#WSL2` `#Homebrew` `#Docker`
