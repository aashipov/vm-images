#!/bin/sh
set -ex

# ------------------------------------------------------------
#  Mimic `cloud-init` as `first-boot.service`
# ------------------------------------------------------------

# 1. Generate host SSH keys if missing
/usr/bin/ssh-keygen -A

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

# 5. Clean up one-off service and script
systemctl disable first-boot.service
rm -f /etc/systemd/system/first-boot.service
#rm -f /usr/local/sbin/first-boot.sh
systemctl daemon-reload
