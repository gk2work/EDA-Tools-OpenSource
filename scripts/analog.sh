#!/usr/bin/env bash
# Analog design tools & SKY130 OpenPDKs setup for macOS, Ubuntu, and WSL2
# Copyright (c) 2026 Gautam Kumar (https://github.com/gk2work)
# SPDX-License-Identifier: MIT

set -euo pipefail

ROOT_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${ROOT_DIR}/lib/common.sh"

install_pdk_launchers() {
    local bin_dir="$1"
    local pdk_root="$2"
    local use_sudo="${3:-no}"

    local xschem_script magic_script
    xschem_script=$(cat << EOF
#!/usr/bin/env bash
# Launch Xschem configured for SKY130B
set -euo pipefail
WORK_DIR="\${HOME}/xschem-sky130"
RC_FILE="${pdk_root}/sky130B/libs.tech/xschem/xschemrc"
mkdir -p "\${WORK_DIR}"
if [ -f "\${RC_FILE}" ]; then
    printf 'source %s\n' "\${RC_FILE}" > "\${WORK_DIR}/xschemrc"
fi
cd "\${WORK_DIR}"
exec xschem "\$@"
EOF
)
    magic_script=$(cat << EOF
#!/usr/bin/env bash
# Launch Magic VLSI configured for SKY130B
set -euo pipefail
WORK_DIR="\${HOME}/magic-sky130"
RC_FILE="${pdk_root}/sky130B/libs.tech/magic/sky130B.magicrc"
mkdir -p "\${WORK_DIR}"
cd "\${WORK_DIR}"
if [ -f "\${RC_FILE}" ]; then
    exec magic -rcfile "\${RC_FILE}" "\$@"
fi
exec magic "\$@"
EOF
)

    if [ "$use_sudo" = "yes" ]; then
        sudo mkdir -p "$bin_dir"
        printf '%s\n' "$xschem_script" | sudo tee "${bin_dir}/xschem-sky130" >/dev/null
        printf '%s\n' "$magic_script"  | sudo tee "${bin_dir}/magic-sky130" >/dev/null
        sudo chmod 0755 "${bin_dir}/xschem-sky130" "${bin_dir}/magic-sky130"
    else
        mkdir -p "$bin_dir"
        printf '%s\n' "$xschem_script" > "${bin_dir}/xschem-sky130"
        printf '%s\n' "$magic_script"  > "${bin_dir}/magic-sky130"
        chmod 0755 "${bin_dir}/xschem-sky130" "${bin_dir}/magic-sky130"
    fi

    log_info "Installed SKY130 helpers: ${bin_dir}/xschem-sky130, ${bin_dir}/magic-sky130"
}

setup_macos() {
    ensure_homebrew
    validate_workspace "${LABROOT:-$HOME/eda-lab}"
    local work="${LABROOT}/analog"
    mkdir -p "$work"

    log_step "Installing build tools and Ngspice via Homebrew"
    brew update
    brew install \
        git autoconf automake libtool pkg-config m4 flex bison cmake \
        tcl-tk cairo readline ncurses python@3 python-tk coreutils wget ngspice

    if [ ! -d /Applications/XQuartz.app ] && [ ! -x /opt/X11/bin/xquartz ]; then
        log_step "Installing XQuartz (needed for Xschem and Magic GUIs)"
        brew install --cask xquartz || log_warn "XQuartz install skipped; install manually for GUI apps."
    fi

    local tcl_prefix cairo_prefix
    tcl_prefix="$(brew --prefix tcl-tk)"
    cairo_prefix="$(brew --prefix cairo)"
    export PATH="${tcl_prefix}/bin:${BREW_PREFIX}/bin:${PATH}"
    export PKG_CONFIG_PATH="${tcl_prefix}/lib/pkgconfig:${cairo_prefix}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
    export CPPFLAGS="-I${tcl_prefix}/include -I${cairo_prefix}/include -I/opt/X11/include ${CPPFLAGS:-}"
    export LDFLAGS="-L${tcl_prefix}/lib -L${cairo_prefix}/lib -L/opt/X11/lib ${LDFLAGS:-}"

    local x11_args=()
    if [ -d /opt/X11/include ]; then
        x11_args=(--x-includes=/opt/X11/include --x-libraries=/opt/X11/lib)
    fi

    log_step "Building OpenTimer"
    sync_repo "https://github.com/OpenTimer/OpenTimer.git" "${work}/OpenTimer" --depth 1
    cmake -S "${work}/OpenTimer" -B "${work}/OpenTimer/build" -DCMAKE_INSTALL_PREFIX="${BREW_PREFIX}"
    cmake --build "${work}/OpenTimer/build" --parallel "$JOBS"
    cmake --install "${work}/OpenTimer/build"

    log_step "Building Xschem"
    sync_repo "https://github.com/StefanSchippers/xschem.git" "${work}/xschem" --depth 1
    (
        cd "${work}/xschem"
        ./configure --prefix="${BREW_PREFIX}" "${x11_args[@]}"
        make -j"$JOBS"
        make install
    )

    log_step "Building Magic VLSI"
    sync_repo "https://github.com/RTimothyEdwards/magic.git" "${work}/magic" --depth 1
    (
        cd "${work}/magic"
        ./configure --prefix="${BREW_PREFIX}" --with-tcl="${tcl_prefix}" --with-tk="${tcl_prefix}" "${x11_args[@]}"
        make -j"$JOBS"
        make install
    )

    log_step "Building Netgen"
    sync_repo "https://github.com/RTimothyEdwards/netgen.git" "${work}/netgen" --depth 1
    (
        cd "${work}/netgen"
        ./configure --prefix="${BREW_PREFIX}" --with-tcl="${tcl_prefix}" --with-tk="${tcl_prefix}" "${x11_args[@]}"
        make -j"$JOBS"
        make install
    )

    log_step "Building OpenPDKs (SKY130)"
    sync_repo "https://github.com/RTimothyEdwards/open_pdks.git" "${work}/open_pdks" --depth 1
    (
        cd "${work}/open_pdks"
        ./configure --prefix="${BREW_PREFIX}" --enable-sky130-pdk
        make -j"$JOBS"
        make install
    )

    hash -r
    install_pdk_launchers "${BREW_PREFIX}/bin" "${BREW_PREFIX}/share/pdk" "no"
}

