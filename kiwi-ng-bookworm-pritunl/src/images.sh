#!/bin/sh
set -e

# ------------------------------------------------------------
#  With kiwi-ng no `function` keyword is possible in script
# ------------------------------------------------------------

# ------------------------------------------------------------
#  Per-host config
# ------------------------------------------------------------
# Hostname
echo "debian" > /etc/hostname

# Domain
cat << 'EOF' > /etc/hosts
127.0.0.1   localhost
127.0.1.1   ://sys.com debian

# IPv6
::1 localhost ip6-localhost ip6-loopback
ff02::1 ip6-allnodes
ff02::2 ip6-allrouters
EOF

# Networking
systemctl enable networking.service

cat << 'EOF' > /etc/network/interfaces
source /etc/network/interfaces.d/*

auto lo
iface lo inet loopback

allow-hotplug eth0
iface eth0 inet dhcp

# --- Static IP Configuration (comment out 'iface eth0 inet dhcp' above to use) ---
# iface eth0 inet static
#     address 192.168.1.100/24
#     gateway 192.168.1.1
#     dns-nameservers 192.168.1.1 8.8.8.8
#     dns-search sys.com
EOF

# DNS (resolvconf with 8.8.8.8 as fallback after DHCP DNS)
mkdir -p /etc/resolvconf/resolv.conf.d
cat << 'EOF' > /etc/resolvconf/resolv.conf.d/tail
nameserver 8.8.8.8
EOF

rm -f /etc/resolv.conf
ln -sf /run/resolvconf/resolv.conf /etc/resolv.conf
mkdir -p /run/resolvconf
resolvconf -u

# Enable first boot service
systemctl enable first-boot.service
