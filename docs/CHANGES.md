# Security & bug-fix pass (unbooted)

**Nothing here was booted, built on Arch, or runtime-tested.** Verified only by `tests/run-all.sh` (QML lint, JS tests, bash syntax, new static/unit tests below). `shellcheck` is not installed in the authoring sandbox: `tests/test-shellcheck.sh` skips (loudly) until it is. See `docs/BOOT-CHECKLIST.md` for everything that needs a real boot/build.

## P0 security
| # | Change | Why |
|---|---|---|
| 1 | `aether-postinstall`: `passwd -l root`; final assertions (no `aether` user, no `/etc/sudoers.d/aether-live`, no greetd `initial_session`, root locked). Failures are logged to stderr/journal as `SECURITY/INSTALL ERROR` and the script **exits 1** after finishing | live-session NOPASSWD sudo + autologin must never ship |
| 2 | `[aether]` repo is `Required DatabaseRequired` everywhere. `build.sh` generates an ed25519 key in `build/gnupg`, signs every package and the db, adds the key to the **builder host's** keyring (lsign) for mkarchiso, and builds a new `aether-keyring` package (installed by default, populated in postinstall and by `pacman-init`) | `Optional TrustAll` let any repo mirror/MITM push root-run code |
| 3 | `hypridle.conf`: `lock_cmd = aether-ctl ui lock`, `before_sleep_cmd = loginctl lock-session`, `inhibit_sleep = 3`. `ui lock` is unconditional; `autoLock` only gates the idle listener | suspend with autoLock off used to leave the session unlocked |
| 4 | `Txt` defaults to `Text.PlainText` (covers every window title, SSID, app name: no raw `Text` items exist). `NotifCard` escapes everything then re-allows only `<b> <i> <u>` | notification/`<img src=file://>` & `<a>` injection |
| 5 | Camera polkit: `auth_self` (was `yes`); `fuser -k` removed (it killed WirePlumber). `off` now fails with a list of holders if the module is busy | |
| 6 | Wi-Fi password sent via stdin to `nmcli --ask`, never argv | visible in `/proc/*/cmdline` |
| 7 | `aether-update --snapshot` validated (`^[0-9]{4}/[0-9]{2}/[0-9]{2}$` + real calendar date); `pacman -Sy --needed archlinux-keyring` before `-Su` | mirrorlist injection via argument; stale-keyring upgrade failures |
| 8 | hyprbars pinned to commit `6acc0738…` (upstream's hyprpm pin for Hyprland 0.54.x) + tree-hash check in `prepare()`; AUR calamares must be pinned via `CALAMARES_AUR_COMMIT` (build refuses otherwise) | see deviations |
| 9 | `org.aether.module` -> `auth_admin`; `nftables` default-drop inbound (rules in `/usr/share/aether/nftables.conf`, loaded via a drop-in so we don't conflict with the package's `/etc/nftables.conf`), enabled on live + installed; `nullok` removed from `pam.d/aether-lock`; sysctl hardening (kptr_restrict, dmesg_restrict, unprivileged_bpf_disabled, bpf_jit_harden, ptrace_scope=1, protected_*, rp_filter, no redirects/source-route) | |

## P1 bugs
10 `chown -R 1000:1000` live home (after the last file is written). 11 `aether-module` uses `pacman -Sy --needed --noconfirm`; Settings terminal commands go through `SettingsApp.term()` which keeps the window open on failure. 12 `aether-power`: only `Mains` supplies count; battery only if a Mains exists and none is online; udev rule triggers `auto` on Mains change only. 13 theme applied once at startup (single debounced trigger); `aether-theme` reloads Hyprland only if `hypr-theme.conf` changed. 14 `aether-snapd`: 60 s iteration cap, loop killed + state cleaned on release, monitors queried lazily once per drag (plain clicks fork only `activewindow`+`cursorpos`), tick 60 ms, runtime dir `mktemp -d` 0700 fallback. 15 `start-hyprland` used when present. 16 packages added. 17 initramfs hook order checked (plymouth < encrypt, keymap < encrypt), `FILES=(/crypto_keyfile.bin)`, initramfs chmod 600, `snapper --no-dbus`. 18 tmpfiles entry for `/var/cache/aether-greeter`. 19 `aether-snap` focuses the explicit target before `fullscreenstate` (the dispatcher has no window argument). 20 URLs -> `@AETHER_URL@` substituted at build time from `AETHER_URL`; `pin.env` updated. 21 `pacman-init.service` restored (live). 22 `Sys.run(argv)` replaces string-built `sh -c` (also fixed a shell-injection in the launcher calculator "copy" action: `printf '%s'` built from user input).

## Deviations from the request (please read)
- **hyprbars checksum:** makepkg cannot checksum git sources, so `sha256sums=(SKIP)` remains for that one source; integrity comes from `#commit=` plus a git **tree-hash** check in `prepare()`. (GitHub's archive tarballs were unreachable from the sandbox, so no tarball sha256 could be computed.)
- **Upstream has no `hyprland-plugins` tag `v0.54.0`** (tags go 0.53.0 -> 0.55.0), so the old `#tag=v0.54.0` could never have built.
- **Archive date / Hyprland:** the project targets Hyprland **0.54.x** (the version the config was verified on): `HYPRLAND_VER=0.54` (prefix match, Hyprland 0.54.3 was tagged 2026-03-27, 0.55.0 on 2026-05-09), `ARCHIVE_DATE=2026/05/01` and the hyprbars commit upstream pins for 0.54.0-0.54.3. The Arch archive was unreachable when this was set, so the date is **unverified**; `build.sh` aborts if the snapshot's `hyprland` does not start with `0.54`.
- **AUR calamares commit** could not be looked up (AUR unreachable): `CALAMARES_AUR_COMMIT` must be provided and reviewed by you.
- `aether-postinstall` exits non-zero when an assertion fails (stricter than "log loudly"): Calamares will show the failure.
- Host keyring: `build.sh` locally signs the repo key into the build host's pacman keyring. Remove with `pacman-key --delete <fpr>` when done.

## New tests (all in `tests/run-all.sh`)
`test-power.sh` (fake sysfs, 8 topologies), `test-update-regex.sh` (accept/reject incl. injection and impossible dates), `test-policy.sh` (grep guards: no TrustAll/nullok/fuser -k/example.org, plain-text default, argv-only calls, pin consistency, packages, NotifCard sanitizer under node), `test-shellcheck.sh` (skips without shellcheck).

---
# Previous revision (post first boot)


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

## Wallpaper fallback + default wallpapers
wallpapers/bundled/{aether-brand,aether-waves}.jpg (+ bundled.tsv) are committed and always installed; aether-brand is `default.jpg` (greeter, lock, desktop, live session).
tools/fetch_wallpapers.py copies them first, counts them as available (no generated gradients when both exist), lists them first in CREDITS.md and DEFAULT.
shell/Wallpaper.qml: chosen photo -> default.jpg -> solid color if loading fails. pkg/aether-desktop/PKGBUILD installs bundled/ even if the fetch step was skipped.

## Game mode (maximum performance)
Panel > Focus > Game, or Super+F10. lib/aether-gamemode (via pkexec, polkit `org.aether.gamemode`, auth_self_keep so on/off within ~5 min asks once): CPU governor+EPP performance, turbo on,
AMD GPU DPM high, PCIe/SATA/audio/Wi-Fi power saving off, swappiness 10; every old value is saved in /run/aether/gamemode.state and restored by `off`. Shell side: PPD performance,
no animations/blur/gaps/rounding/shadows, VFR off, VRR fullscreen, idle/sleep inhibited while on. "Game" is reset to Off at login (the tuning is gone after reboot). tests/test-gamemode.sh.
Not verified on hardware: the Hyprland keywords (misc:vfr, misc:vrr) on 0.54 and the polkit prompt flow.

## RAM diet (goal 350 MB projected, < 500 MB real)
MALLOC_ARENA_MAX=2 for the session and all systemd units, wallpaper decoded at <= 2560 px, docs/RAM.md re-summed (334 MB projected), tests/test-ram-budget.sh, measure.sh reports both limits. Projection only: nothing measured.

## Border fixes (shell QML, tokens only)
- `SettingsApp.qml`: added a 1px `Theme.border` outline around the Settings window (it had none, so the light-theme edge vanished); Solid color tile selected border 3px -> 2px (`Theme.accent` selected, 1px `Theme.border` otherwise).
- `Layouts.qml`: layout tiles were 2px at rest; now 1px `Theme.border`.
- `Overview.qml` (~66, ~106): already 1px card / 2px `Theme.accent` selected; no change needed.
- Not changed: `Lock.qml`, greeter, tokens. Note: light `border` on `surface` is 1.31:1 and on `bg` 1.16:1 (dark 1.29 / 1.43); borders are not covered by `tools/check-contrast.py`. Darkening them means editing `design/tokens.json`.

## CI: nspawn scope failure
- `scripts/container-entrypoint.sh`: wrap `systemd-nspawn` (replace the binary, keep the original as `.real`) with `--register=no --keep-unit` inside the build container. Without systemd/dbus there, mkarchroot/arch-nspawn failed with "Failed to allocate scope ... Parent died too early" (exit 1) at the build-chroot step.

## CI: engine detection
- `scripts/build-container.sh`: `ENGINE=` detection used `a && echo docker || b && echo podman`, which prints both names when Docker exists (`'docker\npodman': command not found`, exit 127). Replaced with if/elif.
- `scripts/container-entrypoint.sh`: create `/etc/machine-id` and mount a tmpfs on `/run/systemd/nspawn` in the build container (nspawn: "Failed to retrieve machine ID" and "Attempted to remove disk file system under /run/systemd/nspawn/propagate/...").
- `scripts/build.sh`: `pacman-chroot.conf` now has the archive `Server` line inlined instead of `Include = <host>/build/mirrorlist`; arch-nspawn copies the config into the chroot, where that host path does not exist ("config file .../build/mirrorlist could not be read").
- `scripts/build.sh`: run `makechrootpkg` with `SUDO_USER` set to an unprivileged user (`builder`, created if missing) and chown the package dir to it; as plain root `SUDO_USER` was empty ("id: '': no such user", sudo usage, "Could not download sources").
- `pkg/aether-hyprbars/PKGBUILD`: `package()` looked only for `hyprbars.so`; the meson build produces `libhyprbars.so` ("hyprbars.so not built"). It now accepts either name.
- `scripts/build.sh`: `repo-add --sign --verify` failed on the second package ("gpg: no signed data / Database signature was NOT valid!"). The repo db is now updated unsigned, then signed and verified explicitly (db + files, with `.sig` symlinks) using the same gpg call that signs packages.
- `iso/packages.x86_64`: removed `smem` (not in the official repos; mkarchiso: "error: target not found: smem"). `scripts/measure.sh` falls back to `ps` RSS when smem is absent.
- `pkg/aether-desktop/PKGBUILD`: file conflicts at ISO install ("exists in both 'hyprland'/'foot' and 'aether-desktop'"). Portal config now ships as `/etc/xdg-desktop-portal/hyprland-portals.conf` (overrides the hyprland package's copy); foot config ships as `/etc/skel/.config/foot/foot.ini` instead of `/etc/xdg/foot/foot.ini`.
- `.github/workflows/build-iso.yml`: free ~25 GB of runner disk (dotnet/android/ghc/CodeQL) before the build so chroots + airootfs + squashfs + ISO do not run out of space late in a 30-minute run.
