# Memory budget (projection; measure with scripts/measure.sh)
Target hardware: 4 GB–6 GB RAM PCs and QEMU/KVM VMs. Budget: idle session (logged in, upstream Caelestia shell running,
no apps open) **<= 1200 MB**, which leaves >= 2.8 GB of a 4 GB machine (plus up to 4 GB of lz4 zram swap) for the browser and apps.
The table is a sum of estimates, NOT a measurement; `tests/test-ram-budget.sh` keeps the rows, the total and the 1200 MB limit honest,
and `scripts/measure.sh` checks the real number on a running system.

| Component | MB |
|---|---|
| Kernel, slab, drivers | 80 |
| systemd, journald (32M runtime cap), udevd, logind | 40 |
| NetworkManager + wpa_supplicant | 25 |
| polkit, upower (BlueZ installed, bluetooth.service off; no power-profiles-daemon) | 17 |
| earlyoom (resident ~1 MB); ralie-ramguard is a 5 s timer, nothing resident between ticks | 3 |
| PipeWire + WirePlumber + pulse | 35 |
| greetd session (cage/greeter exit after login) | 5 |
| Hyprland 0.54 (dwindle, blur/shadows/animations off) | 110 |
| Caelestia shell: Quickshell + Qt 6 QML engine + Caelestia C++ plugin, bar, wallpaper, notifications | 420 |
| Caelestia panels after first open (launcher, dashboard, sidebar, session; cached by the QML engine) | 120 |
| hyprpolkitagent, xdg-desktop-portal(-hyprland/-gtk), cliphist watcher | 45 |
| Font caches (Material Symbols variable, Rubik, CaskaydiaCove NF, Inter) | 30 |
| zram overhead (metadata + idle compressed pages) | 20 |
| Headroom (GPU driver / Mesa variance, session page cache) | 250 |
| **Total** | **1200** |

What keeps it there (all shipped defaults, both live ISO and installed system):
- Caelestia `shell.json` (config/skel/.config/caelestia/shell.json): audio visualiser OFF (no cava/libcava capture thread), desktop
  clock OFF, transparency OFF, dashboard media/weather OFF, slower resource/media polling (3 s / 2 s), visualiser bars 24.
- Colours locked to the seeded Ralie scheme (`~/.local/state/caelestia/scheme.json`): no wallpaper colour extraction at login.
- Hyprland: blur, shadows and animations off (no extra render passes; also avoids black layers on VMs / software rendering), `vfr = true`.
- `MALLOC_ARENA_MAX=2` for the session and for systemd services (config/etc/systemd/memory.conf).
- Stripped base: no cups/cups-filters/ipp-usb/system-config-printer, avahi-daemon and ModemManager masked, bluetooth.service not enabled.
- journald `RuntimeMaxUse=32M` (volatile journal in /run is capped), `SystemMaxUse=50M` on disk.
- zram-generator `zram-size = ram`, **lz4** (faster (de)compression than zstd, less CPU stutter in games), `swap-priority = 200`, with
  `vm.swappiness = 180`, `vm.page-cluster = 0`, `vm.vfs_cache_pressure = 50`, 32 MB / 128 MB dirty limits (config/etc/sysctl-ralie.conf).
- `MESA_SHADER_CACHE_MAX_SIZE=4G` (disk cache, not RAM) next to `MALLOC_ARENA_MAX=2` for system + user managers, `environment.d` and the session.

When RAM gets tight (all under-the-hood, no UI involvement):
- `< 12 %` MemAvailable: `ralie-ramguard.timer` (every 5 s, lib/ralie-ramguard) runs `vm.compact_memory=1` and SIGSTOPs idle, non-focused browsers / Electron
  apps (brave chrome chromium firefox zen discord vesktop spotify) so their pages age into lz4 zram; SIGCONT when focus returns or MemAvailable > 20 %.
- `< 5 %` MemAvailable and zram `< 10 %` free: `earlyoom` (`-r 30 -m 5 -s 10`, config/etc/earlyoom.conf) terminates the biggest non-essential process;
  Hyprland, caelestia, quickshell, gamescope, java, pipewire and systemd are on its `--avoid` list.
- Game mode (`ralie-gamemode on`, via gamemoded or the shell) suspends the same background apps for the whole session, compacts memory, reclaims
  dentries/inodes (`drop_caches=2`, the file cache is kept), sets THP `always`, and `off` / a crash / the service stop hook resumes and restores everything.
  The list is editable in `/etc/ralie/background-apps.conf` (a paused Discord/Spotify is silent: remove them there to keep voice chat / music).

Not counted (on demand): Brave, Calamares, fprintd, fwupd, gpu-screen-recorder, Flatpak.
