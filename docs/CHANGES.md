# Changes in this revision (post first boot)

## What was and was NOT tested
Tested here (`tests/run-all.sh`, all passing): custom QML static lint (36 files; self-tested on a known-bad fixture), WCAG contrast for both themes x 8 accents,
asset generation (16 themes, foot.ini validity), 21 JS unit tests under node (calculator, converter, fuzzy search, palette helpers), Python/bash syntax,
Hyprland config structure, and the wallpaper fetcher's gating logic against MOCK Commons replies.
NOT tested (not possible in the authoring sandbox: no qmllint, Qt, Quickshell, sway, Hyprland, foot, network): qmllint, loading the shell under a headless
compositor / reading the Quickshell log, Hyprland loading the config, foot parsing foot.ini, real Commons downloads, any visual result, motion smoothness,
1280x800 / 1920x1080 / scale-2 layout at runtime. The "no red bar / no QML errors / no foot warnings" criteria are therefore still to be confirmed on a real boot.

## Wallpaper bug: root cause
Not a layout bug. The old `horizon` wallpaper drew a circle (0.55 x min(w,h)) cut off by a band filled with `Theme.surface` over the bottom 32% of the screen.
In the light theme `surface` is #FFFFFF, so the bottom third was white; the theme also defaulted to `auto` (light between 07:00 and 19:00), giving the light-gray background.
The wallpaper window itself did fill the output (anchored on all edges, exclusive zones ignored). The drawn wallpapers are removed; defaults are now dark theme + a photo.

## Part 1: bugs
- shell/SnapPreview.qml: rewritten; uppercase properties L R B W H Z -> insetLeft/insetRight/insetBottom/areaW/areaH/zones/zone (all usages updated).
- Semicolon-after-group-block (Overview, Lock, SettingsApp, Welcome): all those files were rewritten with multi-line group blocks; tools/qml-lint.py now fails on this pattern in any .qml (shell/ greeter/ calamares branding).
- config/hypr/hyprland.conf: removed `misc:new_window_takes_over_fullscreen` (replaced by `on_focus_under_fullscreen` in 0.53; omitted so one config loads on 0.53 and 0.54) and `misc:focus_on_activate` (moved to a window-rule effect).
- config/hypr/motion.conf: removed the optional `gestures {}` tuning block (version-fragile); `gesture =` lines kept.
- tools/build-assets.py + bin/aether-theme: foot.ini is now one plain `[main]` + `[colors]` file per theme (no `[colors-dark/light]`, no `cursor.color`), installed to ~/.config/foot/foot.ini by aether-theme. Also: palette.js now exports the `type` tokens (Theme.qml needed them) and `accentText`.
- shell/Sys.qml: PwObjectTracker now gets a flat JS array (concat of a QML list did not flatten).

## Part 2: redesign (files)
Tokens/theme: design/tokens.json (new palettes, 4-8-12-16-24-32-48 spacing, type scale, radii xs..xl), shell/Theme.qml, shell/Txt.qml (type variants), shell/Icon.qml (18px default), tools/check-contrast.py (new).
New components: Elev.qml (cheap soft shadow), Toggle.qml, Card.qml, SetRow.qml, BarBtn.qml, QsTile.qml. Rewritten: Btn.qml (hover/press/focus ring), Seg.qml (sliding thumb), Slide.qml.
Surfaces: Bar.qml (3 floating islands), Dock.qml, Launcher.qml, Panel.qml, NotifCard.qml, Toasts.qml, Lock.qml, Overview.qml, Layouts.qml, Switcher.qml, Widgets.qml, SettingsApp.qml, Welcome.qml, greeter/shell.qml, greeter/Settings.qml.
shell/Settings.qml: dark default, `wallpaperDim`, `photo`. SettingsApp/Welcome size themselves to the logical screen (never larger than the free area).
pkg/aether-desktop/PKGBUILD: greeter now also gets Elev.qml, Icon.qml, icons.js.

## Part 3: wallpapers
shell/Wallpaper.qml (photo, decoded at output pixel size, dark-mode auto-dim, solid fallback; drawn shapes removed), SettingsApp wallpaper picker (real thumbnails via FolderListModel),
wallpapers/{list.tsv,README.md,CREDITS.md}, tools/fetch-wallpapers.sh + tools/fetch_wallpapers.py, scripts/build.sh (runs the fetcher, stops if < 8 photos), pkg/aether-desktop/PKGBUILD (installs photos, default.jpg, credits), LICENSE + docs/LICENSES.md, README.md.
No photo is bundled and CREDITS.md is a candidate list until the fetcher has run; checksums are pinned on first successful fetch (SHA-1 from Commons is verified on every download).

## Removed
docs/previews/*.png and tools/render-previews.py (mockups of the old design).

## Unchanged by design
Architecture (Arch + archiso, Hyprland, Quickshell, Calamares) and every keybind in config/hypr/binds.conf.
