#!/usr/bin/env bash
#============================================================#
# Analog Design & OpenPDKs (SKY130) Installation Script      #
# Author         : Gautam Kumar                              #
# GitHub         : https://github.com/gk2work                #
# Tools          : Ngspice, OpenTimer, Xschem, Magic, Netgen #
#                  & SKY130 OpenPDKs                         #
# Compatible With:                                           #
#   - macOS (Apple Silicon arm64 & Intel x86_64)             #
#   - Ubuntu 22.04 / 24.04 Native & VirtualBox               #
#   - WSL2 & Multi-user Linux Labs                           #
#============================================================#

set -euo pipefail

OS="$(uname -s)"
ARCH="$(uname -m)"

echo "#============================================================#"
echo "# Analog Design & OpenPDKs (SKY130) Installation Script      #"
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

clone_or_reuse() {
    local url="$1"
    local dest="$2"
    if [ ! -d "${dest}/.git" ]; then
        git clone "$url" "$dest"
    else
        echo "[INFO] Reusing existing repository: ${dest}"
    fi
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

create_sky130_launchers() {
    local bin_dir="$1"
    local pdk_share="$2"
    local use_sudo="${3:-no}"
    local tee_cmd="tee"
    local chmod_cmd="chmod"

    if [ "$use_sudo" = "yes" ]; then
        tee_cmd="sudo tee"
        chmod_cmd="sudo chmod"
    fi

    mkdir -p "$bin_dir" 2>/dev/null || sudo mkdir -p "$bin_dir"

    echo "=========================================="
    echo " Creating SKY130 launcher helpers..."
    echo "=========================================="

    $tee_cmd "${bin_dir}/xschem-sky130" > /dev/null << EOF
#!/usr/bin/env bash
# SKY130-enabled Xschem Launcher - Gautam Kumar
set -euo pipefail
PROJECT_DIR="\${HOME}/xschem_sky130_project"
PDK_RC="${pdk_share}/sky130B/libs.tech/xschem/xschemrc"
mkdir -p "\$PROJECT_DIR"
if [ -f "\$PDK_RC" ]; then
    echo "source \${PDK_RC}" > "\$PROJECT_DIR/xschemrc"
fi
cd "\$PROJECT_DIR"
exec xschem "\$@"
EOF
    $chmod_cmd +x "${bin_dir}/xschem-sky130"

    $tee_cmd "${bin_dir}/magic-sky130" > /dev/null << EOF
#!/usr/bin/env bash
# SKY130-enabled Magic Launcher - Gautam Kumar
set -euo pipefail
PROJECT_DIR="\${HOME}/magic_sky130_project"
MAGIC_RC="${pdk_share}/sky130B/libs.tech/magic/sky130B.magicrc"
mkdir -p "\$PROJECT_DIR"
cd "\$PROJECT_DIR"
if [ -f "\$MAGIC_RC" ]; then
    exec magic -rcfile "\$MAGIC_RC" "\$@"
else
    exec magic "\$@"
fi
EOF
    $chmod_cmd +x "${bin_dir}/magic-sky130"

    echo "[INFO] Installed launchers: ${bin_dir}/xschem-sky130 and ${bin_dir}/magic-sky130"
}

create_linux_interactive_wrappers() {
    echo "=========================================="
    echo " Creating interactive xschem/magic wrappers..."
    echo "=========================================="

    if [ -f /usr/local/bin/xschem ] && [ ! -f /usr/local/bin/xschem_bin ]; then
        sudo mv /usr/local/bin/xschem /usr/local/bin/xschem_bin
    fi

    if [ -f /usr/local/bin/xschem_bin ]; then
        sudo tee /usr/local/bin/xschem > /dev/null << 'EOF'
#!/usr/bin/env bash
echo "=================================="
echo "        XSCHEM LAUNCHER"
echo "=================================="
echo "1. Normal xschem"
echo "2. SKY130-enabled xschem"
echo ""
read -r -p "Select option [1-2]: " choice
case "$choice" in
    1)
        TEMP_HOME="/tmp/xschem_clean_home"
        mkdir -p "$TEMP_HOME"
        HOME="$TEMP_HOME" exec xschem_bin "$@"
        ;;
    2)
        exec xschem-sky130 "$@"
        ;;
    *)
        echo "Invalid option."
        exit 1
        ;;
