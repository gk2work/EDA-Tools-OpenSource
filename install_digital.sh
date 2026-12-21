#!/usr/bin/env bash
#============================================================#
# Digital RTL-to-GDSII Flow Tools Installation Script        #
# Author         : Gautam Kumar                              #
# GitHub         : https://github.com/gk2work                #
# Tools          : Yosys, Verilator, Icarus Verilog,         #
#                  GTKWave, KLayout, RISC-V GCC,             #
#                  OpenROAD & OpenSTA                        #
# Compatible With:                                           #
#   - macOS (Apple Silicon arm64 & Intel x86_64)             #
#   - Ubuntu 22.04 / 24.04 Native & VirtualBox               #
#   - WSL2 & Multi-user Linux Labs                           #
#============================================================#

set -euo pipefail

OS="$(uname -s)"
ARCH="$(uname -m)"
SKIP_OPENROAD=0
BUILD_OPENROAD_MACOS=0

for arg in "$@"; do
    case "$arg" in
        --skip-openroad)
            SKIP_OPENROAD=1
            ;;
        --build-openroad)
            BUILD_OPENROAD_MACOS=1
            ;;
        -h|--help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --skip-openroad   (Linux) Skip building OpenROAD and OpenSTA from source"
            echo "  --build-openroad  (macOS) Attempt native source build of OpenROAD & OpenSTA"
            echo "  -h, --help        Show this help message"
            exit 0
            ;;
        *)
            echo "[ERROR] Unknown option: $arg"
            echo "Run '$0 --help' for usage."
            exit 1
            ;;
    esac
done

echo "#============================================================#"
echo "# Digital RTL-to-GDSII Tools Installation Script             #"
echo "# Author         : Gautam Kumar                              #"
echo "# GitHub         : github.com/gk2work                        #"
echo "# Detected OS    : ${OS} (${ARCH})                           #"
echo "#============================================================#"

detect_jobs() {
    local cores
    if [ "$OS" = "Darwin" ]; then
        cores="$(sysctl -n hw.ncpu)"
    else
        cores="$(nproc)"
    fi
    if [ "$cores" -ge 8 ]; then
        JOBS=4
    elif [ "$cores" -ge 2 ]; then
        JOBS=2
    else
        JOBS=1
    fi
    echo "[INFO] Detected ${cores} CPU cores, using ${JOBS} parallel jobs."
}

validate_labroot() {
    local raw="${1:-}"
    if [ -z "$raw" ]; then
        echo "[ERROR] LABROOT must not be empty." >&2
        exit 1
    fi
    case "$raw" in
        /*) ;;
        *)
            echo "[ERROR] LABROOT must be an absolute path: ${raw}" >&2
            exit 1
            ;;
    esac
    local cleaned="$raw"
    while [ "$cleaned" != "/" ] && [ "${cleaned%/}" != "$cleaned" ]; do
        cleaned="${cleaned%/}"
    done
    case "$cleaned" in
        /|/bin|/boot|/dev|/etc|/home|/lib|/lib64|/opt|/proc|/root|/run|/sbin|/srv|/sys|/tmp|/usr|/var|/Applications|/Library|/System|/Users|"$HOME")
            echo "[ERROR] Refusing unsafe LABROOT path: ${raw}" >&2
            echo "        Use a dedicated directory (e.g., /labroot or \$HOME/eda-lab)." >&2
            exit 1
            ;;
    esac
    case "$cleaned" in
        */..|*/../*|*/./*|*/.)
            echo "[ERROR] LABROOT must not contain relative path segments: ${raw}" >&2
            exit 1
            ;;
    esac
    LABROOT="$cleaned"
}

print_tool_info() {
    local tool_name="$1"
    local cmd="$2"
    echo "$tool_name"
    if command -v "$cmd" >/dev/null 2>&1; then
        echo "Location: $(command -v "$cmd")"
        local version=""
        for flag in --version -version -V -v; do
            local out
            out="$("$cmd" "$flag" 2>/dev/null | head -n 1 || true)"
            if [ -n "$out" ]; then
                version="$out"
                break
            fi
        done
        if [ -n "$version" ]; then
            echo "   Version: ${version}"
        else
            echo "   Version: unavailable"
        fi
    else
        echo "   Not Found"
    fi
    echo ""
}