setup_linux() {
    validate_workspace "${LABROOT:-/labroot}"
    local work="${LABROOT}/analog"

    log_step "Installing Ubuntu/Debian build dependencies"
    sudo apt-get update -y
    sudo apt-get install -y \
        build-essential git autoconf automake libtool pkg-config cmake \
        m4 flex bison tcsh csh python3 python3-tk xterm \
        tcl-dev tk-dev libcairo2-dev libreadline-dev libncurses-dev \
        libx11-dev libxpm-dev libxaw7-dev libxrender-dev libxext-dev \
        libglu1-mesa-dev freeglut3-dev mesa-common-dev netgen

    sudo mkdir -p "$work"
    sudo chown -R "${USER}:${USER}" "$LABROOT"

    log_step "Building Ngspice"
    sync_repo "https://git.code.sf.net/p/ngspice/ngspice" "${work}/ngspice" --depth 1
    (
        cd "${work}/ngspice"
        ./autogen.sh
        mkdir -p release && cd release
        ../configure --with-x --enable-xspice --disable-debug --enable-cider \
            --with-readline=yes --enable-openmp --enable-osdi
        make -j"$JOBS"
        sudo make install
    )

    log_step "Building OpenTimer"
    sync_repo "https://github.com/OpenTimer/OpenTimer.git" "${work}/OpenTimer" --depth 1
    cmake -S "${work}/OpenTimer" -B "${work}/OpenTimer/build"
    cmake --build "${work}/OpenTimer/build" --parallel "$JOBS"
    sudo cmake --install "${work}/OpenTimer/build"

    log_step "Building Xschem"
    sync_repo "https://github.com/StefanSchippers/xschem.git" "${work}/xschem" --depth 1
    (
        cd "${work}/xschem"
        ./configure
        make -j"$JOBS"
        sudo make install
    )

    log_step "Building Magic VLSI"
    sync_repo "https://github.com/RTimothyEdwards/magic.git" "${work}/magic" --depth 1
    (
        cd "${work}/magic"
        ./configure
        make -j"$JOBS"
        sudo make install
    )

    log_step "Building OpenPDKs (SKY130)"
    sync_repo "https://github.com/RTimothyEdwards/open_pdks.git" "${work}/open_pdks" --depth 1
    (
        cd "${work}/open_pdks"
        ./configure --enable-sky130-pdk
        make -j"$JOBS"
        sudo make install
    )

    hash -r
    install_pdk_launchers "/usr/local/bin" "/usr/local/share/pdk" "yes"
}

log_info "Analog & SKY130 PDK setup (${OS} / ${ARCH})"
detect_jobs

case "$OS" in
    Darwin) setup_macos ;;
    Linux)  setup_linux ;;
    *)
        log_error "Unsupported OS: ${OS}"
        exit 1
        ;;
esac

log_step "Installed analog tool summary"
report_tool "Magic"     "magic"     || true
report_tool "Xschem"    "xschem"    || true
report_tool "Netgen"    "netgen"    || true
report_tool "Ngspice"   "ngspice"   || true
report_tool "OpenTimer" "ot-shell"  || true
