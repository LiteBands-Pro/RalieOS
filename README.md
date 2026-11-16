<div align="center">

<img src="design/brand/aether-lockup.png" alt="Aether OS" width="360">

# Aether OS
### *Light as air.*

A flat, fast, secure-by-default Arch Linux desktop.<br>
**archiso** · **Hyprland** · **Quickshell** · **Calamares** · **Btrfs snapshots**

![status](https://img.shields.io/badge/status-pre--boot%20(unbooted)-orange)
![base](https://img.shields.io/badge/base-Arch%20Linux-1793D1?logo=archlinux&logoColor=white)
![compositor](https://img.shields.io/badge/compositor-Hyprland-58E1FF)
![license](https://img.shields.io/badge/license-MIT-green)

</div>

> **Heads-up:** this tree has been syntax-checked and unit-tested offline but **never booted**.
> Expect first-boot fixes. See [`docs/BOOT-CHECKLIST.md`](docs/BOOT-CHECKLIST.md).

---

## ✨ Highlights

| | |
|---|---|
| 🪶 **Light** | Quickshell QML shell, zram, `vfr` rendering, RAM-friendly live overlay ([docs/RAM.md](docs/RAM.md)) |
| 🎨 **Flat design system** | One token file → GTK, Qt, foot, Plymouth, GRUB, Calamares. 8 accents × light/dark, WCAG-checked |
| 🧭 **Snap everywhere** | Drag-to-edge snap assist, layout picker, window switcher, overview, hot corner, dock |
| 🔎 **Launcher** | Apps, windows, calculator, unit converter, clipboard, quick settings, all in one palette |
| 🛡️ **Secure by default** | Locked root, signed `[aether]` repo, default-drop firewall, hardened sysctl, plain-text UI, polkit-gated camera/modules |
| ⏪ **Undo anything** | snapper + snap-pac + grub-btrfs: *Restore previous state* in the boot menu |
| 📌 **Reproducible** | Whole ISO built from a pinned Arch Linux Archive date; `aether-update --snapshot` moves the pin |

## 🖼️ Screenshots

<div align="center">

<img src="docs/screenshots/desktop.png" alt="Desktop" width="100%">

| Launcher | Quick settings | Notifications |
|---|---|---|
| <img src="docs/screenshots/launcher.png" alt="Launcher"> | <img src="docs/screenshots/quick-settings.png" alt="Quick settings"> | <img src="docs/screenshots/notifications.png" alt="Notifications"> |

<sub>Captured from a running Aether session.</sub>

</div>

## 🚀 Build the ISO

archiso stays the engine. Pick your platform:

| Where | Command |
|---|---|
| **Arch** | `sudo ./scripts/build.sh` |
| **Any Linux / macOS** | `./scripts/build-container.sh` *(Docker or Podman)* |
| **Windows 10/11** | `scripts\build-windows.ps1` *(Docker Desktop + WSL2)* |
| **Termux (Android)** | `scripts/build-termux.sh ssh user@host` or `… github` *(remote/CI build)* |
| **CI** | GitHub Actions → `build-iso` |

The reviewed Calamares AUR commit is pinned in `pkg/pin.env` (survives `sudo`); `--refresh-calamares` moves it. Optional: `AETHER_URL`, `AETHER_REPO_URL`, `AETHER_SKIP_SIGN=1`.
Details: [`docs/BUILDING.md`](docs/BUILDING.md). The ISO lands in `out/`.

```bash
AETHER_URL=https://your.site ./scripts/build-container.sh
./scripts/test-qemu.sh uefi        # or: bios   |   ./scripts/test-vbox.sh
```

## 🔐 Security model

- **Root is locked.** Admin = `wheel` + sudo. Postinstall asserts that the live user, live sudoers and autologin are gone.
- **Signed packages.** `[aether]` uses `Required DatabaseRequired`; the key ships in `aether-keyring`.
- **Firewall.** nftables, default-drop inbound, enabled at boot (`/usr/share/aether/nftables.conf`).
- **Lock before sleep.** `loginctl lock-session` on suspend, regardless of the auto-lock setting.
- **Untrusted text stays text.** Window titles, SSIDs and notifications render as plain text (notifications allow only `b/i/u`).
- **No secrets in argv.** Wi-Fi passwords go through stdin.

Full list and rationale: [`docs/CHANGES.md`](docs/CHANGES.md).

## 🔄 Updating

```bash
sudo aether-update                        # snapshot, then upgrade inside the pinned archive date
sudo aether-update --snapshot 2026/11/01  # adopt a newer tested set (YYYY/MM/DD, validated)
```

## 🧪 Tests

```bash
./tests/run-all.sh   # QML lint, contrast, assets, JS, bash syntax, power/update/policy tests, shellcheck (if installed)
```

## 🗺️ Layout

```
shell/      Quickshell QML (bar, dock, launcher, settings, lock)   greeter/   login screen
bin/ lib/   helpers and daemons (aether-ctl, -snap, -theme, -update, -power, -postinstall…)
config/     Hyprland, system, polkit, firewall, skel               design/    tokens + brand
iso/        archiso profile                                        calamares/ installer config + branding
pkg/        PKGBUILDs + pin.env                                    docker/    build container
plymouth/ grub/ wallpapers/ tools/ tests/ scripts/ docs/
```

## 🖼️ Wallpapers

Public-domain / CC0 photographs fetched at build time (none committed): [`wallpapers/README.md`](wallpapers/README.md), [`wallpapers/CREDITS.md`](wallpapers/CREDITS.md).

## 📚 Docs

[BUILDING](docs/BUILDING.md) · [CHANGES](docs/CHANGES.md) · [BOOT-CHECKLIST](docs/BOOT-CHECKLIST.md) · [VERIFY](docs/VERIFY.md) · [HARDWARE](docs/HARDWARE.md) · [RAM](docs/RAM.md) · [LICENSES](docs/LICENSES.md)

<div align="center"><sub>MIT licensed</sub></div>