esac
EOF
        sudo chmod +x /usr/local/bin/xschem
    fi

    if [ -f /usr/local/bin/magic ] && [ ! -f /usr/local/bin/magic_bin ]; then
        sudo mv /usr/local/bin/magic /usr/local/bin/magic_bin
    fi

    if [ -f /usr/local/bin/magic_bin ]; then
        sudo tee /usr/local/bin/magic > /dev/null << 'EOF'
#!/usr/bin/env bash
echo "=================================="
echo "         MAGIC LAUNCHER"
echo "=================================="
echo "1. Normal Magic"
echo "2. SKY130-enabled Magic"
echo ""
read -r -p "Select option [1-2]: " choice
case "$choice" in
    1)
        exec magic_bin "$@"
        ;;
    2)
        exec magic-sky130 "$@"
        ;;
    *)
        echo "Invalid option."
        exit 1
        ;;
esac
EOF
        sudo chmod +x /usr/local/bin/magic
    fi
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
    PDK_WORK="${LABROOT}/pdk"
    mkdir -p "$PDK_WORK"

    echo "=================================================="
    echo " Installing macOS Dependencies via Homebrew"
    echo "=================================================="
    brew update
    brew install \
        git autoconf automake libtool pkg-config m4 flex bison cmake \
        tcl-tk cairo readline ncurses python@3 python-tk \
        coreutils wget ngspice

    if ! [ -d /Applications/XQuartz.app ] && [ ! -x /opt/X11/bin/xquartz ]; then
        echo "[INFO] Installing XQuartz (required for Xschem & Magic GUI)..."
        brew install --cask xquartz
        echo "[WARN] Log out and back in after XQuartz installs for X11 DISPLAY setup."
    fi

    TCLTK_PREFIX="$(brew --prefix tcl-tk)"
    CAIRO_PREFIX="$(brew --prefix cairo)"
    export PATH="${TCLTK_PREFIX}/bin:${BREW_PREFIX}/bin:${PATH}"
    export PKG_CONFIG_PATH="${TCLTK_PREFIX}/lib/pkgconfig:${CAIRO_PREFIX}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
    export CPPFLAGS="-I${TCLTK_PREFIX}/include -I${CAIRO_PREFIX}/include -I/opt/X11/include ${CPPFLAGS:-}"
    export LDFLAGS="-L${TCLTK_PREFIX}/lib -L${CAIRO_PREFIX}/lib -L/opt/X11/lib ${LDFLAGS:-}"

    local x11_flags=()
    if [ -d /opt/X11/include ]; then
        x11_flags=(--x-includes=/opt/X11/include --x-libraries=/opt/X11/lib)
    fi

    # 1. OpenTimer
    echo "=================================================="
    echo " Building OpenTimer"
    echo "=================================================="
    clone_or_reuse https://github.com/OpenTimer/OpenTimer.git "${PDK_WORK}/OpenTimer"
    mkdir -p "${PDK_WORK}/OpenTimer/build"
    cd "${PDK_WORK}/OpenTimer/build"
    cmake .. -DCMAKE_INSTALL_PREFIX="${BREW_PREFIX}"
    make -j"$JOBS"
    make install

    # 2. Xschem
    echo "=================================================="
    echo " Building Xschem"
    echo "=================================================="
    clone_or_reuse https://github.com/StefanSchippers/xschem.git "${PDK_WORK}/xschem-src"
    cd "${PDK_WORK}/xschem-src"
    ./configure --prefix="${BREW_PREFIX}" "${x11_flags[@]}"
    make -j"$JOBS"
    make install

    # 3. Magic VLSI
    echo "=================================================="
    echo " Building Magic VLSI"
    echo "=================================================="
    clone_or_reuse https://github.com/RTimothyEdwards/magic.git "${PDK_WORK}/magic"
    cd "${PDK_WORK}/magic"
    ./configure --prefix="${BREW_PREFIX}" \
        --with-tcl="${TCLTK_PREFIX}" \
        --with-tk="${TCLTK_PREFIX}" \
        "${x11_flags[@]}"
    make -j"$JOBS"
    make install

    # 4. Netgen
    echo "=================================================="
    echo " Building Netgen"
    echo "=================================================="
    clone_or_reuse https://github.com/RTimothyEdwards/netgen.git "${PDK_WORK}/netgen"
    cd "${PDK_WORK}/netgen"
    ./configure --prefix="${BREW_PREFIX}" \
        --with-tcl="${TCLTK_PREFIX}" \
        --with-tk="${TCLTK_PREFIX}" \
        "${x11_flags[@]}"
    make -j"$JOBS"
    make install

    # 5. OpenPDKs (SKY130)
    echo "=================================================="
    echo " Building OpenPDKs (SKY130)"
    echo "=================================================="
    clone_or_reuse https://github.com/RTimothyEdwards/open_pdks.git "${PDK_WORK}/open_pdks"
    cd "${PDK_WORK}/open_pdks"
    ./configure --prefix="${BREW_PREFIX}" --enable-sky130-pdk
    make -j"$JOBS"
    make install

    hash -r
    create_sky130_launchers "${BREW_PREFIX}/bin" "${BREW_PREFIX}/share/pdk" "no"
}

