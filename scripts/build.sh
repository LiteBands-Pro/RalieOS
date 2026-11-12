#!/usr/bin/env bash
# Build the Aether OS ISO from an Arch Linux Archive snapshot (see pkg/pin.env).
# Usage: sudo ./scripts/build.sh      (needs: archiso devtools git base-devel; run on Arch)
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd); cd "$ROOT"
# shellcheck source=../pkg/pin.env
. pkg/pin.env
B=$ROOT/build; REPO=$B/repo/x86_64; CHROOT=$B/chroot; PROFILE=$B/profile; OUT=$ROOT/out
[ "$EUID" -eq 0 ] || { echo "run as root (mkarchiso/makechrootpkg)"; exit 1; }
mkdir -p "$B" "$REPO" "$OUT"

echo "==> 1/6 pinned mirrorlist ($ARCHIVE_DATE)"
echo "Server = https://archive.archlinux.org/repos/$ARCHIVE_DATE/\$repo/os/\$arch" > "$B/mirrorlist"
sed "s|@MIRRORLIST@|$B/mirrorlist|; s|@REPO@|$B/repo|" iso/pacman.conf.in > "$B/pacman.conf"
sed '/^\[aether\]/,$d' "$B/pacman.conf" > "$B/pacman-chroot.conf"     # chroot/check config: official repos only
echo "$ARCHIVE_DATE" > snapshot

echo "==> 2/6 verify every package resolves and Hyprland == $HYPRLAND_VER"
mkdir -p "$B/db"; PAC="pacman --config $B/pacman-chroot.conf --dbpath $B/db"   # private db: host untouched
$PAC -Sy >/dev/null
for p in $(grep -v '^aether-\|^calamares' iso/packages.x86_64); do
  $PAC -Si "$p" >/dev/null 2>&1 || echo "  MISSING in snapshot: $p"
done
have=$($PAC -Si hyprland | awk '/^Version/{print $3}')
case $have in "$HYPRLAND_VER"*) echo "  hyprland $have OK" ;; *) echo "  hyprland is $have, pin wants $HYPRLAND_VER: adjust ARCHIVE_DATE in pkg/pin.env"; exit 1 ;; esac

echo "==> 3/6 clean build chroot"
[ -d "$CHROOT/root" ] || { mkdir -p "$CHROOT"; mkarchroot -C "$B/pacman-chroot.conf" "$CHROOT/root" base-devel; }

build_pkg() {  # $1 = dir containing PKGBUILD
  ( cd "$1" && makechrootpkg -c -r "$CHROOT" ) || return 1
  cp "$1"/*.pkg.tar.zst "$REPO/"; ( cd "$REPO" && repo-add -q aether.db.tar.zst ./*.pkg.tar.zst )
}
echo "==> 3b/6 wallpaper photos (public domain / CC0, verified against Wikimedia Commons)"
tools/fetch-wallpapers.sh || { echo "Wallpapers incomplete: see wallpapers/README.md for exactly which files to drop in, then re-run."; exit 1; }

echo "==> 4/6 build packages: aether-hyprbars, aether-desktop, calamares (AUR)"
build_pkg pkg/aether-hyprbars
tar --exclude=build --exclude=out --exclude=.git -czf pkg/aether-desktop/aether-src.tar.gz --transform 's,^\.,aether-os,' -C "$ROOT" .
build_pkg pkg/aether-desktop
[ -d "$B/aur-calamares" ] || git clone --depth 1 https://aur.archlinux.org/calamares.git "$B/aur-calamares"
build_pkg "$B/aur-calamares"

echo "==> 5/6 assemble archiso profile"
rm -rf "$PROFILE"; cp -r /usr/share/archiso/configs/releng "$PROFILE"
rm -rf "$PROFILE/airootfs/etc/systemd/system" "$PROFILE/airootfs/etc/motd" "$PROFILE/airootfs/root/.automated_script.sh" "$PROFILE/airootfs/root/.zlogin" "$PROFILE/airootfs/etc/ssh" "$PROFILE/airootfs/etc/xdg/reflector"
cp iso/packages.x86_64 iso/profiledef.sh "$PROFILE/"; cp "$B/pacman.conf" "$PROFILE/pacman.conf"
cp -r iso/airootfs/. "$PROFILE/airootfs/"
A=$PROFILE/airootfs
# live user
echo 'aether:x:1000:1000::/home/aether:/bin/bash' >> "$A/etc/passwd"
echo 'aether:x:1000:' >> "$A/etc/group"; echo 'aether::14871::::::' >> "$A/etc/shadow"
echo 'aether:!::' >> "$A/etc/gshadow"
awk -F: -v OFS=: 'BEGIN{n=split("wheel video audio input lp storage network",g," ");for(i=1;i<=n;i++)w[g[i]]=1} ($1 in w){$4=($4==""?"aether":$4",aether")} {print}' "$A/etc/group" > "$A/etc/group.new" && mv "$A/etc/group.new" "$A/etc/group"
# live home from skel (+ installer shortcut pinned, first-run skipped)
mkdir -p "$A/home/aether"; cp -r config/skel/. "$A/home/aether/"
mkdir -p "$A/home/aether/.config/hypr"
printf 'source = /usr/share/aether/hypr/main.conf\n' > "$A/home/aether/.config/hypr/hyprland.conf"; cp config/hypr/hypridle.conf "$A/home/aether/.config/hypr/"
printf '{"firstRunDone": true, "pinned": "aether-install,firefox,foot,thunar,mousepad,mpv,aether-settings"}\n' > "$A/home/aether/.config/aether/settings.json"
# services: system + user (symlinks resolve once packages are installed)
S=$A/etc/systemd/system; mkdir -p "$S/multi-user.target.wants" "$S/sockets.target.wants" "$A/etc/systemd/user/sockets.target.wants" "$A/etc/systemd/user/default.target.wants"
for u in NetworkManager bluetooth power-profiles-daemon aether-power; do ln -sf "/usr/lib/systemd/system/$u.service" "$S/multi-user.target.wants/$u.service"; done
ln -sf /usr/lib/systemd/system/cups.socket "$S/sockets.target.wants/cups.socket"
ln -sf /usr/lib/systemd/system/graphical.target "$S/default.target"; ln -sf /usr/lib/systemd/system/greetd.service "$S/display-manager.service"
for s in pipewire pipewire-pulse; do ln -sf "/usr/lib/systemd/user/$s.socket" "$A/etc/systemd/user/sockets.target.wants/$s.socket"; done
ln -sf /usr/lib/systemd/user/wireplumber.service "$A/etc/systemd/user/default.target.wants/wireplumber.service"
# boot entries: branding, RAM-light live overlay, quiet
grep -rl 'Arch Linux install medium' "$PROFILE" 2>/dev/null | xargs -r sed -i 's/Arch Linux install medium/Aether OS (Try or Install)/g; s/Arch Linux/Aether OS/g'
sed -i 's|^\(APPEND .*archisobasedir=[^ ]*\)|\1 cow_spacesize=1G quiet loglevel=3|' "$PROFILE"/syslinux/*.cfg
sed -i 's|^\(options .*archisobasedir=[^ ]*\)|\1 cow_spacesize=1G quiet loglevel=3|' "$PROFILE"/efiboot/loader/entries/*.conf

echo "==> 6/6 mkarchiso"
mkarchiso -v -w "$B/work" -o "$OUT" "$PROFILE"
ls -lh "$OUT"/*.iso
