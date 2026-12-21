#!/usr/bin/env bash
# OpenLane + Docker environment setup for macOS, Ubuntu, and WSL2
# Copyright (c) 2026 Gautam Kumar (https://github.com/gk2work)
# SPDX-License-Identifier: MIT

set -euo pipefail

ROOT_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${ROOT_DIR}/lib/common.sh"

prepare_openlane_tree() {
    local root="$1"
    local ol_dir="${root}/OpenLane"
    local designs_tmp="${root}/openlane-ci-designs"

    mkdir -p "$root"

    log_step "Fetching OpenLane repository"
    sync_repo "https://github.com/The-OpenROAD-Project/OpenLane.git" "$ol_dir"

    log_step "Fetching sample CI designs"
    sync_repo "https://github.com/efabless/openlane-ci-designs.git" "$designs_tmp" --depth 1
    if [ -d "$designs_tmp" ]; then
        cp -r "${designs_tmp}/"* "${ol_dir}/designs/" 2>/dev/null || true
        rm -rf "$designs_tmp"
    fi

    rm -rf "${ol_dir}/venv"
}

write_launcher() {
    local bin_dir="$1"
    local ol_dir="$2"
    local use_sudo="${3:-no}"
    local x11_mode="$4"
    local launcher="${bin_dir}/openlane"

    local content
    content=$(cat << EOF
#!/usr/bin/env bash
# OpenLane container launcher — eda-tools-opensource
set -euo pipefail

OL_DIR="\${OPENLANE_HOME:-${ol_dir}}"
WORK_DIR="\${HOME}/openlane-workspace"
mkdir -p "\${WORK_DIR}/designs"

if [ ! -d "\${OL_DIR}" ]; then
    echo "[ERROR] OpenLane checkout not found at \${OL_DIR}" >&2
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "[ERROR] Docker daemon is not running." >&2
    exit 1
fi

if [ ! -d "\${WORK_DIR}/designs/spm" ] && [ -d "\${OL_DIR}/designs" ]; then
    cp -r "\${OL_DIR}/designs/"* "\${WORK_DIR}/designs/" 2>/dev/null || true
fi

if [ "${x11_mode}" = "macos" ]; then
    command -v xhost >/dev/null 2>&1 && xhost +localhost >/dev/null 2>&1 || true
    export DISPLAY="\${DISPLAY:-host.docker.internal:0}"
else
    command -v xhost >/dev/null 2>&1 && xhost +local:docker >/dev/null 2>&1 || true
fi

printf 'Starting OpenLane (workspace: %s)\n' "\${WORK_DIR}"
cd "\${OL_DIR}"
exec make mount
EOF
)

    if [ "$use_sudo" = "yes" ]; then
        printf '%s\n' "$content" | sudo tee "$launcher" >/dev/null
        sudo chmod 0755 "$launcher"
    else
        mkdir -p "$bin_dir"
        printf '%s\n' "$content" > "$launcher"
        chmod 0755 "$launcher"
    fi
    log_info "Installed launcher: ${launcher}"
}

setup_macos() {
    ensure_homebrew
    validate_workspace "${LABROOT:-$HOME/eda-lab}"

    log_step "Installing macOS prerequisites via Homebrew"
    brew update
    brew install curl git make python@3 python-tk || true

    if ! command -v docker >/dev/null 2>&1; then
        log_step "Installing Docker Desktop"
        brew install --cask docker-desktop
    fi

    if [ ! -d /Applications/XQuartz.app ] && [ ! -x /opt/X11/bin/xquartz ]; then
        log_step "Installing XQuartz for X11 display forwarding"
        brew install --cask xquartz || log_warn "XQuartz install skipped; install manually for GUI support."
    fi

    if ! docker info >/dev/null 2>&1; then
        log_error "Docker Desktop is not running. Start Docker Desktop and re-run this command."
        exit 1
    fi

    log_step "Checking Docker runtime"
    docker run --rm hello-world

    prepare_openlane_tree "$LABROOT"

    log_step "Building and testing OpenLane"
    (
        cd "${LABROOT}/OpenLane"
        make
        make test
    )

    log_step "Installing openlane launcher"
    write_launcher "${BREW_PREFIX}/bin" "${LABROOT}/OpenLane" "no" "macos"
}

setup_linux() {
    validate_workspace "${LABROOT:-/labroot}"

    log_step "Installing Ubuntu/Debian prerequisites"
    sudo apt-get update -y
    sudo apt-get install -y \
        ca-certificates curl build-essential git make \
        python3 python3-venv python3-pip python3-tk \
        xauth x11-xserver-utils x11-apps mesa-utils \
        libgl1 libglx-mesa0 libgl1-mesa-dri

    if ! command -v docker >/dev/null 2>&1; then
        log_step "Installing Docker Engine from official APT repository"
        sudo install -m 0755 -d /etc/apt/keyrings
        sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
        sudo chmod a+r /etc/apt/keyrings/docker.asc

        local codename dpkg_arch
        codename="$(. /etc/os-release && printf '%s' "$VERSION_CODENAME")"
        dpkg_arch="$(dpkg --print-architecture)"
        printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu %s stable\n' \
            "$dpkg_arch" "$codename" | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

        sudo apt-get update -y
        sudo apt-get install -y docker-ce docker-ce-cli containerd.io
    else
        log_info "Docker already available: $(command -v docker)"
    fi

    log_step "Ensuring Docker service is active"
    if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
        sudo systemctl enable --now docker
    else
        sudo service docker start
    fi

    sudo groupadd docker 2>/dev/null || true
    sudo usermod -aG docker "$USER"
    sudo docker run --rm hello-world

    if [ ! -d "$LABROOT" ]; then
        sudo mkdir -p "$LABROOT"
    fi
    sudo chown -R "${USER}:${USER}" "$LABROOT"

    prepare_openlane_tree "$LABROOT"

    sudo chown -R "${USER}:${USER}" "${LABROOT}/OpenLane"
    [ -d "${HOME}/.ciel" ] && sudo chown -R "${USER}:${USER}" "${HOME}/.ciel" || true
    git config --global --add safe.directory "${LABROOT}/OpenLane"

    log_step "Building and testing OpenLane"
    sg docker -c "set -euo pipefail; cd '${LABROOT}/OpenLane'; make; make test"

    log_step "Installing openlane launcher"
    write_launcher "/usr/local/bin" "${LABROOT}/OpenLane" "yes" "linux"
    log_info "Log out and back in so your session picks up the 'docker' group."
}

log_info "OpenLane setup (${OS} / ${ARCH})"
case "$OS" in
    Darwin) setup_macos ;;
    Linux)  setup_linux ;;
    *)
        log_error "Unsupported OS: ${OS}"
        exit 1
        ;;
esac

log_step "Done. Launch OpenLane with: openlane"
