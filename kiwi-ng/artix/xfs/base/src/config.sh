#!/bin/sh
set -ex

# ------------------------------------------------------------
#  With kiwi-ng no `function` keyword is possible in script
# ------------------------------------------------------------

# Initialize pacman keyring for first-boot package installs
pacman-key --init
pacman-key --populate artix

# Fix sudo for wheel
chmod 0440 /etc/sudoers.d/wheel
visudo -c

# Enable core system services
rc-update add sshd default
rc-update add NetworkManager default
rc-update add qemu-guest-agent default

# Force QEMU/KVM storage and XFS filesystem drivers into the initramfs
sed -i 's/^MODULES=.*/MODULES=(virtio virtio_blk virtio_pci virtio_scsi xfs)/' /etc/mkinitcpio.conf
sed -i 's/^HOOKS=.*/HOOKS=(base udev autodetect modconf block filesystems fsck)/' /etc/mkinitcpio.conf

# Regenerate initramfs (since initrd_system="none" is set in config.xml)
mkinitcpio -P

# Clean instance-specific state so cloud-init initializes fresh on first boot
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_*
