#!/bin/sh
set -ex

# ------------------------------------------------------------
#  With kiwi-ng no `function` is possible in script
# ------------------------------------------------------------

# ------------------------------------------------------------
#  Common config
# ------------------------------------------------------------
# Locale
sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
# Generate the locale
locale-gen
# Set the default system locale
update-locale LANG=en_US.UTF-8

# Enable core system services
usermod -aG ssl-cert xrdp
systemctl enable ssh
systemctl enable NetworkManager
systemctl disable networking || true
#systemctl enable qemu-guest-agent
systemctl enable xrdp
systemctl enable libvirtd
systemctl --global enable pipewire.socket pipewire-pulse.socket wireplumber.service
systemctl disable dnsmasq
# Enable first boot service
systemctl enable first-boot.service
# TigerVNC
systemctl enable tigervncserver@:1.service

# Clean instance-specific state so everything initializes fresh on first boot
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_*
rm -f /etc/xrdp/cert.pem /etc/xrdp/key.pem /etc/xrdp/rsakeys.ini
rm -f /etc/ssl/certs/ssl-cert-snakeoil.pem /etc/ssl/private/ssl-cert-snakeoil.key

apt-get clean
rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/* /tmp/* /var/tmp/*

# fix admin user
chown -R 10001:10001 /home/admin/
# TigerVNC
chmod 700 /home/admin/.config/tigervnc
chmod 600 /home/admin/.config/tigervnc/passwd
