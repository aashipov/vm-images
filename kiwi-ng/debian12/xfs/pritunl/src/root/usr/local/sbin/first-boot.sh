#!/bin/sh
set -ex

# ------------------------------------------------------------
#  Mimic `cloud-init` as `first-boot.service`
# ------------------------------------------------------------

flip_hypervisor() {
    VIRT=$(systemd-detect-virt 2>/dev/null || cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo "unknown")

    case "$VIRT" in
        *kvm*|*qemu*|*QEMU*)
            systemctl disable --now vmtoolsd.service open-vm-tools.service vgauthd.service 2>/dev/null || true
            systemctl enable --now qemu-guest-agent.service 2>/dev/null || true
            ;;
        *vmware*|*VMware*)
            systemctl disable --now qemu-guest-agent.service 2>/dev/null || true
            systemctl enable --now vmtoolsd.service open-vm-tools.service vgauthd.service 2>/dev/null || true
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

clean_up() {
    # 5. Clean up one-off service and script
    systemctl disable first-boot.service
    rm -f /etc/systemd/system/first-boot.service
    #rm -f /usr/local/sbin/first-boot.sh
    systemctl daemon-reload
}

# 1. Generate host SSH keys if missing
/usr/bin/ssh-keygen -A
flip_hypervisor
expand_partitions
clean_up
