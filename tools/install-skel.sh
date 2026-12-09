#!/usr/bin/env bash
# install-skel.sh DEST GEN      (GEN = output dir of tools/build-assets.py)
# The ONE place that defines a new Ralie user's home. Used by
#   pkg/ralie-desktop/PKGBUILD  -> $pkgdir/etc/skel           (installed system: useradd -m copies /etc/skel)
#   scripts/build.sh            -> airootfs/home/ralie        (live ISO user; mkarchiso copies the overlay before
#                                                              pacstrap, so /etc/skel does not exist yet at that point)
# so the live session and a freshly installed account start from byte-identical files.
set -euo pipefail
dest=${1:?usage: install-skel.sh DEST GEN}; gen=${2:?usage: install-skel.sh DEST GEN}
[ -d "$gen/desktop" ] || { echo "install-skel.sh: $gen/desktop missing (run tools/build-assets.py first)" >&2; exit 1; }
root=$(cd "$(dirname "$0")/.." && pwd)
install -d "$dest"
cp -r "$root/config/skel/." "$dest/"
# Hyprland: user file only sources the upgrade-safe system config (Caelestia exec-once, dwindle, borders live there)
printf '# Ralie defaults live in /usr/share/ralie/hypr/main.conf. Add your overrides below.\nsource = /usr/share/ralie/hypr/main.conf\n' \
  | install -Dm644 /dev/stdin "$dest/.config/hypr/hyprland.conf"
# slate GTK/Qt/foot defaults matching the locked Caelestia scheme (caelestia-cli rewrites these if the user changes scheme)
install -Dm644 "$gen/desktop/foot.ini" "$dest/.config/foot/foot.ini"
for v in gtk-3.0 gtk-4.0; do
  install -Dm644 "$gen/desktop/gtk.css" "$dest/.config/$v/gtk.css"
  install -Dm644 "$gen/desktop/gtk-settings.ini" "$dest/.config/$v/settings.ini"
done
install -Dm644 "$gen/desktop/qt6ct.conf" "$dest/.config/qt6ct/qt6ct.conf"
# Caelestia state: colours locked to the Ralie scheme, wallpaper pre-set (no first-run "no wallpaper" state)
python3 "$root/tools/caelestia-scheme.py" --check "$dest/.local/state/caelestia/scheme.json"
[ -s "$dest/.local/state/caelestia/wallpaper/path.txt" ]
find "$dest" -type d -exec chmod 755 {} +
find "$dest" -type f -exec chmod 644 {} +
