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

### xrdp + xorgxrdp

`xrdp` + `openbox` by default on 3389

### wayrdp

As `admin/admin`

```sh
sudo loginctl enable-linger "$USER"
## Reload user units and enable wayrdp at boot
systemctl --user daemon-reload
systemctl --user enable --now wayrdp-launcher.service
```
