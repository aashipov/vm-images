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

## i3/Sway configuration for waypipe/VNC

Adjust host sway config, use `$mod+Pause` keys to switch between modes

```ini
# Pass key strokes via waypipe
mode "passthrough" {
    bindsym $mod+Pause mode "default"
}
bindsym $mod+Pause mode "passthrough"
```

## Baremetal X Window Server

Log-in as `admin/admin`, launch `startx` (no vital need for Display Manager)

## RDP

### xrdp + xorgxrdp

`xrdp` + `openbox`, 3389 port, `admin/admin`

### TigerVNC

5901 port, password is `admin`

## wayvnc

```sh
sudo loginctl enable-linger "$USER"
## Reload user units and enable wayvnc at boot
systemctl --user daemon-reload
systemctl --user disable --now wayrdp-launcher.service
systemctl --user enable --now wayvnc-launcher.service
```

```sh
vncviewer bios::5900
```
