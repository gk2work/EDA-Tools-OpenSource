#!/usr/bin/env bash
# Digital RTL-to-GDSII toolchain setup for macOS, Ubuntu, and WSL2
# Copyright (c) 2026 Gautam Kumar (https://github.com/gk2work)
# SPDX-License-Identifier: MIT

set -euo pipefail

ROOT_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${ROOT_DIR}/lib/common.sh"

SKIP_OPENROAD=0
BUILD_OPENROAD_MACOS=0
VERILATOR_TAG="${VERILATOR_TAG:-v5.038}"

usage() {
    cat << EOF
Usage: $(basename "$0") [options]

Options:
  --skip-openroad   (Linux) Skip building OpenROAD and OpenSTA from source
  --build-openroad  (macOS) Attempt native source build of OpenROAD and OpenSTA
  -h, --help        Show this help message

Environment variables:
  LABROOT           Override workspace directory (default: ~/eda-lab on macOS, /labroot on Linux)
  VERILATOR_TAG     Git tag to build on Linux (default: ${VERILATOR_TAG})
EOF
}

for arg in "$@"; do
    case "$arg" in
        --skip-openroad)  SKIP_OPENROAD=1 ;;
        --build-openroad) BUILD_OPENROAD_MACOS=1 ;;
        -h|--help)        usage; exit 0 ;;
        *)
            log_error "Unknown option: ${arg}"
            usage >&2
            exit 1
            ;;
    esac
done

setup_macos() {
    ensure_homebrew
    validate_workspace "${LABROOT:-$HOME/eda-lab}"
    mkdir -p "$LABROOT"

    log_step "Installing core digital EDA packages via Homebrew"
    brew update
    brew install \
        git cmake ninja pkg-config bison flex gawk m4 python@3 \
        autoconf automake libtool \
        yosys verilator icarus-verilog riscv64-elf-gcc

    log_step "Installing KLayout"
    brew install --cask klayout || log_warn "KLayout cask skipped or already installed."

    log_step "Installing GTKWave"
    if command -v gtkwave >/dev/null 2>&1; then
        log_info "GTKWave already installed: $(command -v gtkwave)"
    else
        brew install --HEAD randomplum/gtkwave/gtkwave || \
            log_warn "GTKWave tap build failed. Alternative: https://github.com/YosysHQ/oss-cad-suite-build"
    fi

    if [ "$BUILD_OPENROAD_MACOS" -eq 1 ]; then
        log_step "Attempting native OpenSTA & OpenROAD builds on macOS"
        brew install boost eigen spdlog fmt swig tcl-tk zlib libomp qt@5 || true

        local sta_dir="${LABROOT}/OpenSTA"
        local or_dir="${LABROOT}/OpenROAD"
        sync_repo "https://github.com/parallaxsw/OpenSTA.git" "$sta_dir" --depth 1
        cmake -S "$sta_dir" -B "${sta_dir}/build" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="${BREW_PREFIX}"
        cmake --build "${sta_dir}/build" --parallel "$JOBS"
        cmake --install "${sta_dir}/build"

        sync_repo "https://github.com/The-OpenROAD-Project/OpenROAD.git" "$or_dir" --recurse-submodules
        (
            cd "$or_dir"
            ./etc/Build.sh -prefix="${BREW_PREFIX}" -threads="$JOBS" || \
                log_warn "Native OpenROAD build did not finish; use 'eda-tools install openlane' for Docker-based OpenROAD."
        )
    else
        log_info "Skipping native OpenROAD/OpenSTA build on macOS (use --build-openroad to opt in, or 'eda-tools install openlane')."
    fi
}

