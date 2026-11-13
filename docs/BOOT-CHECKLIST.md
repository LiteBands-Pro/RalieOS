# Needs a real boot / real build (none of this was run)

Build host (Arch, root)
- [ ] `sudo ./scripts/build.sh` completes (Calamares commit comes from `pkg/pin.env`); archive date `2026/05/01` exists and its `hyprland` starts with `HYPRLAND_VER`.
- [ ] `build/repo/x86_64/` holds `*.pkg.tar.zst.sig` and `aether.db.tar.zst.sig`; `pacman -Sy` against it works with `Required DatabaseRequired`; mkarchiso accepts the key from the host keyring (if pacstrap ignores it, point mkarchiso at a keyring containing `build/aether.gpg`).
- [ ] `makechrootpkg` can resolve `aether-hyprbars`/`aether-keyring` for `aether-desktop` deps (may need `-I`/`-D`).
- [ ] hyprbars `prepare()` tree-hash check passes; plugin loads (ABI) on the archive's Hyprland.
- [ ] `os-release` / Calamares branding show `AETHER_URL`, no `@AETHER_URL@` left.

Live ISO (QEMU/VirtualBox/real HW)
- [ ] `pacman-init.service` runs; `pacman-key --list-keys` shows Arch + Aether; `pacman -Sy` works.
- [ ] `nft list ruleset` = default-drop; DHCP (v4/v6) still works; Wi-Fi/Ethernet up; printing/mDNS discovery impact understood.
- [ ] Live user can write `~/.config`; greetd autologin starts Hyprland via `start-hyprland`; `/var/cache/aether-greeter` exists (greeter user).
- [ ] Guest tools (spice-vdagent, qemu-guest-agent, vbox) behave; vulkan-virtio ok. Guest services may need enabling.
- [ ] Theme applied once at login (single `aether-theme` run; no config reload flicker).

Installed system
- [ ] After install: `passwd -S root` = L; `id aether` fails; no `/etc/sudoers.d/aether-live`; greetd has no `initial_session`; postinstall exit 0.
- [ ] `/etc/pacman.conf` [aether] is `Required DatabaseRequired`; `aether-keyring` populated; `aether-update` (incl. `--snapshot 2026/11/01`, bad dates rejected) works.
- [ ] LUKS install: passphrase prompt under Plymouth, no second prompt (keyfile in initramfs), `lsinitcpio` shows `/crypto_keyfile.bin`, initramfs mode 600; Btrfs snapshots + `snapper --no-dbus` in chroot.
- [ ] Lock screen: Super+L, idle (with autoLock on AND off), `systemctl suspend` locks before screen blanks, hypridle `inhibit_sleep` honoured.
- [ ] Notifications: `notify-send '<img src="file:///etc/hostname"> <a href="x">l</a> <b>ok</b>'` shows text, bold only.
- [ ] Wi-Fi join with password works via `nmcli --ask` stdin; password not in `ps`/`/proc/*/cmdline`.
- [ ] Camera toggle prompts for the user's password; works; refuses (no kill) when in use; WirePlumber untouched.
- [ ] Module install prompts admin auth each time; failure keeps terminal open; Settings foot commands.
- [ ] Battery/AC switching on a laptop (incl. USB-C PD), udev trigger.
- [ ] Snap drag: zones, preview, release kills loop, no stray processes after 60 s; `aether-snap restore` un-fullscreens the right window.
- [ ] Hyprland 0.54 config: binds, windowrules, plugin options, hyprbars all load without errors.
- [ ] sysctl hardening: Steam/Flatpak/browsers/debuggers (ptrace_scope=1) unaffected as expected.
