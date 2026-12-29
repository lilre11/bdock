#!/bin/bash
# Sets up Docker in Ubuntu on WSL2, without Docker Desktop, and installs bdock.
# Run it as your normal user, inside Ubuntu. It is safe to run again.
set -euo pipefail

RELEASE_URL="${BDOCK_RELEASE_URL:-https://github.com/lilre11/bdock/releases/latest/download}"

stop() { echo "setup: $*" >&2; exit 1; }
ask() {
    local answer=""
    read -r -p "$1 [y/N] " answer || true
    [[ "$answer" == [yY]* ]]
}

check_system() {
    [ "$(id -u)" -ne 0 ] || stop "run this as your normal user, not as root"
    # shellcheck source=/dev/null
    . /etc/os-release
    [ "$ID" = ubuntu ] || stop "this script is for Ubuntu; you have $PRETTY_NAME"
    dpkg --compare-versions "$VERSION_ID" ge 24.04 || stop "bdock needs Ubuntu 24.04 or newer; you have $VERSION_ID"
    case "$(uname -m)" in
        x86_64) DOWNLOAD=bdock-linux-x86_64 ;;
        aarch64) DOWNLOAD=bdock-linux-arm64 ;;
        *) stop "there is no bdock download for $(uname -m), only for x86-64 and ARM64" ;;
    esac
    [ -d /run/systemd/system ] || stop "systemd is off. Add these lines to /etc/wsl.conf, run 'wsl --shutdown' in PowerShell, and try again:
[boot]
systemd=true"
}

install_docker() {
    if command -v dockerd >/dev/null; then
        echo "Docker Engine is already installed."
    else
        echo "Installing Docker Engine, Compose and Buildx from Ubuntu's own packages."
        sudo apt-get update
        # No -y: apt shows the full list and asks first.
        sudo apt-get install docker.io docker-compose-v2 docker-buildx
    fi
    systemctl is-active --quiet docker || sudo systemctl enable --now docker
    if [[ " $(id -nG "$USER") " != *" docker "* ]]; then
        echo
        echo "Adding you to the 'docker' group lets you use Docker without sudo."
        echo "Anyone in that group effectively has root inside this Ubuntu."
        if ask "Add $USER to the docker group?"; then sudo usermod -aG docker "$USER"; fi
    fi
}

install_bdock() {
    local tmp
    tmp="$(mktemp -d)"
    # shellcheck disable=SC2064  # $tmp must expand now.
    trap "rm -rf '$tmp'" EXIT
    curl -fsSL -o "$tmp/$DOWNLOAD" "$RELEASE_URL/$DOWNLOAD"
    curl -fsSL -o "$tmp/SHA256SUMS.txt" "$RELEASE_URL/SHA256SUMS.txt"
    # The list also names the download for the other CPU. This still fails if ours is not in it.
    (cd "$tmp" && sha256sum --quiet --ignore-missing -c SHA256SUMS.txt) || stop "the bdock download is damaged; nothing was installed"
    install -D -m 755 "$tmp/$DOWNLOAD" "$HOME/.local/bin/bdock"
    echo "Installed ~/.local/bin/bdock"
}

# Whether setting $1 is -1 in file $2.
never_idles() { grep -qiE "^[[:space:]]*$1[[:space:]]*=[[:space:]]*-1[[:space:]]*\$" "$2"; }

# By default Windows shuts Ubuntu down about 15 seconds after its last window closes, and every
# container stops with it.
keep_running() {
    local file="${BDOCK_WSLCONFIG:-}"
    if [ -z "$file" ]; then
        local home
        home="$(cd /mnt/c && cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')" || true
        [ -n "$home" ] || { echo "Skipped the keep-running setting: this does not look like WSL."; return; }
        file="$(wslpath "$home")/.wslconfig"
    fi
    if [ -f "$file" ] && never_idles instanceIdleTimeout "$file" && never_idles vmIdleTimeout "$file"; then
        echo "The keep-running setting is already in $file"
        return
    fi
    if [ -f "$file" ]; then
        echo "You already have $file, so this script leaves it alone."
        echo "To keep containers running with no window open, make sure it has instanceIdleTimeout=-1"
        echo "under [general] and vmIdleTimeout=-1 under [wsl2]."
        return
    fi
    echo
    echo "Windows stops Ubuntu, and your containers, soon after you close its last window."
    echo "Keeping it running uses memory until you run 'wsl --shutdown'."
    if ask "Keep Ubuntu running in the background?"; then
        printf '[general]\r\ninstanceIdleTimeout=-1\r\n\r\n[wsl2]\r\nvmIdleTimeout=-1\r\n' > "$file"
        echo "Wrote $file"
    fi
}

check_system
install_docker
install_bdock
keep_running
echo
echo "Done. Run 'wsl --shutdown' in PowerShell once, open Ubuntu again, and type: bdock"
