# Memory budget (projection; measure with scripts/measure.sh)
Goal: real idle use < 500 MB (hard limit), projection 350 MB. The projection is a sum of estimates, NOT a measurement; `tests/test-ram-budget.sh` keeps the table and its total honest.
| Component | MB |
|---|---|
| Kernel, slab, drivers | 70 |
| systemd, journald (20M RAM cap), udevd | 20 |
| NetworkManager + wpa_supplicant | 20 |
| BlueZ, polkit, power-profiles-daemon, upower | 28 |
| PipeWire + WirePlumber + pulse | 30 |
| greetd session (cage/greeter exit after login) | 5 |
| Hyprland + hyprbars | 70 |
| Quickshell (bar, dock, wallpaper at <= 2560 px, notifications) | 58 |
| hypridle, hyprpolkitagent, aether-placed (bash+socat) | 18 |
| Portals, misc | 10 |
| zram overhead | 5 |
| **Total** | **334** |

Where the ~55 MB versus the first projection (390) comes from (all estimates):
- `MALLOC_ARENA_MAX=2` (session env + systemd `DefaultEnvironment`, config/etc/systemd/memory.conf): about -22 MB on Quickshell/polkit agent, -15 MB on system daemons.
- Wallpaper decoded at most 2560 px wide (shell/Wallpaper.qml): about -15 MB on a 4K screen, 0 on 1080p.
- journald RAM cap 20 MB (was counted at 50).
The numbers are rounded so the table sums exactly; on 1080p screens the wallpaper saving is 0, which is covered by the 16 MB headroom to 350.
Lazy-loaded (0 MB when closed): launcher, panel, overview, switcher, layouts, settings, welcome, toasts, widgets.
On-demand: cups (socket), fprintd, fwupd, cliphist, wf-recorder, Flatpak store.
