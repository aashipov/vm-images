#!/bin/sh
set -ex

# ------------------------------------------------------------
#  With kiwi-ng no `function` is possible in script
# ------------------------------------------------------------

# ------------------------------------------------------------
#  Common config
# ------------------------------------------------------------

# Tweak dnf
echo "install_weak_deps=False" >> /etc/dnf/dnf.conf

# Enable core system services
systemctl enable sshd
systemctl enable NetworkManager
systemctl enable qemu-guest-agent
systemctl enable xrdp
systemctl enable libvirtd
systemctl --global enable pipewire.socket pipewire-pulse.socket wireplumber.service
systemctl disable dnsmasq
# Enable first boot service
systemctl enable first-boot.service

# Disable SELinux in configuration
if [ -f /etc/selinux/config ]; then
    sed -i 's/^SELINUX=.*/SELINUX=disabled/' /etc/selinux/config
fi

# Prevent xrdp "server_paint_rect_shmfd: bad geometry" on non-64-aligned heights
if [ -f /etc/xrdp/xrdp.ini ]; then
    sed -i 's/^use_gfx=.*/use_gfx=false/' /etc/xrdp/xrdp.ini
    grep -q '^use_gfx=' /etc/xrdp/xrdp.ini || sed -i '/^\[Globals\]/a use_gfx=false' /etc/xrdp/xrdp.ini
fi

# Prevent first-boot relabeling
rm -f /.autorelabel

# Clean instance-specific state so everything initializes fresh on first boot
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_*
rm -f /etc/xrdp/cert.pem /etc/xrdp/key.pem /etc/xrdp/rsakeys.ini

dnf clean all

# fix admin user
chown -R 10001:10001 /home/admin/
