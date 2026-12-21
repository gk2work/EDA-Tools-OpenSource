# EDA-Tools-OpenSource

Automated, cross-platform installation scripts for **Open-Source VLSI and EDA tools** on **macOS** (Apple Silicon & Intel) and **Linux** (Ubuntu 22.04/24.04, VirtualBox, and WSL2).

This repository provides ready-to-use shell scripts to install, configure, and verify an open-source ASIC design environment covering RTL design, simulation, synthesis, physical design, analog design, static timing analysis, LVS/DRC verification, and **SKY130 OpenPDKs** support.

---

## Supported Platforms

* **macOS** (Apple Silicon `arm64` & Intel `x86_64`) via Homebrew + XQuartz + Docker Desktop
* **Ubuntu 22.04 LTS / Ubuntu 24.04 LTS** (Native & VirtualBox)
* **WSL2** (Windows Subsystem for Linux)
* **Multi-user Linux Lab Systems**

---

## Supported Tools

### Digital Design & Verification
* **Yosys** – RTL synthesis
* **Verilator** – Fast Verilog/SystemVerilog simulation
* **Icarus Verilog** (`iverilog`) – Verilog simulation
* **GTKWave** – Waveform viewer
* **OpenSTA** – Static Timing Analysis
* **OpenTimer** – Timing analysis
* **RISC-V Toolchain** (`riscv64-elf-gcc` on macOS / `riscv64-unknown-elf-gcc` on Linux)

### Physical Design & Layout
* **OpenROAD** – Automated RTL-to-GDSII physical design
* **OpenLane** – Complete containerized RTL-to-GDSII flow
* **KLayout** – GDSII/OASIS layout viewer and editor

### Analog / Custom IC Design
* **Magic VLSI** – Layout editor, DRC & extraction
* **Xschem** – Schematic capture
* **Ngspice** – SPICE circuit simulation
* **Netgen** – LVS verification

### PDK Support
* **SKY130 OpenPDKs**

---

## Repository Structure

```text
EDA-Tools-OpenSource/
├── openlaneinstall.sh    # OpenLane + Docker + SKY130 setup (macOS & Linux/WSL2)
├── pdk.sh                # Analog tools + OpenTimer + SKY130 OpenPDKs (macOS & Linux/WSL2)
├── install_digital.sh    # Digital RTL-to-GDSII tools (macOS & Linux/WSL2)
├── verify.sh             # Cross-platform tool & PDK verification script
├── .gitignore
└── README.md
```

---

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/gk2work/EDA-Tools-OpenSource.git
cd EDA-Tools-OpenSource
```

### 2. Ensure Scripts Are Executable

```bash
chmod +x *.sh
```

*(On WSL2/Linux, if you copied files from Windows with CRLF line endings, run `dos2unix *.sh`.)*

### 3. Platform Prerequisites

#### macOS
1. Install **Xcode Command Line Tools**:
   ```bash
   xcode-select --install
   ```
2. Install **Homebrew** if not already installed: <https://brew.sh>
3. The scripts use `~/eda-lab` as the default workspace root (no writable `/labroot` required on modern macOS). Override with `LABROOT=/path/to/dir` if desired.
4. For GUI X11 tools (Magic, Xschem, Ngspice plots, Docker GUI), install **XQuartz** (handled automatically by the scripts) and log out/in once after installing it.

#### Ubuntu / VirtualBox / WSL2
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y git curl ca-certificates dos2unix
```
The scripts default to `/labroot` as the workspace root (override with `LABROOT=/path/to/dir`).

---

## Installation Scripts

### 1. OpenLane Environment (`openlaneinstall.sh`)

```bash
./openlaneinstall.sh
```

**What it sets up:**
* Docker (Docker Desktop on macOS, Docker Engine CE on Linux/WSL2)
* OpenLane repository & CI example designs
* SKY130 PDK support (via OpenLane `make` & `make test`)
* Cross-platform `openlane` launcher command (architecture-aware for both `arm64` and `x86_64`)

> **macOS note:** Ensure **Docker Desktop** is launched and running before running the build/test step.

---

### 2. Analog Design & SKY130 PDK (`pdk.sh`)

```bash
./pdk.sh
```

