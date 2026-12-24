# Opinionated Debian box (baremetal, VM host, developer workstation, VDI...)

## Baremetal WiFi

```sh
nmcli connection show
nmcli radio wifi on
nmcli device wifi list
nmcli device wifi connect <WiFi network name> password <password>
```

## Switch to `ifupdown`

Check Ethernet interface name via `ip a`

Adjust `/etc/network/interfaces.d/eth` to fit your setup

```sh
sudo systemctl disable --now NetworkManager
sudo systemctl enable --now networking
ping google.com
```
