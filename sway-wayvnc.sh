#!/bin/sh

# sudo apt update && sudo apt install --no-install-recommends sway wayvnc wmenu xfce4-terminal thunar wl-clipboard xwayland libglib2.0-bin dconf-gsettings-backend
# vncviewer debian::5900 -FullScreen
# Ctrl+Alt+M to launch tigervnc pop-up menu

configure_wayvnc() {
    wayvnc_dir="${HOME}/.config/wayvnc"
    mkdir -p "${wayvnc_dir}"
    chmod 700 "${wayvnc_dir}"

    if [ ! -s "${wayvnc_dir}/rsa_key.pem" ]
    then
        ssh-keygen -m pem -f "${wayvnc_dir}/rsa_key.pem" -t rsa -N ""
    fi

    if [ ! -s "${wayvnc_dir}/tls_key.pem" ] || [ ! -s "${wayvnc_dir}/tls_cert.pem" ]
    then
        openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes \
            -keyout "${wayvnc_dir}/tls_key.pem" \
            -out "${wayvnc_dir}/tls_cert.pem" \
            -subj "/CN=wayvnc"
    fi

    if [ ! -s "${wayvnc_dir}/config" ]
    then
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
    export WLR_BACKENDS=headless
    export WLR_LIBINPUT_NO_DEVICES=1
    # export WLR_RENDERER=pixman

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
    trap 'kill "${sway_pid}" 2>/dev/null' EXIT INT TERM

    wayvnc 0.0.0.0 5900
}

configure_wayvnc
main
