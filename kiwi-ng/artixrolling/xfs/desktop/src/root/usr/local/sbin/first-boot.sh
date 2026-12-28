#!/bin/sh
set -ex

# ------------------------------------------------------------
#  Mimic `cloud-init` as an OpenRC first-boot service (Artix)
# ------------------------------------------------------------

generate_certificates() {
    # 1. Generate host SSH keys if missing
    /usr/bin/ssh-keygen -A

    # 2. Generate xrdp TLS certificates and RSA keys
    openssl req -x509 -newkey rsa:4096 -nodes \
        -keyout /etc/xrdp/key.pem \
        -out /etc/xrdp/cert.pem \
        -days 3650 \
        -subj "/CN=$(hostname -f 2>/dev/null || hostname)"
    xrdp-keygen xrdp auto

    chown root:root /etc/xrdp/cert.pem
    chmod 644 /etc/xrdp/cert.pem
    chown root:xrdp /etc/xrdp/key.pem
    chmod 640 /etc/xrdp/key.pem
    chown root:xrdp /etc/xrdp/rsakeys.ini
    chmod 640 /etc/xrdp/rsakeys.ini

    # Restart xrdp if it started before certificates existed
    rc-service xrdp restart 2>/dev/null || true
    rc-service xrdp-sesman restart 2>/dev/null || true
}

manage_services() {
    ACTION="$1"
    shift
    for svc in "$@"; do
        if [ "$ACTION" = "enable" ]; then
            rc-update add "$svc" default 2>/dev/null || true
            rc-service "$svc" start 2>/dev/null || true
        else
            rc-service "$svc" stop 2>/dev/null || true
            rc-update del "$svc" default 2>/dev/null || true
        fi
    done
}

flip_hypervisor() {
    # Replaced systemd-detect-virt with DMI sys_vendor / product_name inspection
    VIRT=$(cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name 2>/dev/null || echo "unknown")

    QEMU_SVCS="qemu-guest-agent"
    VMWARE_SVCS="vmtoolsd open-vm-tools vgauthd"
    VBOX_SVCS="vboxservice virtualbox-guest-utils vboxadd vboxadd-service"
    HYPERV_SVCS="hv_kvp_daemon hv_vss_daemon hv_fcopy_daemon hyperv-daemons"

    case "$VIRT" in
        *KVM*|*QEMU*|*Bochs*)
            manage_services disable $VMWARE_SVCS $VBOX_SVCS $HYPERV_SVCS
            manage_services enable $QEMU_SVCS
            ;;
        *VMware*|*VMW*)
            manage_services disable $QEMU_SVCS $VBOX_SVCS $HYPERV_SVCS
            manage_services enable $VMWARE_SVCS
            ;;
        *Oracle*|*VirtualBox*|*innotek*)
            manage_services disable $QEMU_SVCS $VMWARE_SVCS $HYPERV_SVCS
            manage_services enable $VBOX_SVCS
            ;;
        *Microsoft*)
            manage_services disable $QEMU_SVCS $VMWARE_SVCS $VBOX_SVCS
            manage_services enable $HYPERV_SVCS
            mkdir -p /etc/X11/xorg.conf.d
            cat << 'EOF' > /etc/X11/xorg.conf.d/99-hyperv-fbdev.conf
Section "Device"
    Identifier "HyperV-VGA"
    Driver "fbdev"
    BusID "PCI:0:8:0"
    Option "fbdev" "/dev/fb0"
EndSection
EOF
            ;;
        *)
            manage_services disable $QEMU_SVCS $VMWARE_SVCS $VBOX_SVCS $HYPERV_SVCS
            ;;
    esac
}

expand_partitions() {
    # 3. Detect root partition and parent disk
    ROOT_DEV=$(findmnt -n -o SOURCE /)
    DISK_DEV="/dev/$(lsblk -dno PKNAME "$ROOT_DEV")"
    PART_NUM=$(cat "/sys/class/block/$(basename "$ROOT_DEV")/partition")

    # 4. Fix GPT backup header and expand root partition to 100%
    printf "Fix\n" | parted ---pretend-input-tty "$DISK_DEV" print >/dev/null 2>&1 || true
    printf "Yes\n" | parted ---pretend-input-tty "$DISK_DEV" resizepart "$PART_NUM" 100%
    partprobe "$DISK_DEV" || true

    # 5. Grow the XFS filesystem online
    xfs_growfs /
}

adjust_default_network() {
    # Ensure libvirtd is running before invoking virsh
    if ! rc-service libvirtd status >/dev/null 2>&1; then
        rc-service virtlogd start 2>/dev/null || true
        rc-service libvirtd start 2>/dev/null || true
        sleep 2
    fi

    DEFAULT_NETWORK_NAME=default
    if virsh net-list | grep -q "${DEFAULT_NETWORK_NAME}"; then
        virsh net-destroy "${DEFAULT_NETWORK_NAME}"
    fi
    if virsh net-list --all | grep -q "${DEFAULT_NETWORK_NAME}"; then
        virsh net-undefine "${DEFAULT_NETWORK_NAME}"
        sleep 5
    fi

    NETWORK_XML=/tmp/network.xml
    cat << 'EOF' > "${NETWORK_XML}"
<network>
  <name>default</name>
  <forward mode='nat'/>
  <bridge name='virbr0' stp='on' delay='0'/>
  <ip address='192.168.123.1' netmask='255.255.255.0'>
    <dhcp>
      <range start='192.168.123.2' end='192.168.123.254'/>
    </dhcp>
  </ip>
</network>
EOF
    virsh net-define "${NETWORK_XML}"
    virsh net-start "${DEFAULT_NETWORK_NAME}"
    rm -f "${NETWORK_XML}"
    virsh net-autostart "${DEFAULT_NETWORK_NAME}"
    unset DEFAULT_NETWORK_NAME NETWORK_XML
}

clean_up() {
    # 6. Clean up one-off OpenRC service and script
    rc-update del first-boot default 2>/dev/null || true
    rm -f /etc/init.d/first-boot
}

generate_certificates
flip_hypervisor
expand_partitions
adjust_default_network
clean_up
