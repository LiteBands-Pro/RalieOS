#!/usr/bin/env bash
# Build the Aether OS ISO from an Arch Linux Archive snapshot (see pkg/pin.env).
# Usage: sudo ./scripts/build.sh      (needs: archiso devtools git base-devel; run on Arch)
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd); cd "$ROOT"
# shellcheck source=../pkg/pin.env
. pkg/pin.env
ARCHIVE_DATE=${AETHER_ARCHIVE_DATE:-$ARCHIVE_DATE}      # override the pin without editing files
[[ $ARCHIVE_DATE =~ ^[0-9]{4}/[0-9]{2}/[0-9]{2}$ ]] || { echo "ARCHIVE_DATE must be YYYY/MM/DD (got '$ARCHIVE_DATE')"; exit 1; }
B=$ROOT/build; REPO=$B/repo/x86_64; CHROOT=$B/chroot; PROFILE=$B/profile; OUT=$ROOT/out
[ "$EUID" -eq 0 ] || { echo "run as root (mkarchiso/makechrootpkg)"; exit 1; }
mkdir -p "$B" "$REPO" "$OUT"
export AETHER_URL
[[ $AETHER_URL =~ ^https?://[A-Za-z0-9._:/-]+$ ]] || { echo "AETHER_URL must be a plain http(s) URL (got '$AETHER_URL')"; exit 1; }
[ -n "$CALAMARES_AUR_COMMIT" ] || { echo "Set CALAMARES_AUR_COMMIT (reviewed AUR commit): git ls-remote https://aur.archlinux.org/calamares.git HEAD"; exit 1; }
[[ $CALAMARES_AUR_COMMIT =~ ^[0-9a-f]{40}$ ]] || { echo "CALAMARES_AUR_COMMIT must be a full 40-hex commit"; exit 1; }

echo "==> 1/6 pinned mirrorlist ($ARCHIVE_DATE)"
echo "Server = https://archive.archlinux.org/repos/$ARCHIVE_DATE/\$repo/os/\$arch" > "$B/mirrorlist"
sed "s|@MIRRORLIST@|$B/mirrorlist|; s|@REPO@|$B/repo|" iso/pacman.conf.in > "$B/pacman.conf"
sed '/^\[aether\]/,$d' "$B/pacman.conf" > "$B/pacman-chroot.conf"     # chroot/check config: official repos only
echo "$ARCHIVE_DATE" > snapshot
if [ -n "$AETHER_REPO_URL" ]; then echo "$AETHER_REPO_URL" > repo-url; else rm -f repo-url; fi

echo "==> 1b/6 repo signing key (generated once per build dir; never committed)"
export GNUPGHOME=$B/gnupg
if [ ! -d "$GNUPGHOME" ]; then
  install -d -m 700 "$GNUPGHOME"
  gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "Aether OS Repo Signing <repo@aether-os.invalid>" ed25519 sign never
fi
FP=$(gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr:/{print $10; exit}')
[ -n "$FP" ] || { echo "no signing key"; exit 1; }
gpg --batch --export "$FP" > "$B/aether.gpg"; echo "$FP:4:" > "$B/aether-trusted"
# mkarchiso/pacstrap verify with the HOST keyring: trust this build key there (local signature only).
pacman-key --add "$B/aether.gpg" >/dev/null && pacman-key --lsign-key "$FP" >/dev/null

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
  for f in "$1"/*.pkg.tar.zst; do
    gpg --batch --yes --detach-sign --no-armor -u "$FP" -o "$f.sig" "$f"
    cp "$f" "$f.sig" "$REPO/"
  done
  ( cd "$REPO" && repo-add -q --sign --key "$FP" --verify aether.db.tar.zst ./*.pkg.tar.zst )
}
echo "==> 3b/6 wallpaper photos (public domain / CC0, verified against Wikimedia Commons)"
tools/fetch-wallpapers.sh || { echo "Wallpapers incomplete: see wallpapers/README.md for exactly which files to drop in, then re-run."; exit 1; }

echo "==> 4/6 build packages: aether-keyring, aether-hyprbars, aether-desktop, calamares (AUR, pinned)"
PK=$B/pkgsrc; rm -rf "$PK"; mkdir -p "$PK"; cp -r pkg/aether-keyring pkg/aether-hyprbars pkg/aether-desktop "$PK/"
cp "$B/aether.gpg" "$B/aether-trusted" "$PK/aether-keyring/"
build_pkg "$PK/aether-keyring"
# stamp the exact Hyprland version found in the snapshot + the pinned commit into the hyprbars PKGBUILD (work copy only)
sed -i "s|^_hlver=.*|_hlver=${have%%-*}|; s|^_commit=.*|_commit=$HYPRBARS_COMMIT|" "$PK/aether-hyprbars/PKGBUILD"
build_pkg "$PK/aether-hyprbars"
# staged copy of the tree with the build-time URL substituted (the git tree keeps @AETHER_URL@)
STAGE=$B/stage; rm -rf "$STAGE"; mkdir -p "$STAGE"
tar --exclude=./build --exclude=./out --exclude=./.git -cf - . | tar -xf - -C "$STAGE"
sed -i "s|@AETHER_URL@|$AETHER_URL|g" "$STAGE/calamares/branding/aether/branding.desc" "$STAGE/iso/airootfs/etc/os-release"
tar -czf "$PK/aether-desktop/aether-src.tar.gz" --transform 's,^\.,aether-os,' -C "$STAGE" .
build_pkg "$PK/aether-desktop"
# AUR calamares: pinned to a reviewed commit; PKGBUILD diff is shown so it can be reviewed before first use
rm -rf "$B/aur-calamares"; git clone -q https://aur.archlinux.org/calamares.git "$B/aur-calamares"
git -C "$B/aur-calamares" checkout -q "$CALAMARES_AUR_COMMIT" || { echo "pinned AUR commit not found"; exit 1; }
[ "$(git -C "$B/aur-calamares" rev-parse HEAD)" = "$CALAMARES_AUR_COMMIT" ] || { echo "AUR commit mismatch"; exit 1; }
build_pkg "$B/aur-calamares"

echo "==> 5/6 assemble archiso profile"
rm -rf "$PROFILE"; cp -r /usr/share/archiso/configs/releng "$PROFILE"
rm -rf "$PROFILE/airootfs/etc/systemd/system" "$PROFILE/airootfs/etc/motd" "$PROFILE/airootfs/root/.automated_script.sh" "$PROFILE/airootfs/root/.zlogin" "$PROFILE/airootfs/etc/ssh" "$PROFILE/airootfs/etc/xdg/reflector"
cp iso/packages.x86_64 iso/profiledef.sh "$PROFILE/"; cp "$B/pacman.conf" "$PROFILE/pacman.conf"
cp -r iso/airootfs/. "$PROFILE/airootfs/"
A=$PROFILE/airootfs
sed -i "s|@AETHER_URL@|$AETHER_URL|g" "$A/etc/os-release"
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
chown -R 1000:1000 "$A/home/aether"     # live user must be able to write ~/.config (mkarchiso keeps numeric owners)
# services: system + user (symlinks resolve once packages are installed)
S=$A/etc/systemd/system; mkdir -p "$S/multi-user.target.wants" "$S/sockets.target.wants" "$A/etc/systemd/user/sockets.target.wants" "$A/etc/systemd/user/default.target.wants"
for u in NetworkManager bluetooth power-profiles-daemon aether-power nftables; do ln -sf "/usr/lib/systemd/system/$u.service" "$S/multi-user.target.wants/$u.service"; done
ln -sf /etc/systemd/system/pacman-init.service "$S/multi-user.target.wants/pacman-init.service"   # keyring init on live boot (unit shipped in iso/airootfs)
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
