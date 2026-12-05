#!/bin/sh
set -ex

# ------------------------------------------------------------
#  Mimic `cloud-init` as an OpenRC first-boot service
# ------------------------------------------------------------

flip_hypervisor() {
    # Replaced systemd-detect-virt with DMI / hypervisor flag checks
    VIRT=$(cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name 2>/dev/null || echo "unknown")

    case "$VIRT" in
        *KVM*|*QEMU*|*Bochs*)
            for svc in vmtoolsd open-vm-tools vgauthd; do
                rc-service "$svc" stop 2>/dev/null || true
                rc-update del "$svc" default 2>/dev/null || true
            done
            rc-update add qemu-guest-agent default 2>/dev/null || true
            rc-service qemu-guest-agent start 2>/dev/null || true
            ;;
        *VMware*|*VMW*)
            rc-service qemu-guest-agent stop 2>/dev/null || true
            rc-update del qemu-guest-agent default 2>/dev/null || true
            for svc in vmtoolsd open-vm-tools vgauthd; do
                rc-update add "$svc" default 2>/dev/null || true
                rc-service "$svc" start 2>/dev/null || true
            done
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
    # 5. Clean up one-off OpenRC service and script
    rc-update del first-boot default 2>/dev/null || true
    rm -f /etc/init.d/first-boot
    # rm -f /usr/local/sbin/first-boot.sh
}

# 1. Generate host SSH keys if missing
/usr/bin/ssh-keygen -A
flip_hypervisor
expand_partitions
clean_up
