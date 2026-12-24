#!/bin/sh
set -ex

# ------------------------------------------------------------
#  Mimic `cloud-init` as `first-boot.service`
# ------------------------------------------------------------

generate_certificates() {
    # 1. Generate host SSH keys if missing
    /usr/bin/ssh-keygen -A
    make-ssl-cert generate-default-snakeoil --force-overwrite
    openssl req -x509 -newkey rsa:4096 -nodes -keyout /etc/xrdp/key.pem -out /etc/xrdp/cert.pem -days 3650 -subj "/CN=$(hostname -f)"
    xrdp-keygen xrdp auto
    chown root:root /etc/xrdp/cert.pem
    chmod 644 /etc/xrdp/cert.pem
    chown root:xrdp /etc/xrdp/key.pem
    chmod 640 /etc/xrdp/key.pem
    chown root:xrdp /etc/xrdp/rsakeys.ini
    chmod 640 /etc/xrdp/rsakeys.ini
}

flip_hypervisor() {
    VIRT=$(systemd-detect-virt 2>/dev/null || cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo "unknown")

    case "$VIRT" in
        *kvm*|*qemu*|*QEMU*)
            systemctl disable --now vmtoolsd.service open-vm-tools.service vgauthd.service virtualbox-guest-utils.service vboxadd.service vboxadd-service.service hyperv-daemons.service hv-kvp-daemon.service hv-vss-daemon.service hv-fcopy-daemon.service 2>/dev/null || true
            systemctl enable --now qemu-guest-agent.service 2>/dev/null || true
            ;;
        *vmware*|*VMware*)
            systemctl disable --now qemu-guest-agent.service virtualbox-guest-utils.service vboxadd.service vboxadd-service.service hyperv-daemons.service hv-kvp-daemon.service hv-vss-daemon.service hv-fcopy-daemon.service 2>/dev/null || true
            systemctl enable --now vmtoolsd.service open-vm-tools.service vgauthd.service 2>/dev/null || true
            ;;
        *oracle*|*Oracle*|*virtualbox*|*VirtualBox*|*innotek*)
            systemctl disable --now qemu-guest-agent.service vmtoolsd.service open-vm-tools.service vgauthd.service hyperv-daemons.service hv-kvp-daemon.service hv-vss-daemon.service hv-fcopy-daemon.service 2>/dev/null || true
            systemctl enable --now virtualbox-guest-utils.service vboxadd.service vboxadd-service.service 2>/dev/null || true
            ;;
        *microsoft*|*Microsoft*)
            systemctl disable --now qemu-guest-agent.service vmtoolsd.service open-vm-tools.service vgauthd.service virtualbox-guest-utils.service vboxadd.service vboxadd-service.service 2>/dev/null || true
            systemctl enable --now hyperv-daemons.service hv-kvp-daemon.service hv-vss-daemon.service hv-fcopy-daemon.service 2>/dev/null || true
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
            systemctl disable --now qemu-guest-agent.service vmtoolsd.service open-vm-tools.service vgauthd.service virtualbox-guest-utils.service vboxadd.service vboxadd-service.service hyperv-daemons.service hv-kvp-daemon.service hv-vss-daemon.service hv-fcopy-daemon.service 2>/dev/null || true
            ;;
    esac
}

expand_partitions() {
    # 2. Detect root partition and parent disk
    ROOT_DEV=$(findmnt -n -o SOURCE /)
    DISK_DEV="/dev/$(lsblk -dno PKNAME "$ROOT_DEV")"
    PART_NUM=$(cat "/sys/class/block/$(basename "$ROOT_DEV")/partition")

    # 3. Fix GPT backup header and expand root partition to 100%
    printf "Fix\n" | parted ---pretend-input-tty "$DISK_DEV" print >/dev/null 2>&1 || true
    printf "Yes\n" | parted ---pretend-input-tty "$DISK_DEV" resizepart "$PART_NUM" 100%
    partprobe "$DISK_DEV" || true

    # 4. Grow the XFS filesystem online
    xfs_growfs /
}

adjust_default_network() {
    DEFAULT_NETWORK_NAME=default
    if virsh net-list | grep -q "${DEFAULT_NETWORK_NAME}"
    then
        virsh net-destroy "${DEFAULT_NETWORK_NAME}"
    fi
    if virsh net-list --all | grep -q "${DEFAULT_NETWORK_NAME}"
    then
        virsh net-undefine "${DEFAULT_NETWORK_NAME}"
        sleep 5
    fi
    NETWORK_XML=/tmp/network.xml
cat << 'EOF' > /tmp/network.xml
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
    rm "${NETWORK_XML}"
    virsh net-autostart "${DEFAULT_NETWORK_NAME}"
    unset DEFAULT_NETWORK_NAME NETWORK_XML
}

clean_dns_up() {
    rm -f /etc/resolv.conf
    ln -sf /run/resolvconf/resolv.conf /etc/resolv.conf
    mkdir -p /run/resolvconf
    resolvconf -u
}

clean_up() {
    # 5. Clean up one-off service and script
    systemctl disable first-boot.service
    rm -f /etc/systemd/system/first-boot.service
    systemctl daemon-reload
}

generate_certificates
flip_hypervisor
expand_partitions
adjust_default_network
clean_dns_up
clean_up
