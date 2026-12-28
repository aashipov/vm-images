#!/bin/sh
set -ex

# ------------------------------------------------------------
#  With kiwi-ng no `function` is possible in script
# ------------------------------------------------------------

# Initialize pacman keyring for first-boot package installs
pacman-key --init
pacman-key --populate artix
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

# Enable boot-level OpenRC services
rc-update add elogind boot
rc-update add udev boot
rc-update add udev-trigger boot

# Enable default-runlevel OpenRC services
rc-update add dbus default
rc-update add sshd default
rc-update add NetworkManager default
rc-update add cronie default
rc-update add qemu-guest-agent default
rc-update add virtlogd default
rc-update add libvirtd default
rc-update add xrdp default
rc-update add xrdp-sesman default
rc-update add first-boot default

# Ensure dnsmasq is not enabled globally (libvirt spawns its own instance)
rc-update del dnsmasq default || true

# DNS: systemd-resolved does not exist on Artix; let NetworkManager manage /etc/resolv.conf
rm -f /etc/resolv.conf
touch /etc/resolv.conf

# Force QEMU/KVM storage and XFS filesystem drivers into the initramfs (udev instead of systemd)
sed -i 's/^MODULES=.*/MODULES=(virtio virtio_blk virtio_pci virtio_scsi xfs)/' /etc/mkinitcpio.conf
sed -i 's/^HOOKS=.*/HOOKS=(base udev autodetect modconf block filesystems fsck)/' /etc/mkinitcpio.conf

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
