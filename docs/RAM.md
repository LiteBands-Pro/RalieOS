# Memory budget (projection; measure with scripts/measure.sh)
| Component | MB |
|---|---|
| Kernel, slab, drivers | 70 |
| systemd, journald (50M cap), udevd | 25 |
| NetworkManager + wpa_supplicant | 25 |
| BlueZ, polkit, power-profiles-daemon, upower | 35 |
| PipeWire + WirePlumber + pulse | 35 |
| greetd session (cage/greeter exit after login) | 5 |
| Hyprland + hyprbars | 75 |
| Quickshell (bar, dock, wallpaper, notifications) | 80 |
| hypridle, hyprpolkitagent, aether-placed (bash+socat) | 25 |
| Portals, misc | 10 |
| zram overhead | 5 |
| **Total** | **~390** |
Lazy-loaded (0 MB when closed): launcher, panel, overview, switcher, layouts, settings, welcome, toasts, widgets.
On-demand: cups (socket), fprintd, fwupd, cliphist, wf-recorder, Flatpak store.
