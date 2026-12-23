#!/bin/sh
set -e

# ------------------------------------------------------------
#  With kiwi-ng no `function` keyword is possible in script
# ------------------------------------------------------------

# ------------------------------------------------------------
#  Per-host config
# ------------------------------------------------------------

# Networking
systemctl enable networking.service

# DNS (resolvconf with 8.8.8.8 as fallback after DHCP DNS)
rm -f /etc/resolv.conf
ln -sf /run/resolvconf/resolv.conf /etc/resolv.conf
mkdir -p /run/resolvconf
resolvconf -u

# Enable first boot service
systemctl enable first-boot.service
