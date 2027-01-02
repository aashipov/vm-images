# Opinionated Arch box (baremetal, developer workstation, VDI...)

## Baremetal WiFi

```sh
nmcli connection show
nmcli radio wifi on
nmcli device wifi list
nmcli device wifi connect <WiFi network name> password <password>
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

## RDP & VNC

### xrdp + xorgxrdp

`xrdp` + `openbox` by default on 3389

### TigerVNC

5901 port, password is `admin`

### wayrdp

As `admin/admin`

```sh
sudo loginctl enable-linger "$USER"
## Reload user units and enable wayrdp at boot
systemctl --user daemon-reload
systemctl --user disable --now wayvnc-launcher.service
systemctl --user enable --now wayrdp-launcher.service
```

```sh
xfreerdp3 /v:bios:3390 /u:admin /p:admin /sec:tls /cert:tofu /w:1600 /h:896 /rfx /gfx:rfx
wlfreerdp3 /v:bios:3390 /u:admin /p:admin /sec:tls /cert:tofu /w:1600 /h:896 /rfx /gfx:rfx
sdl-freerdp3 /v:bios:3390 /u:admin /p:admin /sec:tls /cert:tofu /w:1600 /h:896 /rfx /gfx:rfx
```

## waypipe (Wayland to Wayland)

```sh
sudo pacman -S --needed waypipe vulkan-swrast
waypipe --no-gpu --compress zstd=3 ssh admin@bios sway
```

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