install_macos() {
    if ! command -v brew >/dev/null 2>&1; then
        if [ -x /opt/homebrew/bin/brew ]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [ -x /usr/local/bin/brew ]; then
            eval "$(/usr/local/bin/brew shellenv)"
        else
            echo "[ERROR] Homebrew is required on macOS."
            echo "Install it from https://brew.sh and re-run this script."
            exit 1
        fi
    fi

    BREW_PREFIX="$(brew --prefix)"
    LABROOT="${LABROOT:-$HOME/eda-lab}"
    validate_labroot "$LABROOT"
    mkdir -p "$LABROOT"

    echo "=================================================="
    echo " Installing Core Digital EDA Tools via Homebrew"
    echo "=================================================="
    brew update
    brew install \
        git cmake ninja pkg-config bison flex gawk m4 python@3 \
        autoconf automake libtool \
        yosys verilator icarus-verilog riscv64-elf-gcc

    echo "=================================================="
    echo " Installing KLayout (macOS Cask)"
    echo "=================================================="
    brew install --cask klayout || echo "[WARN] KLayout cask installation skipped or already present."

    echo "=================================================="
    echo " Installing GTKWave (via community Homebrew tap)"
    echo "=================================================="
    if ! command -v gtkwave >/dev/null 2>&1; then
        brew install --HEAD randomplum/gtkwave/gtkwave || \
            echo "[WARN] GTKWave tap build failed. You can also install OSS CAD Suite from https://github.com/YosysHQ/oss-cad-suite-build"
    else
        echo "[INFO] GTKWave already installed: $(command -v gtkwave)"
    fi

    if [ "$BUILD_OPENROAD_MACOS" -eq 1 ]; then
        echo "=================================================="
        echo " Building OpenROAD & OpenSTA on macOS"
        echo "=================================================="
        brew install boost eigen spdlog fmt swig tcl-tk zlib libomp qt@5 || true

        local opensta_dir="${LABROOT}/OpenSTA"
        if [ ! -d "${opensta_dir}/.git" ]; then
            git clone --depth 1 https://github.com/parallaxsw/OpenSTA.git "$opensta_dir"
        fi
        cmake -S "$opensta_dir" -B "${opensta_dir}/build" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="${BREW_PREFIX}"
        cmake --build "${opensta_dir}/build" --parallel "$JOBS"
        cmake --install "${opensta_dir}/build"

        local openroad_dir="${LABROOT}/OpenROAD"
        if [ ! -d "${openroad_dir}/.git" ]; then
            git clone --recurse-submodules https://github.com/The-OpenROAD-Project/OpenROAD.git "$openroad_dir"
        else
            git -C "$openroad_dir" submodule update --init --recursive
        fi
        cd "$openroad_dir"
        ./etc/Build.sh -prefix="${BREW_PREFIX}" -threads="$JOBS" || \
            echo "[WARN] Native OpenROAD build did not complete. Using Docker/OpenLane (./openlaneinstall.sh) is recommended on macOS."
    else
        echo ""
        echo "[INFO] Skipping native OpenROAD/OpenSTA build on macOS (recommended default)."
        echo "       Run './openlaneinstall.sh' to use OpenROAD & OpenSTA via Docker,"
        echo "       or pass '--build-openroad' to attempt a native source build."
    fi
}