setup_linux() {
    validate_workspace "${LABROOT:-/labroot}"
    local build_dir="${LABROOT}/digital"
    sudo mkdir -p "$build_dir"
    sudo chown -R "${USER}:${USER}" "$LABROOT"

    log_step "Installing Ubuntu/Debian digital EDA packages and build dependencies"
    sudo apt-get update -y
    sudo apt-get install -y \
        build-essential git clang cmake pkg-config perl wget curl ca-certificates \
        bison flex gawk m4 help2man gperf autoconf automake libtool \
        libfl-dev libreadline-dev libncurses-dev libffi-dev zlib1g-dev libboost-all-dev \
        tcl tcl-dev tk tk-dev tcllib tcsh \
        libx11-dev libxaw7-dev libxft-dev libxrender-dev libxext-dev \
        libglu1-mesa-dev freeglut3-dev libgtk-3-dev \
        qtbase5-dev qtchooser qt5-qmake qtbase5-dev-tools libqt5svg5-dev libqt5charts5-dev \
        libspdlog-dev libfmt-dev graphviz xdot gsl-bin libgsl-dev \
        python3 python3-pip python3-dev python3-tk pipx \
        iverilog gtkwave yosys klayout gcc-riscv64-unknown-elf

    log_step "Building Verilator (${VERILATOR_TAG})"
    sync_repo "https://github.com/verilator/verilator.git" "${build_dir}/verilator"
    (
        cd "${build_dir}/verilator"
        git fetch --tags
        git checkout "$VERILATOR_TAG"
        autoconf
        ./configure
        make -j"$JOBS"
        sudo make install
    )

    if [ "$SKIP_OPENROAD" -eq 1 ]; then
        log_info "Skipping OpenROAD & OpenSTA builds (--skip-openroad)."
        return 0
    fi

    local or_dir="${LABROOT}/OpenROAD"
    local sta_dir="${LABROOT}/OpenSTA"
    local deps_dir="${LABROOT}/openroad-deps"

    log_step "Building OpenROAD (Bazel)"
    sync_repo "https://github.com/The-OpenROAD-Project/OpenROAD.git" "$or_dir" --recurse-submodules
    (
        cd "$or_dir"
        sudo ./etc/DependencyInstaller.sh -bazel
        sudo ./etc/DependencyInstaller.sh -cmake -base
        sudo ./etc/DependencyInstaller.sh -cmake -common -prefix="$deps_dir" -threads="$JOBS"
        export PATH="${deps_dir}/bin:${PATH}"
        sudo ./etc/Build.sh -prefix=/usr/local -threads="$JOBS"
    )

    log_step "Building OpenSTA (CMake)"
    sync_repo "https://github.com/parallaxsw/OpenSTA.git" "$sta_dir" --depth 1
    "${deps_dir}/bin/cmake" -S "$sta_dir" -B "${sta_dir}/build" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCUDD_DIR="$deps_dir" \
        -DCMAKE_PREFIX_PATH="$deps_dir"
    "${deps_dir}/bin/cmake" --build "${sta_dir}/build" --parallel "$JOBS"
    sudo "${deps_dir}/bin/cmake" --install "${sta_dir}/build"

    printf '%s\n%s\n' "${deps_dir}/lib" "${deps_dir}/or-tools/lib" | \
        sudo tee /etc/ld.so.conf.d/openroad-deps.conf >/dev/null
    sudo ldconfig
}

log_info "Digital RTL-to-GDSII setup (${OS} / ${ARCH})"
detect_jobs

case "$OS" in
    Darwin) setup_macos ;;
    Linux)  setup_linux ;;
    *)
        log_error "Unsupported OS: ${OS}"
        exit 1
        ;;
esac

log_step "Installed digital tool summary"
report_tool "Yosys"          "yosys"     || true
report_tool "Verilator"      "verilator" || true
report_tool "Icarus Verilog" "iverilog"  || true
report_tool "GTKWave"        "gtkwave"   || true
report_tool "KLayout"        "klayout"   || true
if [ "$OS" = "Darwin" ]; then
    report_tool "RISC-V GCC" "riscv64-elf-gcc" || true
else
    report_tool "RISC-V GCC" "riscv64-unknown-elf-gcc" || true
fi
report_tool "OpenROAD" "openroad" || true
report_tool "OpenSTA"  "sta"      || true
