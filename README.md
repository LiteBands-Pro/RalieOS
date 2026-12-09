<div align="center">

<img src="design/brand/ralie-lockup.png" alt="Ralie OS" width="360">

# Ralie OS
### *Light as air.*

**A flat, fast, secure-by-default Arch Linux desktop.**<br>
Hyprland · Caelestia shell · Calamares · Btrfs time-travel

![status](https://img.shields.io/badge/Caelestia%20build-awaiting%20first%20boot-orange)
![installer](https://img.shields.io/badge/installer-hardening%20in%20progress-orange)
![base](https://img.shields.io/badge/base-Arch%20Linux-1793D1?logo=archlinux&logoColor=white)
![compositor](https://img.shields.io/badge/compositor-Hyprland-58E1FF)
![shell](https://img.shields.io/badge/shell-Caelestia%20(upstream)-38BDF8)
![license](https://img.shields.io/badge/license-MIT-green)

<img src="docs/screenshots/desktop.png" alt="Ralie OS desktop" width="100%">

</div>

---

## ✅ Status

| Piece | State |
|---|---|
| 💿 **Live ISO** | Previous custom-shell ISO booted and ran. The **Caelestia** rebuild (upstream shell + cli, pre-built into the signed `[ralie]` repo) is code-complete and passes the test suite, but has **not been built or booted yet**; run [`docs/BOOT-CHECKLIST.md`](docs/BOOT-CHECKLIST.md) on the first ISO. |
| 🧰 **Installer (Calamares)** | Being hardened: kernel-copy, LUKS and account fixes landed, full install test pending. |
| 🖥️ **Installed system** | Not fully verified yet. Follow [`docs/BOOT-CHECKLIST.md`](docs/BOOT-CHECKLIST.md) and report what you see. |

---

## ✨ Highlights

| | |
|---|---|
| 🪶 **Light** | Built for 4–6 GB PCs: idle budget ≤ 1.2 GB with the full shell, zram (½ RAM, zstd), no blur/shadows, stripped services ([docs/RAM.md](docs/RAM.md)) |
| 🐚 **Caelestia shell** | The real upstream [caelestia-dots/shell](https://github.com/caelestia-dots/shell) + [cli](https://github.com/caelestia-dots/cli), unmodified, locked to the Ralie slate/cyan scheme, working out of the box on the live ISO |
| 🖼️ **Wallpapers** | Ouranos (dithered Uranus) is the default on the greeter, lock screen and desktop, set before first login; foggy pines, Ralie brand and waves are in the Caelestia picker |
| 🎨 **One look** | Slate `#0f172a` / cards `#1e293b` / cyan `#38bdf8` across Caelestia, Hyprland borders, GTK, Qt and foot; tokens drive Plymouth, GRUB and Calamares |
| 🧭 **Auto-tiling** | Native Hyprland `dwindle`: every window tiles, no global float rules, 1 px cyan focus border |
| 🔎 **Launcher, dashboard, sidebar** | Caelestia launcher (apps, calculator via libqalculate, wallpapers, schemes), dashboard, notifications, OSD, lock screen |
| ⚡ **Instant terminal** | New terminals greet you with `ralie-fetch`: system info in ~3 ms, no extra processes |
| 🛡️ **Secure by default** | Locked root, signed `[ralie]` repo, default-drop firewall, hardened sysctl, plain-text UI, polkit-gated camera and modules |
| ⏪ **Undo anything** | snapper + snap-pac + grub-btrfs: *Restore previous state* right in the boot menu |
| 📌 **Reproducible** | The whole ISO is built from a pinned Arch Linux Archive date; `ralie-update --snapshot` moves the pin |

## 🖼️ Screenshots

<div align="center">

| Launcher | Quick settings | Notifications |
|---|---|---|
| <img src="docs/screenshots/launcher.png" alt="Launcher"> | <img src="docs/screenshots/quick-settings.png" alt="Quick settings"> | <img src="docs/screenshots/notifications.png" alt="Notifications"> |

<sub>Captured from the previous custom-shell live session. New screenshots with Caelestia and the Ouranos wallpaper are pending the first boot.</sub>

</div>

## ⌨️ Keys worth knowing

`Super` is the main key.

| Keys | Action | Keys | Action |
|---|---|---|---|
| `Super` + `Space` | Launcher | `Super` + `A` | All panels |
| `Super` + `D` | Dashboard | `Super` + `N` | Sidebar / notifications |
| `Super` + arrows | Move focus (`+Shift` moves window) | `Super` + `J` | Flip tile split |
| `Super` + `F` | Maximize (`F11` fullscreen) | `Super` + `Q` | Close window |
| `Super` + `L` | Lock | `Super` + `Esc` | Session / power menu |
| `Super` + `Enter` | Terminal | `Super` + `E` | Files |
| `Super` + `Shift` + `S` / `Print` | Screenshot | `Super` + `Shift` + `R` | Screen record |
| `Super` + `Shift` + `V` | Clipboard history | `Super` + `F10` | Game mode |
| `Super` + `,` | Caelestia settings | `Alt` + drag | Move (left) / resize (right) |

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
./tests/run-all.sh   # QML lint, contrast, assets, JS, bash syntax, Caelestia integration, power/update/policy/RAM-budget tests, shellcheck (if installed)
```

## 🗺️ Layout

```
greeter/    login screen (Quickshell QML)                        design/    tokens + brand
bin/ lib/   helpers and daemons (ralie-session, -update, -power, -gamemode, -postinstall…)
config/     Hyprland, system, polkit, firewall, skel (Caelestia shell.json + seeded scheme/wallpaper)
iso/        archiso profile                                        calamares/ installer config + branding
pkg/        PKGBUILDs + pin.env                                    docker/    build container
plymouth/ grub/ wallpapers/ tools/ tests/ scripts/ docs/
```

## 🖼️ Wallpapers

Four wallpapers are committed in `wallpapers/bundled/` and always installed to `/usr/share/backgrounds/ralie/`:

| File | Role |
|---|---|
| `uranus-dither.jpg` | **Default** (first in `bundled.tsv`; `default.jpg` and Caelestia's seeded `wallpaper/path.txt` point at it) |
| `foggy-pines.jpg` | Alternate |
| `ralie-brand.jpg`, `ralie-waves.jpg` | Project artwork (MIT) |

Public-domain / CC0 photographs from Wikimedia Commons are added at build time when online. To change the default, reorder `wallpapers/bundled/bundled.tsv`. The two supplied images have no recorded licence yet; confirm before releasing an ISO. Details: [`wallpapers/README.md`](wallpapers/README.md), [`wallpapers/CREDITS.md`](wallpapers/CREDITS.md).

## 📚 Docs

[BUILDING](docs/BUILDING.md) · [CHANGES](docs/CHANGES.md) · [BOOT-CHECKLIST](docs/BOOT-CHECKLIST.md) · [VERIFY](docs/VERIFY.md) · [HARDWARE](docs/HARDWARE.md) · [RAM](docs/RAM.md) · [LICENSES](docs/LICENSES.md)

## 🙏 Credits & licenses

Ralie OS's own code is MIT. The desktop shell is **not** ours: Ralie OS ships, unmodified, the upstream
**[caelestia-dots/shell](https://github.com/caelestia-dots/shell)** (Caelestia shell) and
**[caelestia-dots/cli](https://github.com/caelestia-dots/cli)** (caelestia CLI), both © the Caelestia contributors and licensed
**GPL-3.0**. They are built from their AUR packages at pinned commits (`pkg/pin.env`) and installed as separate packages with their
own license files (`/usr/share/licenses/caelestia-shell`, `/usr/share/licenses/caelestia-cli`); their source is available from the
upstream repositories above. Ralie OS only adds configuration (`shell.json`), a colour scheme and Hyprland bindings, which are its own
work. Quickshell (LGPL-3.0) and m3shapes are likewise upstream. Full list: [docs/LICENSES.md](docs/LICENSES.md).

<div align="center"><sub>Ralie OS: MIT · Caelestia shell/cli: GPL-3.0 (upstream)</sub></div>
