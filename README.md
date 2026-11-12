# Aether OS - "Light as air."
Arch + archiso, Hyprland 0.54.x (pinned), Quickshell shell, GRUB + grub-btrfs, Calamares, flat design only.

## Build (on an Arch machine, as root)
    sudo pacman -S --needed archiso devtools git base-devel qemu-desktop python imagemagick curl
    sudo ./scripts/build.sh                 # builds hyprbars, aether-desktop, calamares (AUR), then the ISO -> out/
    ./scripts/test-qemu.sh uefi             # or: bios   |   ./scripts/test-vbox.sh
    ./scripts/measure.sh                    # inside the live/installed session, after ~60 s idle
    ./scripts/hwcheck.sh                    # hardware checklist helper (docs/HARDWARE.md)

## Wallpapers
Real public-domain/CC0 photographs, fetched at build time: see wallpapers/README.md and wallpapers/CREDITS.md (no photo is committed to the repo).

## Layout
design/ tokens + brand logos | tools/ asset generator | shell/ Quickshell QML | bin/ lib/ helpers and daemons
config/ Hyprland, system, polkit, skel | plymouth/ grub/ greeter/ calamares/ | pkg/ PKGBUILDs + pin.env | iso/ profile | docs/

## Before shipping
- `pkg/pin.env`: Arch Archive date + Hyprland version. Moving the pin = adopting a newer tested set.
- Replace https://example.org/aether URLs (calamares branding, os-release) and set a real `[aether]` repo Server for updates.
- This tree was written and syntax-checked offline; it has NOT been booted. Expect first-boot fixes (Quickshell/Hyprland APIs move).

## Previews
docs/previews/*.png are design mockups rendered from the tokens (`tools/render-previews.py`), not captures of a running session.
