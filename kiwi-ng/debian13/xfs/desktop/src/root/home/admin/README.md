# Opinionated Debian box (baremetal, VM host, developer workstation, VDI...)

## Baremetal WiFi

```sh
nmcli connection show
nmcli radio wifi on
nmcli device wifi list
nmcli device wifi connect <WiFi network name> password <password>
```

## Switch to `ifupdown`

Check Ethernet interface name via `ip a`, adjust `/etc/network/interfaces.d/eth` accordingly

```sh
sudo systemctl disable --now NetworkManager
sudo systemctl enable --now networking
ping google.com
```

## Baremetal X Window Server

Log-in as `admin/admin`, launch `startx` (no vital need for Display Manager)

## RDP

`xrdp` + `openbox` on 3389, `weston-runner` on 3390