**What it installs:**
* **Ngspice** (Homebrew on macOS; built from source on Linux)
* **OpenTimer**
* **Xschem**
* **Magic VLSI**
* **Netgen**
* **OpenPDKs (SKY130)**
* Convenience launchers:
  * `xschem-sky130` & `magic-sky130` on **both macOS and Linux** (preserves Homebrew-managed `xschem` and `magic` binaries on macOS)
  * Interactive `xschem` and `magic` menu launchers on **Linux**

---

### 3. Digital RTL-to-GDSII Flow Tools (`install_digital.sh`)

```bash
./install_digital.sh
```

**Optional flags:**
* `--skip-openroad` *(Linux)* – Install core digital tools without compiling OpenROAD/OpenSTA from source
* `--build-openroad` *(macOS)* – Attempt native source builds of OpenROAD and OpenSTA (disabled by default on macOS because Homebrew dependency updates frequently conflict; Docker/OpenLane is recommended on macOS)
* `--help` – Show usage information

**What it installs:**
* **Yosys**
* **Verilator**
* **Icarus Verilog** (`iverilog`)
* **GTKWave** (uses `randomplum/gtkwave` tap on macOS with graceful fallback guidance)
* **KLayout** (Cask on macOS; `apt` package on Linux)
* **RISC-V GCC Toolchain** (`riscv64-elf-gcc` on macOS; `gcc-riscv64-unknown-elf` on Linux)
* **OpenROAD** & **OpenSTA** (native Bazel/CMake builds on Linux; optional on macOS)

---

### 4. Verify Installation (`verify.sh`)

```bash
./verify.sh
```

Checks installation status, binary locations, versions, Docker availability, and SKY130 PDK paths across macOS and Linux.

---

## Manual Verification Commands

```bash
yosys -V
verilator --version
iverilog -V
gtkwave --version
klayout -v
ngspice --version
magic --version
xschem --version
netgen -v
openroad -version
sta -version
openlane
```

*(On macOS, check the RISC-V compiler with `riscv64-elf-gcc --version`; on Linux, `riscv64-unknown-elf-gcc --version`.)*

---

## Recommended System Requirements

| Component | Minimum | Recommended |
| :--- | :--- | :--- |
| **OS** | macOS 13+ / Ubuntu 22.04 LTS / WSL2 | macOS 14+ / Ubuntu 24.04 LTS / WSL2 |
| **CPU** | 4 Cores (Intel i5 / Ryzen 5 / Apple M1) | 8+ Cores / Apple M-series Pro+ |
| **RAM** | 8 GB | 16 GB or higher |
| **Storage** | 100 GB free space | 150 GB free space |
| **Python** | Python 3.10+ | Python 3.11+ |
| **Docker** | Latest stable Docker / Docker Desktop | Latest stable Docker / Docker Desktop |

---

## macOS Tips

* **Apple Silicon (`arm64`):** Homebrew installs packages under `/opt/homebrew`. Ensure `eval "$(/opt/homebrew/bin/brew shellenv)"` is in your `~/.zprofile`.
* **XQuartz GUI apps:** After installing XQuartz, log out and back in so `DISPLAY` is configured. In XQuartz Preferences → Security, enable *"Allow connections from network clients"* if launching GUI apps from Docker.
* **Alternative All-in-One Binary Bundle:** For quick digital synthesis/simulation on macOS, [YosysHQ OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build) also provides prebuilt `arm64` and `x86_64` tarballs.
* **OpenROAD / OpenSTA on macOS:** Running OpenROAD/OpenSTA via Docker (`./openlaneinstall.sh`) is generally faster and more stable than compiling natively against rolling Homebrew libraries.

---

## WSL2 & Linux Notes

* **WSLg:** Windows 11 includes WSLg out of the box. On Windows 10, install an X server (VcXsrv or Xming) and set `export DISPLAY=:0`.
* **Docker permissions (Linux):** If you see permission denied errors, run:
  ```bash
  sudo usermod -aG docker "$USER"
  ```
  Then log out and log back in.
* **Verify Docker:**
  ```bash
  docker run hello-world
  ```
* **OpenGL / X11 packages (WSL/Linux):**
  ```bash
  sudo apt install -y mesa-utils x11-apps
  ```

---

## Author

**Gautam Kumar**  
GitHub: [@gk2work](https://github.com/gk2work)

---

## Disclaimer

These scripts are provided **"as is"** without warranty of any kind, express or implied. Review scripts carefully before running them on your system. The author shall not be held responsible for any damage, data loss, configuration issues, or system instability arising from their use. Intended solely for educational, research, and open-source VLSI/ASIC development purposes.
