#!/bin/sh
set -ex

# ------------------------------------------------------------
#  With kiwi-ng no `function` is possible in script
# ------------------------------------------------------------

# Initialize pacman keyring for first-boot package installs
pacman-key --init
pacman-key --populate archlinux

# Timezone
ln -sf /usr/share/zoneinfo/Europe/Moscow /etc/localtime

# Locale
sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
locale-gen

# visudo
ln -sf /usr/bin/vim /usr/bin/vi
# Configure sudoers permissions
chown root:root /etc/sudoers.d/10-wheel
chmod 0440 /etc/sudoers.d/10-wheel
visudo -cf /etc/sudoers.d/10-wheel

# xrdp with xorkxrdp
pacman -U --noconfirm /tmp/xrdp*.pkg.tar.zst
pacman -U --noconfirm /tmp/xorgxrdp*.pkg.tar.zst
systemctl enable xrdp
# wayrdp
pacman -U --noconfirm /tmp/wayrdp*.pkg.tar.zst

# Enable core system services
systemctl enable sshd
systemctl enable NetworkManager
systemctl enable qemu-guest-agent
systemctl enable libvirtd
systemctl --global enable pipewire.socket pipewire-pulse.socket wireplumber.service
systemctl disable dnsmasq
# Enable first boot service
systemctl enable first-boot.service
# TigerVNC
systemctl enable vncserver@:1.service

# Enable DNS resolution via systemd-resolved
systemctl enable systemd-resolved
ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

# Force QEMU/KVM storage and XFS filesystem drivers into the initramfs
sed -i 's/^MODULES=.*/MODULES=(virtio virtio_blk virtio_pci virtio_scsi xfs)/' /etc/mkinitcpio.conf
sed -i 's/^HOOKS=.*/HOOKS=(base systemd modconf block filesystems fsck)/' /etc/mkinitcpio.conf

# Regenerate initramfs (since initrd_system="none" is set in config.xml)
mkinitcpio -P

# Clean instance-specific state so cloud-init initializes fresh on first boot
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_*
rm -f /etc/xrdp/cert.pem /etc/xrdp/key.pem /etc/xrdp/rsakeys.ini

pacman -Scc --noconfirm
rm -rf /usr/share/doc/* /usr/share/man/* /usr/share/gtk-doc/*
find /usr/share/locale -mindepth 1 -maxdepth 1 ! -name 'en*' -exec rm -rf {} +
rm -rf /tmp/* /var/tmp/*

# fix admin user
chown -R 10001:10001 /home/admin/
# TigerVNC
chmod 700 /home/admin/.vnc
chmod 600 /home/admin/.vnc/passwd
