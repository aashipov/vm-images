# Opinionated Arch box (baremetal, developer workstation, VDI...)

## Baremetal WiFi

```sh
nmcli connection show
nmcli radio wifi on
nmcli device wifi list
nmcli device wifi connect <WiFi network name> password <password>
```

## Baremetal X Window Server

Log-in as `admin/admin`, launch `startx` (no vital need for Display Manager)

## RDP

`xrdp` + `openbox` on 3389, `weston-runner` on 3390
