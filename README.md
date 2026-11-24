<div align="center">

<img src="design/brand/ralie-lockup.png" alt="Ralie OS" width="360">

# Ralie OS
### *Light as air.*

**A flat, fast, secure-by-default Arch Linux desktop.**<br>
Hyprland · Quickshell · Calamares · Btrfs time-travel

![status](https://img.shields.io/badge/live%20session-booted%20%E2%9C%94-brightgreen)
![installer](https://img.shields.io/badge/installer-hardening%20in%20progress-orange)
![base](https://img.shields.io/badge/base-Arch%20Linux-1793D1?logo=archlinux&logoColor=white)
![compositor](https://img.shields.io/badge/compositor-Hyprland-58E1FF)
![shell](https://img.shields.io/badge/shell-Quickshell-6FBEE9)
![license](https://img.shields.io/badge/license-MIT-green)

<img src="docs/screenshots/desktop.png" alt="Ralie OS desktop" width="100%">

</div>

---

## ✅ Status

| Piece | State |
|---|---|
| 💿 **Live ISO** | **Boots and runs.** Desktop, launcher, quick settings and notifications are all working (screenshots below). |
| 🧰 **Installer (Calamares)** | Being hardened: kernel-copy, LUKS and account fixes landed, full install test pending. |
| 🖥️ **Installed system** | Not fully verified yet. Follow [`docs/BOOT-CHECKLIST.md`](docs/BOOT-CHECKLIST.md) and report what you see. |

---

## ✨ Highlights

| | |
|---|---|
| 🪶 **Light** | Quickshell QML shell, zram, `vfr` rendering, RAM-friendly live overlay ([docs/RAM.md](docs/RAM.md)) |
| 🎨 **One design system** | A single token file drives GTK, Qt, foot, Plymouth, GRUB and Calamares. 8 accents × light/dark, WCAG-checked |
| 🧭 **Snap everywhere** | Drag-to-edge snap assist, layout picker, window switcher, overview, hot corner, dock |
| 🔎 **One launcher** | Apps, windows, calculator, unit converter, clipboard and quick settings in a single palette |
| ⚡ **Instant terminal** | New terminals greet you with `ralie-fetch`: system info in ~3 ms, no extra processes |
| 🛡️ **Secure by default** | Locked root, signed `[ralie]` repo, default-drop firewall, hardened sysctl, plain-text UI, polkit-gated camera and modules |
| ⏪ **Undo anything** | snapper + snap-pac + grub-btrfs: *Restore previous state* right in the boot menu |
| 📌 **Reproducible** | The whole ISO is built from a pinned Arch Linux Archive date; `ralie-update --snapshot` moves the pin |

## 🖼️ Screenshots

<div align="center">

| Launcher | Quick settings | Notifications |
|---|---|---|
| <img src="docs/screenshots/launcher.png" alt="Launcher"> | <img src="docs/screenshots/quick-settings.png" alt="Quick settings"> | <img src="docs/screenshots/notifications.png" alt="Notifications"> |

<sub>Captured from a running Ralie live session.</sub>

</div>

## ⌨️ Keys worth knowing

`Super` is the main key.

| Keys | Action | Keys | Action |
|---|---|---|---|
| `Super` + `Space` | Launcher | `Super` + `Tab` | Overview |
| `Alt` + `Tab` | Window switcher | `Super` + `G` | Layout picker |
| `Super` + `←` `→` `↑` | Snap left, right, max | `Super` + `↓` | Restore size |
| `Super` + `M` | Minimize (`+Shift` restores) | `Super` + `Q` | Close window |
| `Super` + `L` | Lock | `Super` + `,` / `N` | Quick settings / notifications |
| `Super` + `Enter` | Terminal | `Super` + `E` | Files |
| `Super` + `Shift` + `R` | Screen record | `Print` | Screenshot to clipboard |
| `Super` + `F10` | Game mode | `Alt` + drag | Move (left) / resize (right) |

## 📦 Releases (built by GitHub Actions)

The ISO is built in CI and attached to a GitHub Release automatically:

```bash
git tag v0.1.0 && git push origin v0.1.0     # builds the ISO and publishes the release
```

Or run **Actions → build-iso → Run workflow**, tick *Publish a GitHub Release* and pick a tag. Tags with a dash (`v0.1.0-beta`) become pre-releases.
Each release has the ISO and `SHA256SUMS`. GitHub caps a file at 2 GiB, so a larger ISO is uploaded in parts (`.part00`, `.part01`, ...) and the release notes show the one-line command to join and verify them.
In a **private** repo only collaborators can download release files.

## 📤 Publish to GitHub

```bash
gh auth login                      # or: export GITHUB_TOKEN=ghp_...
scripts/publish-github.sh -n ralie-os            # tests, commit, create the repo, push
scripts/publish-github.sh -n ralie-os -t v0.1.0 --iso   # also tag a release and attach out/*.iso (needs gh; 2 GiB limit)
```

Use `--dry-run` to see every step first, `-p` for a private repo.

## 🚀 Build the ISO

archiso stays the engine. Pick your platform:

| Where | Command |
|---|---|
| **Arch** | `sudo ./scripts/build.sh` |
| **Any Linux / macOS** | `./scripts/build-container.sh` *(Docker or Podman)* |
| **Windows 10/11** | `scripts\build-windows.ps1` *(Docker Desktop + WSL2)* |
| **Termux (Android)** | `scripts/build-termux.sh ssh user@host` or `… github` *(remote/CI build)* |
| **CI** | GitHub Actions → `build-iso` |

The reviewed Calamares AUR commit is pinned in `pkg/pin.env` (survives `sudo`); `--refresh-calamares` moves it. Optional: `RALIE_URL`, `RALIE_REPO_URL`, `RALIE_SKIP_SIGN=1`.
Details: [`docs/BUILDING.md`](docs/BUILDING.md). The ISO lands in `out/`.

```bash
RALIE_URL=https://your.site ./scripts/build-container.sh
./scripts/test-qemu.sh uefi        # or: bios   |   ./scripts/test-vbox.sh
```

## 🔐 Security model

- **Root is locked.** Admin = `wheel` + sudo. Postinstall asserts that the live user, live sudoers and autologin are gone.
- **Signed packages.** `[ralie]` uses `Required DatabaseRequired`; the key ships in `ralie-keyring`.
- **Firewall.** nftables, default-drop inbound, enabled at boot (`/usr/share/ralie/nftables.conf`).
- **Lock before sleep.** `loginctl lock-session` on suspend, regardless of the auto-lock setting.
- **Untrusted text stays text.** Window titles, SSIDs and notifications render as plain text (notifications allow only `b/i/u`).
- **No secrets in argv.** Wi-Fi passwords go through stdin.

Full list and rationale: [`docs/CHANGES.md`](docs/CHANGES.md).

## 🔄 Updating

```bash
sudo ralie-update                        # snapshot, then upgrade inside the pinned archive date
sudo ralie-update --snapshot 2026/11/01  # adopt a newer tested set (YYYY/MM/DD, validated)
```

## 🧪 Tests

```bash
./tests/run-all.sh   # QML lint, contrast, assets, JS, bash syntax, power/update/policy tests, shellcheck (if installed)
```

## 🗺️ Layout

```
shell/      Quickshell QML (bar, dock, launcher, settings, lock)   greeter/   login screen
bin/ lib/   helpers and daemons (ralie-ctl, -snap, -theme, -update, -power, -postinstall…)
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
