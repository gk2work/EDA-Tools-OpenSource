#!/usr/bin/env bash
#============================================================#
# OpenLane Complete Installation Script                      #
# Author         : Gautam Kumar                              #
# GitHub         : https://github.com/gk2work                #
# Purpose        : Install Docker, OpenLane & Launcher Alias #
# Compatible With:                                           #
#   - macOS (Apple Silicon arm64 & Intel x86_64)             #
#   - Ubuntu 22.04 / 24.04 Native & VirtualBox               #
#   - WSL2 & Multi-user Linux Labs                           #
#============================================================#

set -euo pipefail

OS="$(uname -s)"
ARCH="$(uname -m)"

echo "#============================================================#"
echo "# OpenLane Complete Installation Script                      #"
echo "# Author         : Gautam Kumar                              #"
echo "# GitHub         : github.com/gk2work                        #"
echo "# Detected OS    : ${OS} (${ARCH})                           #"
echo "#============================================================#"

detect_macos_brew() {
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
    # Strip trailing slashes while preserving "/"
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

install_macos() {
    detect_macos_brew
    LABROOT="${LABROOT:-$HOME/eda-lab}"
    validate_labroot "$LABROOT"
    BIN_DIR="${BREW_PREFIX}/bin"

    echo "=================================================="
    echo " Installing macOS Dependencies via Homebrew"
    echo "=================================================="
    brew update
    brew install curl git make python@3 python-tk || true

    echo "=================================================="
    echo " Checking Docker Desktop"
    echo "=================================================="
    if ! command -v docker >/dev/null 2>&1; then
        echo "[INFO] Installing Docker Desktop..."
        brew install --cask docker-desktop
    else
        echo "[INFO] Docker CLI found: $(command -v docker)"
    fi

    if ! [ -d /Applications/XQuartz.app ] && [ ! -x /opt/X11/bin/xquartz ]; then
        echo "[INFO] Installing XQuartz for X11 GUI forwarding..."
        brew install --cask xquartz || echo "[WARN] Could not install XQuartz automatically."
    fi

    if ! docker info >/dev/null 2>&1; then
        echo ""
        echo "[ACTION REQUIRED] Docker daemon is not running."
        echo "Please launch Docker Desktop (from Applications), wait until it is ready,"
        echo "and re-run: $0"
        exit 1
    fi

    echo "=================================================="
    echo " Verifying Docker Installation"
    echo "=================================================="
    docker run --rm hello-world

    setup_openlane_repo "$LABROOT"

    echo "=================================================="
    echo " Building & Testing OpenLane"
    echo "=================================================="
    cd "${LABROOT}/OpenLane"
    make
    make test

    echo "=================================================="
    echo " Creating OpenLane Launcher Command"
    echo "=================================================="
    mkdir -p "$BIN_DIR"
    cat > "${BIN_DIR}/openlane" << EOF
#!/usr/bin/env bash
# OpenLane Launcher (macOS) - Gautam Kumar

OL_DIR="\${LABROOT:-${LABROOT}}/OpenLane"
USER_OL_DIR="\$HOME/OpenLaneUser"
mkdir -p "\$USER_OL_DIR/designs"

if [ ! -d "\$USER_OL_DIR/designs/spm" ] && [ -d "\$OL_DIR/designs" ]; then
    echo "[INFO] Copying example designs to \$USER_OL_DIR/designs ..."
    cp -r "\$OL_DIR/designs/"* "\$USER_OL_DIR/designs/" 2>/dev/null || true
fi

if ! docker info >/dev/null 2>&1; then
    echo "[ERROR] Docker Desktop is not running. Start Docker Desktop and try again."
    exit 1
fi

echo "========================================"
echo " OpenLane started for user: \$USER"
echo " Workspace : \$USER_OL_DIR"
echo " OpenLane  : \$OL_DIR"
echo "========================================"

if command -v xhost >/dev/null 2>&1; then
    xhost +localhost >/dev/null 2>&1 || true
fi

export DISPLAY="\${DISPLAY:-host.docker.internal:0}"
cd "\$OL_DIR"
exec make mount
EOF
    chmod +x "${BIN_DIR}/openlane"
}

install_linux() {
    LABROOT="${LABROOT:-/labroot}"
    validate_labroot "$LABROOT"
    BIN_DIR="/usr/local/bin"

    echo "=================================================="
    echo " Updating System Packages"
    echo "=================================================="
    sudo apt-get update -y
    sudo apt-get upgrade -y

    echo "=================================================="
    echo " Installing Required Dependencies"
    echo "=================================================="
    sudo apt-get install -y \
        ca-certificates \
        curl \
        build-essential \
        python3 \
        python3-venv \
        python3-pip \
        python3-tk \
        make \
        git \
        x11-xserver-utils \
        xauth \
        mesa-utils \
        libgl1 \
        libglx-mesa0 \
        libgl1-mesa-dri \
        x11-apps

    echo "=================================================="
    echo " Installing Docker Engine"
    echo "=================================================="
    if ! command -v docker >/dev/null 2>&1; then
        sudo install -m 0755 -d /etc/apt/keyrings
        sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
            -o /etc/apt/keyrings/docker.asc
        sudo chmod a+r /etc/apt/keyrings/docker.asc

        echo \
          "deb [arch=$(dpkg --print-architecture) \
          signed-by=/etc/apt/keyrings/docker.asc] \
          https://download.docker.com/linux/ubuntu \
          $(. /etc/os-release && echo "${VERSION_CODENAME}") stable" | \
          sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

        sudo apt-get update -y
        sudo apt-get install -y docker-ce docker-ce-cli containerd.io
    else
        echo "[INFO] Docker already installed: $(command -v docker)"
    fi

    echo "=================================================="
    echo " Starting Docker Service"
    echo "=================================================="
    if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
        sudo systemctl start docker
        sudo systemctl enable docker
    else
        sudo service docker start
    fi

    echo "=================================================="
    echo " Verifying Docker Installation"
    echo "=================================================="
    sudo docker run --rm hello-world

    echo "=================================================="
    echo " Configuring Docker Permissions"
    echo "=================================================="
    sudo groupadd docker 2>/dev/null || true
    sudo usermod -aG docker "$USER"

    if [ ! -d "$LABROOT" ]; then
        echo "Creating ${LABROOT} ..."
        sudo mkdir -p "$LABROOT"
    fi
    sudo chown -R "$USER:$USER" "$LABROOT"

    setup_openlane_repo "$LABROOT"

    sudo chown -R "$USER:$USER" "${LABROOT}/OpenLane"
    sudo chown -R "$USER:$USER" "$HOME/.ciel" 2>/dev/null || true
    git config --global --add safe.directory "${LABROOT}/OpenLane"

    echo "=================================================="
    echo " Building & Testing OpenLane"
    echo "=================================================="
    sg docker -c "
        set -euo pipefail
        docker run --rm hello-world
        cd '${LABROOT}/OpenLane'
        make
        make test
    "

    echo "=================================================="
    echo " Creating OpenLane Launcher Command"
    echo "=================================================="
    sudo tee "${BIN_DIR}/openlane" > /dev/null << EOF
#!/usr/bin/env bash
# OpenLane Launcher (Linux/WSL2) - Gautam Kumar

OL_DIR="\${LABROOT:-${LABROOT}}/OpenLane"
USER_OL_DIR="\$HOME/OpenLaneUser"
mkdir -p "\$USER_OL_DIR/designs"

if [ ! -d "\$USER_OL_DIR/designs/spm" ] && [ -d "\$OL_DIR/designs" ]; then
    echo "[INFO] Copying example designs to \$USER_OL_DIR/designs ..."
    cp -r "\$OL_DIR/designs/"* "\$USER_OL_DIR/designs/" 2>/dev/null || true
fi

echo "========================================"
echo " OpenLane started for user: \$USER"
echo " Workspace : \$USER_OL_DIR"
echo " OpenLane  : \$OL_DIR"
echo "========================================"

xhost +local:docker >/dev/null 2>&1 || true

cd "\$OL_DIR"
exec make mount
EOF
    sudo chmod +x "${BIN_DIR}/openlane"
}

setup_openlane_repo() {
    local root_dir="$1"
    mkdir -p "$root_dir"

    echo "=================================================="
    echo " Cloning OpenLane Repository"
    echo "=================================================="
    if [ ! -d "${root_dir}/OpenLane/.git" ]; then
        git clone https://github.com/The-OpenROAD-Project/OpenLane.git "${root_dir}/OpenLane"
    else
        echo "[INFO] OpenLane repository already exists at ${root_dir}/OpenLane."
    fi

    echo "=================================================="
    echo " Downloading OpenLane CI Designs"
    echo "=================================================="
    if [ ! -d "${root_dir}/openlane-ci-designs/.git" ]; then
        git clone https://github.com/efabless/openlane-ci-designs.git "${root_dir}/openlane-ci-designs"
    fi

    if [ -d "${root_dir}/openlane-ci-designs" ]; then
        cp -r "${root_dir}/openlane-ci-designs/"* "${root_dir}/OpenLane/designs/" 2>/dev/null || true
        rm -rf "${root_dir}/openlane-ci-designs"
        echo "[INFO] CI designs copied into ${root_dir}/OpenLane/designs."
    fi

    echo "=================================================="
    echo " Cleaning Previous Virtual Environment"
    echo "=================================================="
    rm -rf "${root_dir}/OpenLane/venv"
}

case "$OS" in
    Darwin) install_macos ;;
    Linux)  install_linux ;;
    *)
        echo "[ERROR] Unsupported operating system: ${OS}"
        exit 1
        ;;
esac

echo ""
echo "=================================================="
echo " OpenLane Installation Completed Successfully"
echo "=================================================="
if [ "$OS" = "Linux" ]; then
    echo "IMPORTANT: Please log out and log back in to refresh Docker group permissions."
else
    echo "TIP: Ensure XQuartz is running if you plan to open GUI tools inside Docker."
fi
echo ""
echo "Launch OpenLane using:"
echo "  openlane"
echo ""
echo "===== SETUP COMPLETE ====="
echo "# Author : Gautam Kumar (github.com/gk2work)"
