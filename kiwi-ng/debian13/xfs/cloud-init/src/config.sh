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
systemctl enable ssh
systemctl enable NetworkManager
systemctl enable qemu-guest-agent
systemctl enable cloud-init-main cloud-init-local cloud-init-network cloud-config cloud-final

# Clean instance-specific state so cloud-init initializes fresh on first boot
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_*
cloud-init clean --logs
