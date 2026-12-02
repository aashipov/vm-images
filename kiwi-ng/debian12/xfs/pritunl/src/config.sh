#!/bin/sh
set -e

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
# Enable root SSH
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
# Enable core system services
systemctl enable ssh
systemctl enable qemu-guest-agent

# Pritunl
systemctl enable pritunl mongod

cat << 'EOF' >> /etc/security/limits.conf
* hard nofile 64000
* soft nofile 64000
root hard nofile 64000
root soft nofile 64000
EOF

# ------------------------------------------------------------
#  Clean up
# ------------------------------------------------------------
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
# Drop `prepare` stage auto-generated SSH keys
rm -f /etc/ssh/ssh_host_*