install_linux() {
    LABROOT="${LABROOT:-/labroot}"
    validate_labroot "$LABROOT"
    local build_dir="${LABROOT}/install_digital"

    if [ ! -d "$build_dir" ]; then
        sudo mkdir -p "$build_dir"
    fi
    sudo chown -R "$USER:$USER" "$LABROOT"

    echo "=================================================="
    echo " Updating System Packages & Dependencies"
    echo "=================================================="
    sudo apt-get update -y
    sudo apt-get upgrade -y
    sudo apt-get install -y \
        build-essential git clang \
        bison flex gawk m4 help2man gperf perl pkg-config \
        libfl-dev libreadline-dev libncurses-dev \
        tcl tcl-dev tk tk-dev tcllib tcsh \
        libffi-dev zlib1g-dev libboost-all-dev \
        libx11-dev libxaw7-dev libxft-dev libxrender-dev libxext-dev \
        libglu1-mesa-dev freeglut3-dev libgtk-3-dev \
        qtbase5-dev qtchooser qt5-qmake qtbase5-dev-tools \
        libqt5svg5-dev libqt5charts5-dev \
        automake autoconf libtool \
        libspdlog-dev libfmt-dev \
        graphviz xdot \
        python3 python3-pip python3-dev python3-tk pipx \
        gsl-bin libgsl-dev \
        wget curl ca-certificates cmake \
        vim vim-gtk3 iverilog gtkwave yosys klayout gcc-riscv64-unknown-elf

    echo "=================================================="
    echo " Building Verilator v5.038"
    echo "=================================================="
    if [ ! -d "${build_dir}/verilator/.git" ]; then
        git clone https://github.com/verilator/verilator.git "${build_dir}/verilator"
    fi
    cd "${build_dir}/verilator"
    git fetch --tags
    git checkout v5.038
    autoconf
    ./configure
    make -j"$JOBS"
    sudo make install

    if [ "$SKIP_OPENROAD" -eq 0 ]; then
        local openroad_dir="${LABROOT}/OpenROAD"
        local opensta_dir="${LABROOT}/OpenSTA"
        local openroad_deps="${LABROOT}/openroad-deps"

        echo "=================================================="
        echo " Building OpenROAD (Bazel) & OpenSTA (CMake)"
        echo "=================================================="
        if [ ! -d "${openroad_dir}/.git" ]; then
            git clone --recurse-submodules https://github.com/The-OpenROAD-Project/OpenROAD.git "$openroad_dir"
        else
            echo "[INFO] Reusing existing OpenROAD checkout: ${openroad_dir}"
            git -C "$openroad_dir" submodule update --init --recursive
        fi

        cd "$openroad_dir"
        sudo ./etc/DependencyInstaller.sh -bazel
        sudo ./etc/DependencyInstaller.sh -cmake -base
        sudo ./etc/DependencyInstaller.sh -cmake -common -prefix="$openroad_deps" -threads="$JOBS"

        export PATH="${openroad_deps}/bin:${PATH}"
        sudo ./etc/Build.sh -prefix=/usr/local -threads="$JOBS"

        if [ ! -d "${opensta_dir}/.git" ]; then
            git clone --depth 1 https://github.com/parallaxsw/OpenSTA.git "$opensta_dir"
        else
            echo "[INFO] Reusing existing OpenSTA checkout: ${opensta_dir}"
        fi

        "${openroad_deps}/bin/cmake" -S "$opensta_dir" -B "${opensta_dir}/build" \
            -DCMAKE_BUILD_TYPE=Release \
            -DCUDD_DIR="$openroad_deps" \
            -DCMAKE_PREFIX_PATH="$openroad_deps"
        "${openroad_deps}/bin/cmake" --build "${opensta_dir}/build" --parallel "$JOBS"
        sudo "${openroad_deps}/bin/cmake" --install "${opensta_dir}/build"

        printf '%s\n' "${openroad_deps}/lib" "${openroad_deps}/or-tools/lib" | \
            sudo tee /etc/ld.so.conf.d/openroad-deps.conf >/dev/null
        sudo ldconfig

        local optional_pkgs=()
        for pkg in libnglib-dev netgen-headers; do
            if apt-cache show "$pkg" >/dev/null 2>&1; then
                optional_pkgs+=("$pkg")
            fi
        done
        if [ ${#optional_pkgs[@]} -gt 0 ]; then
            sudo apt-get install -y "${optional_pkgs[@]}"
        fi
    else
        echo "[INFO] Skipping OpenROAD & OpenSTA build (--skip-openroad specified)."
    fi
}

detect_jobs

case "$OS" in
    Darwin) install_macos ;;
    Linux)  install_linux ;;
    *)
        echo "[ERROR] Unsupported operating system: ${OS}"
        exit 1
        ;;
esac

echo ""
echo "===== INSTALLATION COMPLETE ====="
echo "===== FINAL TOOL STATUS ====="
print_tool_info "Yosys" "yosys"
print_tool_info "Verilator" "verilator"
print_tool_info "Icarus Verilog" "iverilog"
print_tool_info "GTKWave" "gtkwave"
print_tool_info "KLayout" "klayout"
if [ "$OS" = "Darwin" ]; then
    print_tool_info "RISC-V Toolchain" "riscv64-elf-gcc"
else
    print_tool_info "RISC-V Toolchain" "riscv64-unknown-elf-gcc"
fi
print_tool_info "OpenROAD" "openroad"
print_tool_info "OpenSTA" "sta"

echo "===== SETUP COMPLETE ====="
echo "# Author : Gautam Kumar (github.com/gk2work)"
