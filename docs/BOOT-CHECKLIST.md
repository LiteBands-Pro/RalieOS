# Needs a real boot / real build (none of this was run)

Build host (Arch, root)
- [ ] `sudo ./scripts/build.sh` completes (Calamares commit comes from `pkg/pin.env`); archive date `2026/05/01` exists and its `hyprland` starts with `HYPRLAND_VER`.
- [ ] `build/repo/x86_64/` holds `*.pkg.tar.zst.sig` and `ralie.db.tar.zst.sig`; `pacman -Sy` against it works with `Required DatabaseRequired`; mkarchiso accepts the key from the host keyring (if pacstrap ignores it, point mkarchiso at a keyring containing `build/ralie.gpg`).
- [ ] Step 4b builds the Caelestia chain from `CAELESTIA_AUR` in order (cpptrace* -> quickshell-git @ `QUICKSHELL_COMMIT` -> qt6-m3shapes-git @ `M3SHAPES_COMMIT` -> libcava -> ttf-rubik-vf -> python-materialyoucolor -> caelestia-cli -> caelestia-shell); `*` = skipped if [extra] at `ARCHIVE_DATE` already has it. The dependency preflight lists nothing missing (in particular `ttf-material-symbols-variable`, `ttf-cascadia-code-nerd`, `dart-sass`, `gpu-screen-recorder`, `cliphist`, `fuzzel`, `python-pillow`, `cpptrace`); if it does, add the AUR package to `CAELESTIA_AUR` or move `ARCHIVE_DATE`.
- [ ] quickshell-git built against the snapshot Qt: `pacman -Qi quickshell-git` in the ISO shows the pinned commit in its version; its `quickshell-check.hook` prints no Qt-mismatch warning during mkarchiso.
- [ ] `makechrootpkg` resolves `ralie-desktop` deps (`caelestia-shell`, `caelestia-cli`, `quickshell-git`, `ralie-keyring`) via `-I`; pacstrap does NOT pull `[extra]/quickshell` (conflicts with quickshell-git).
- [ ] `os-release` / Calamares branding show `RALIE_URL`, no `@RALIE_URL@` left.

Live ISO (QEMU/VirtualBox/real HW)
- [ ] `pacman-init.service` runs; `pacman-key --list-keys` shows Arch + Ralie; `pacman -Sy` works.
- [ ] `nft list ruleset` = default-drop; DHCP (v4/v6) still works; Wi-Fi/Ethernet up; printing/mDNS discovery impact understood.
- [ ] Live user can write `~/.config`; greetd autologin starts Hyprland via `start-hyprland`; `/var/cache/ralie-greeter` exists (greeter user).
- [ ] Guest tools (spice-vdagent, qemu-guest-agent, vbox) behave; vulkan-virtio ok. Guest services may need enabling.
- [ ] Caelestia starts on its own (`exec-once = ralie-shell-guard`, which runs `caelestia shell -d`): bar, wallpaper (`/usr/share/backgrounds/ralie/default.jpg`), no "no wallpaper"/scheme prompt; colours are slate/cyan (`caelestia scheme get` -> ralie default dark); `caelestia shell -s`/`qs log -c caelestia` show no ERROR.
- [ ] QEMU (virtio-gpu, no 3D) and a 4 GB laptop: no black layers, no blur, bar/launcher/dashboard responsive; `scripts/measure.sh` <= 1200 MB after opening launcher, dashboard and sidebar once.
- [ ] Live favourites start with "Install Ralie OS"; no idle lock on the live user; Super+L lock unlocks with an empty password (Caelestia PAM `nullok`).
- [ ] `swapon` shows zram0 = RAM/2 (zstd, prio 100); `systemctl is-enabled bluetooth cups.socket` = disabled/not-found; `avahi-daemon`, `ModemManager` masked.

Installed system
- [ ] After install: `passwd -S root` = L; `id ralie` fails; no `/etc/sudoers.d/ralie-live`; greetd has no `initial_session`; postinstall exit 0.
- [ ] `/etc/pacman.conf` [ralie] is `Required DatabaseRequired`; `ralie-keyring` populated; `ralie-update` (incl. `--snapshot 2026/11/01`, bad dates rejected) works.
- [ ] LUKS install: passphrase prompt under Plymouth, no second prompt (keyfile in initramfs), `lsinitcpio` shows `/crypto_keyfile.bin`, initramfs mode 600; Btrfs snapshots + `snapper --no-dbus` in chroot.
- [ ] Lock screen (Caelestia): Super+L, idle lock after 5 min, `systemctl suspend` locks first (`lockBeforeSleep`), unlock needs the user's password.
- [ ] `caelestia scheme set -n ralie -m light` and back to dark work (the `ralie` scheme is installed into caelestia-cli's scheme dir); rebuild ralie-desktop after an Arch Python minor bump.
- [ ] New user created by Calamares gets `/etc/skel`: `~/.config/caelestia/shell.json`, `~/.local/state/caelestia/scheme.json`, GTK/Qt slate theme.
- [ ] Notifications: `notify-send '<img src="file:///etc/hostname"> <a href="x">l</a> <b>ok</b>'` shows text, bold only.
- [ ] Wi-Fi join with password works via `nmcli --ask` stdin; password not in `ps`/`/proc/*/cmdline`.
- [ ] Camera toggle prompts for the user's password; works; refuses (no kill) when in use; WirePlumber untouched.
- [ ] Module install prompts admin auth each time; failure keeps terminal open; Settings foot commands.
- [ ] Battery/AC switching on a laptop (incl. USB-C PD), udev trigger.
- [ ] Dwindle: new windows tile (split the focused one), Super+J flips the split, Super+V floats one window; `hyprctl configerrors` empty; 1 px cyan active / slate inactive border; no plugin loaded.
- [ ] sysctl hardening: Steam/Flatpak/browsers/debuggers (ptrace_scope=1) unaffected as expected.
