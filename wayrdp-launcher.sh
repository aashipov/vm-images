#!/bin/sh

# sudo pacman -S --needed labwc sway wlr-randr wmenu xfce4-terminal thunar wl-clipboard xorg-xwayland base-devel git wayland wayland-protocols libxkbcommon freerdp libpipewire openssl wlr-protocols

# sudo apt update && sudo apt install -y labwc sway wlr-randr wmenu xfce4-terminal thunar wl-clipboard xwayland build-essential git pkg-config libwayland-dev wayland-protocols libxkbcommon-dev freerdp3-dev libwinpr3-dev libpipewire-0.3-dev libssl-dev linux-libc-dev zlib1g-dev
# git clone https://gitlab.freedesktop.org/wlroots/wlr-protocols.git
# sudo make -C wlr-protocols install

#git clone https://github.com/danilofalcao/wayrdp.git
#cd wayrdp
#make
#sudo install -Dm755 build/wayrdp /usr/local/bin/wayrdp
#sudo install -Dm755 build/wayrdp-probe /usr/local/bin/wayrdp-probe

# xfreerdp3 /v:bios:3389 /u:admin /p:admin /sec:tls /cert:tofu /w:1600 /h:896

# Usage: ./start-wayrdp.sh [labwc|sway]
COMPOSITOR="${COMPOSITOR:-${1:-labwc}}"

configure_wayrdp() {
    wayrdp_dir="${XDG_CONFIG_HOME:-$HOME/.config}/wayrdp"
    wayrdp_share="${XDG_DATA_HOME:-$HOME/.local/share}/wayrdp"
    mkdir -p "${wayrdp_dir}" "${wayrdp_share}"
    chmod 700 "${wayrdp_dir}" "${wayrdp_share}"

    if [ ! -s "${wayrdp_dir}/wayrdp.conf" ]
    then
        pw_hash=$(printf '%s\n' "admin" | wayrdp --hash-password)
cat << EOF > "${wayrdp_dir}/wayrdp.conf"
port = 3389
bind = 0.0.0.0
username = admin
password_hash = ${pw_hash}
EOF
        chmod 600 "${wayrdp_dir}/wayrdp.conf"
    fi
}

main() {
    if ! command -v "${COMPOSITOR}" >/dev/null 2>&1; then
        echo "Error: Compositor '${COMPOSITOR}' not found." >&2
        exit 1
    fi

    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    export WLR_BACKENDS=headless
    export WLR_RENDERER=pixman
    export WLR_LIBINPUT_NO_DEVICES=1

    # Both Sway and labwc inherit these wlroots XKB defaults
    export XKB_DEFAULT_LAYOUT=us,ru
    export XKB_DEFAULT_OPTIONS=grp:alt_shift_toggle

    # Optional: Set initial headless resolution (works on newer wlroots / labwc)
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

    # Wait for headless output to register and apply resolution before starting wayrdp
    if command -v wlr-randr >/dev/null 2>&1; then
        for _ in 1 2 3 4 5 6 7 8 9 10; do
            out=$(wlr-randr 2>/dev/null | awk '/^[^[:space:]]/ {print $1; exit}')
            if [ -n "${out}" ] && wlr-randr --output "${out}" --custom-mode "${WAYRDP_RES:-1600x896}" 2>/dev/null; then
                break
            fi
            sleep 0.2
        done
    fi

    # Import environment into systemd user session so PipeWire audio & portals work
    systemctl --user import-environment WAYLAND_DISPLAY XDG_RUNTIME_DIR XKB_DEFAULT_LAYOUT XKB_DEFAULT_OPTIONS

    trap 'kill "${comp_pid}" 2>/dev/null' EXIT INT TERM

    # Verify compositor readiness before listening
    wayrdp --check

    exec wayrdp
}

configure_wayrdp
main