install_linux() {
    LABROOT="${LABROOT:-/labroot}"
    validate_labroot "$LABROOT"
    PDK_WORK="${LABROOT}/pdk"

    echo "=================================================="
    echo " Updating System Packages"
    echo "=================================================="
    sudo apt-get update -y
    sudo apt-get upgrade -y
    sudo apt-get install -y \
        build-essential git autoconf automake libtool \
        tcl-dev tk-dev libcairo2-dev m4 flex bison \
        libx11-dev libxpm-dev libxaw7-dev libxrender-dev libxext-dev \
        libreadline-dev libncurses-dev libglu1-mesa-dev freeglut3-dev \
        mesa-common-dev pkg-config python3 python3-tk xterm \
        tcsh csh cmake netgen

    if [ ! -d "$PDK_WORK" ]; then
        sudo mkdir -p "$PDK_WORK"
    fi
    sudo chown -R "$USER:$USER" "$LABROOT"

    # 1. Ngspice
    echo "=================================================="
    echo " Building Ngspice"
    echo "=================================================="
    clone_or_reuse https://git.code.sf.net/p/ngspice/ngspice "${PDK_WORK}/ngspice_git"
    cd "${PDK_WORK}/ngspice_git"
    ./autogen.sh
    mkdir -p release && cd release
    ../configure --with-x --enable-xspice --disable-debug --enable-cider \
        --with-readline=yes --enable-openmp --enable-osdi
    make -j"$JOBS"
    sudo make install

    # 2. OpenTimer
    echo "=================================================="
    echo " Building OpenTimer"
    echo "=================================================="
    clone_or_reuse https://github.com/OpenTimer/OpenTimer.git "${PDK_WORK}/OpenTimer"
    mkdir -p "${PDK_WORK}/OpenTimer/build"
    cd "${PDK_WORK}/OpenTimer/build"
    cmake ..
    make -j"$JOBS"
    sudo make install

    # 3. Xschem
    echo "=================================================="
    echo " Building Xschem"
    echo "=================================================="
    clone_or_reuse https://github.com/StefanSchippers/xschem.git "${PDK_WORK}/xschem-src"
    cd "${PDK_WORK}/xschem-src"
    ./configure
    make -j"$JOBS"
    sudo make install

    # 4. Magic VLSI
    echo "=================================================="
    echo " Building Magic VLSI"
    echo "=================================================="
    clone_or_reuse https://github.com/RTimothyEdwards/magic.git "${PDK_WORK}/magic"
    cd "${PDK_WORK}/magic"
    ./configure
    make -j"$JOBS"
    sudo make install
    hash -r

    # 5. OpenPDKs (SKY130)
    echo "=================================================="
    echo " Building OpenPDKs (SKY130)"
    echo "=================================================="
    clone_or_reuse https://github.com/RTimothyEdwards/open_pdks.git "${PDK_WORK}/open_pdks"
    cd "${PDK_WORK}/open_pdks"
    ./configure --enable-sky130-pdk
    make -j"$JOBS"
    sudo make install

    rm -f "$HOME/xschemrc"
    create_sky130_launchers "/usr/local/bin" "/usr/local/share/pdk" "yes"
    create_linux_interactive_wrappers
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
print_tool_info "Magic" "magic"
print_tool_info "Xschem" "xschem"
print_tool_info "Netgen" "netgen"
print_tool_info "Ngspice" "ngspice"
print_tool_info "OpenTimer" "ot-shell"

echo "===== SETUP COMPLETE ====="
echo "# Author : Gautam Kumar (github.com/gk2work)"
