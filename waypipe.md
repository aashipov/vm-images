# waypipe to connect to remote box

Adjust host sway config, use `$mod+Pause` keys to switch between modes

```ini
# Pass key strokes via waypipe
mode "passthrough" {
    bindsym $mod+Pause mode "default"
}
bindsym $mod+Pause mode "passthrough"
```

```sh
sudo pacman -S --needed waypipe vulkan-swrast
waypipe --no-gpu --compress zstd=3 ssh admin@bios sway
```
