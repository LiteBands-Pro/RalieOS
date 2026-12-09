# Verification
Run first (no Arch needed): `tests/run-all.sh`. Then on a real boot:
- Caelestia log (`qs log -c caelestia`) has no ERROR lines; no red bar in Hyprland (`hyprctl configerrors` empty); `foot` starts with no warnings
- layouts at 1280x800, 1920x1080 and a scale-2 monitor: bar islands, dock, launcher, panel, Settings and Welcome all fit; light AND dark; no unstyled strips
- wallpaper picker shows thumbnails; lock screen and greeter show the default photo

P1/P10  `sudo ./scripts/build.sh` finishes; `ls -lh out/*.iso` < ~2 GB; build log shows `hyprland 0.54.3 OK`
P2      in session: `./scripts/measure.sh` -> RAM <= 1200 MB, boot < 15 s, idle CPU < 1%  (`free -m`, `smem -rtk`, `btop`, `perf stat`)
P3      `python3 tools/build-assets.py /tmp/g` -> 16 themes; open a GTK and a Qt app in dark+light, all 8 accents
P4      Caelestia starts (`exec-once = ralie-shell-guard`, which runs `caelestia shell -d`); Super+Space launcher; calculator (`=2*(3+4)`), Super+D dashboard, Super+N sidebar
P5      Reduce motion off/on (Settings): animations stop completely; 3-finger swipe = workspaces, 4-finger up = task view
P6      boot shows navy splash + logo, LUKS prompt, greetd login with same look
P7      Calamares: UEFI+BIOS, LUKS, Btrfs subvolumes (@ @home @snapshots @log @cache), dual-boot entry appears in GRUB
P8      first login shows 5-screen Welcome once; Settings > Modules installs clipboard/recorder/store
P9      `sudo pacman -S <pkg>` creates snap-pac pre/post snapshots; GRUB > "Restore previous state"; bar shows Restore; `ralie-restore`
P11     `./scripts/hwcheck.sh` + docs/HARDWARE.md

## Window management test (spec item 13)
1. Open 5 apps in a row (foot x5, brave, thunar): none resize or move each other; each cascades 32px, none under bar/dock
2. Drag by title bar; drag every edge and corner; Alt+left-drag moves; Alt+right-drag resizes; double-click title maximizes/restores
3. Minimize with title button, Super+M, dock click; restore from dock click, Super+Shift+M, Alt+Tab, Task view "Minimized"
4. Snap preview: drag title to left/right edge (halves), corners (quarters), top edge (maximize); release snaps; Reduce motion = instant
5. Close an app at a custom size/position, reopen: same geometry (also after logout/login)
6. Dialogs/file pickers: float centered over their parent window
7. Multi-monitor: unplug one monitor with windows on it -> all windows land fully visible on the remaining monitor
8. Fractional scaling 125% and 150% (`hyprctl monitors` shows scale): title bar, snap zones, dock, cascade offsets all line up
9. Settings > Windows: Tiling on -> windows tile; off -> float; snap assist toggle; button side right/left; click vs follow focus
10. F11 = fullscreen on video/game; maximize button keeps bar+dock visible
Known limits: snap preview starts from title-bar drags only (not Alt-drag); geometry is saved on focus change / close via Ralie (an app quitting itself right after a resize may reopen at the previous saved size); dialog detection is a heuristic.
