#!/bin/sh

# Arch:   sudo pacman -S --needed labwc sway wayvnc wlr-randr wmenu xfce4-terminal thunar wl-clipboard xorg-xwayland openssl openssh
# Debian: sudo apt update && sudo apt install --no-install-recommends labwc sway wayvnc wlr-randr wmenu xfce4-terminal thunar wl-clipboard xwayland libglib2.0-bin dconf-gsettings-backend openssl openssh-client

# Client: 
# vncviewer bios::5900
# -FullScreen -FullscreenSystemKeys=1
# Menu:   Ctrl+Alt+M to launch TigerVNC pop-up menu

# Usage: ./start-wayvnc.sh [labwc|sway]
COMPOSITOR="${1:-labwc}"

configure_wayvnc() {
    wayvnc_dir="${XDG_CONFIG_HOME:-$HOME/.config}/wayvnc"
    mkdir -p "${wayvnc_dir}"
    chmod 700 "${wayvnc_dir}"

    if [ ! -s "${wayvnc_dir}/rsa_key.pem" ]; then
        ssh-keygen -m pem -f "${wayvnc_dir}/rsa_key.pem" -t rsa -N "" >/dev/null
    fi

    if [ ! -s "${wayvnc_dir}/tls_key.pem" ] || [ ! -s "${wayvnc_dir}/tls_cert.pem" ]; then
        openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes \
            -keyout "${wayvnc_dir}/tls_key.pem" \
            -out "${wayvnc_dir}/tls_cert.pem" \
            -subj "/CN=wayvnc" 2>/dev/null
    fi

    if [ ! -s "${wayvnc_dir}/config" ]; then
cat << 'EOF' > "${wayvnc_dir}/config"
use_relative_paths=true
address=0.0.0.0
enable_auth=true
username=admin
password=admin
rsa_private_key_file=rsa_key.pem
private_key_file=tls_key.pem
certificate_file=tls_cert.pem
xkb_layout=us,ru
xkb_options=grp:alt_shift_toggle
EOF
    fi

    chmod 600 "${wayvnc_dir}"/*
}

main() {
    if ! command -v "${COMPOSITOR}" >/dev/null 2>&1; then
        echo "Error: Compositor '${COMPOSITOR}' not found." >&2
        exit 1
    fi

    if ! command -v wayvnc >/dev/null 2>&1; then
        echo "Error: 'wayvnc' not found." >&2
        exit 1
    fi

    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    export WLR_BACKENDS=headless
    export WLR_LIBINPUT_NO_DEVICES=1
    # export WLR_RENDERER=pixman

    # Both Sway and labwc inherit these wlroots XKB defaults
    export XKB_DEFAULT_LAYOUT=us,ru
    export XKB_DEFAULT_OPTIONS=grp:alt_shift_toggle

    # Set initial headless output
    export WLR_HEADLESS_OUTPUTS=1

    "${COMPOSITOR}" &
    comp_pid=$!

    # Wait up to 5 seconds for the compositor's Wayland socket to appear
    sock=""
    for _ in 1 2 3 4 5 6 7 8 9 10
    do
        sock=$(ls -t "${XDG_RUNTIME_DIR}"/wayland-* 2>/dev/null | grep -v '\.lock$' | head -n1)
        [ -n "${sock}" ] && break
        sleep 0.5
    done

    if [ -z "${sock}" ]; then
        echo "Error: Timed out waiting for Wayland socket from ${COMPOSITOR}." >&2
        kill "${comp_pid}" 2>/dev/null
        exit 1
    fi

    export WAYLAND_DISPLAY=$(basename "${sock}")

    # Match headless output resolution
    if command -v wlr-randr >/dev/null 2>&1; then
        wlr-randr --output HEADLESS-1 --custom-mode 1600x896 2>/dev/null || true
    fi

    # Import environment into systemd user session so PipeWire & portals work
    if command -v systemctl >/dev/null 2>&1; then
        systemctl --user import-environment WAYLAND_DISPLAY XDG_RUNTIME_DIR XKB_DEFAULT_LAYOUT XKB_DEFAULT_OPTIONS 2>/dev/null || true
    fi

    trap 'kill "${comp_pid}" 2>/dev/null' EXIT INT TERM

    # Address and port are governed by ~/.config/wayvnc/config (defaults to 0.0.0.0:5900)
    exec wayvnc
}

configure_wayvnc
main
