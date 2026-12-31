#!/bin/sh

#sudo apt update && sudo apt install --no-install-recommends -y git build-essential pkg-config wayland-scanner libwayland-dev wayland-protocols wlr-protocols libxkbcommon-dev freerdp3-dev libwinpr3-dev libpipewire-0.3-dev libssl-dev linux-libc-dev openssl

# sudo pacman -S --needed sway wmenu xfce4-terminal thunar wl-clipboard xorg-xwayland base-devel git wayland wayland-protocols libxkbcommon freerdp libpipewire openssl wlr-protocols

#git clone https://github.com/danilofalcao/wayrdp.git
#cd wayrdp
#make
#sudo install -Dm755 build/wayrdp /usr/local/bin/wayrdp
#sudo install -Dm755 build/wayrdp-probe /usr/local/bin/wayrdp-probe

# xfreerdp3 /v:bios:3389 /u:admin /p:admin /sec:tls /gfx:rfx /cert:tofu /w:1600 /h:896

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
    export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    export WLR_BACKENDS=headless
    export WLR_LIBINPUT_NO_DEVICES=1

    # Set XKB variables BEFORE Sway and wayrdp start so both inherit us,ru
    export XKB_DEFAULT_LAYOUT=us,ru
    export XKB_DEFAULT_OPTIONS=grp:alt_shift_toggle

    sway &
    sway_pid=$!

    # Wait up to 5 seconds for Sway's Wayland socket to appear
    for _ in 1 2 3 4 5 6 7 8 9 10
    do
        sock=$(ls -t "${XDG_RUNTIME_DIR}"/wayland-* 2>/dev/null | grep -v '\.lock$' | head -n1)
        [ -n "${sock}" ] && break
        sleep 0.5
    done

    export WAYLAND_DISPLAY=$(basename "${sock}")

    # Import environment into systemd user session so PipeWire audio & portals work
    systemctl --user import-environment WAYLAND_DISPLAY XDG_RUNTIME_DIR XKB_DEFAULT_LAYOUT XKB_DEFAULT_OPTIONS

    trap 'kill "${sway_pid}" 2>/dev/null' EXIT INT TERM

    # Verify compositor readiness before listening
    wayrdp --check

    exec wayrdp
}

configure_wayrdp
main
