#!/usr/bin/env bash
# Build the Ralie OS ISO from an Arch Linux Archive snapshot (see pkg/pin.env).
# Usage: sudo ./scripts/build.sh [--refresh-calamares]
#        (needs on the host: archiso devtools git base-devel python curl; run on Arch)
#
# Configuration is read from pkg/pin.env (+ optional pkg/pin.local.env) BY THIS SCRIPT, so it survives `sudo`,
# which strips the environment. Variables you export still win where noted:
#   CALAMARES_AUR_COMMIT        override the pinned AUR commit (40 hex)
#   RALIE_REFRESH_CALAMARES=1  same as --refresh-calamares: look up AUR HEAD live and rewrite the pin in pkg/pin.env
#   RALIE_ARCHIVE_DATE         YYYY/MM/DD override of ARCHIVE_DATE
#   RALIE_SKIP_SIGN=1          do not sign the local [ralie] repo (headless/no-gpg fallback; see step 1b)
#   RALIE_WALLPAPER_FALLBACK   auto (default) | never | always   (see tools/fetch_wallpapers.py)
# With `sudo` use:  sudo --preserve-env=RALIE_SKIP_SIGN,RALIE_URL ./scripts/build.sh   or put the values in pkg/pin.local.env
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd); cd "$ROOT"
die() { echo "ERROR: $*" >&2; exit 1; }

# --- root: re-exec through sudo (keeping the environment) instead of just failing -------------------------------
if [ "$EUID" -ne 0 ]; then
  command -v sudo >/dev/null || die "run as root (mkarchiso/makechrootpkg)"
  exec sudo --preserve-env bash "$ROOT/scripts/build.sh" "$@"
fi

REFRESH_CALAMARES=${RALIE_REFRESH_CALAMARES:-0}
for a in "$@"; do
  case $a in
    --refresh-calamares) REFRESH_CALAMARES=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) die "unknown argument '$a' (see --help)" ;;
  esac
done

# --- load the pins (shell syntax). An exported CALAMARES_AUR_COMMIT overrides the file. -------------------------
_env_commit=${CALAMARES_AUR_COMMIT:-}
# shellcheck source=../pkg/pin.env
. pkg/pin.env
if [ -f pkg/pin.local.env ]; then
  # shellcheck disable=SC1091
  . pkg/pin.local.env
fi
if [ -n "$_env_commit" ]; then CALAMARES_AUR_COMMIT=$_env_commit; fi
: "${AUR_EXTRA:=}"
ARCHIVE_DATE=${RALIE_ARCHIVE_DATE:-$ARCHIVE_DATE}      # override the pin without editing files
[[ $ARCHIVE_DATE =~ ^[0-9]{4}/[0-9]{2}/[0-9]{2}$ ]] || die "ARCHIVE_DATE must be YYYY/MM/DD (got '$ARCHIVE_DATE')"
B=$ROOT/build; REPO=$B/repo/x86_64; CHROOT=$B/chroot; PROFILE=$B/profile; OUT=$ROOT/out
export RALIE_URL
[[ $RALIE_URL =~ ^https?://[A-Za-z0-9._:/-]+$ ]] || die "RALIE_URL must be a plain http(s) URL (got '$RALIE_URL')"
for c in git curl python3 makechrootpkg mkarchroot arch-nspawn mkarchiso repo-add gpg pacman-key; do
  command -v "$c" >/dev/null || die "missing host tool '$c' (pacman -S --needed archiso devtools git base-devel python curl)"
done
# Files can lose their +x bit (zip/NTFS/git config): never depend on it.
chmod +x scripts/*.sh tools/*.sh tools/*.py lib/* bin/* 2>/dev/null || true

# --- Calamares AUR pin: a live lookup happens ONLY when explicitly asked to refresh ------------------------------
resolve_aur_head() {
  local h=""
  h=$(git ls-remote "https://aur.archlinux.org/${1:-calamares}.git" HEAD 2>/dev/null | awk '{print $1; exit}') || true
  if ! [[ $h =~ ^[0-9a-f]{40}$ ]]; then
    h=$(curl -fsSL --retry 3 --max-time 30 "https://aur.archlinux.org/cgit/aur.git/atom/?h=${1:-calamares}" 2>/dev/null \
        | grep -oE 'id=[0-9a-f]{40}' | head -n1 | cut -d= -f2) || true
  fi
  [[ $h =~ ^[0-9a-f]{40}$ ]] || return 1
  echo "$h"
}
if [ "$REFRESH_CALAMARES" = 1 ]; then
  echo "==> 0/6 refreshing the calamares AUR pin (git ls-remote, then AUR cgit atom feed as fallback)"
  new=$(resolve_aur_head) || die "could not reach aur.archlinux.org; keeping the pin in pkg/pin.env is the safe choice (unset --refresh-calamares)"
  if [ "$new" != "$CALAMARES_AUR_COMMIT" ]; then
    echo "  calamares pin: $CALAMARES_AUR_COMMIT -> $new   (review the PKGBUILD shown in step 4, then commit pkg/pin.env)"
    sed -i -E "s/^CALAMARES_AUR_COMMIT=.*/CALAMARES_AUR_COMMIT=$new/" pkg/pin.env
    CALAMARES_AUR_COMMIT=$new
  else
    echo "  pin already at AUR HEAD ($new)"
  fi
fi
[ -n "$CALAMARES_AUR_COMMIT" ] || die "CALAMARES_AUR_COMMIT is empty: set it in pkg/pin.env (or run with --refresh-calamares)"
[[ $CALAMARES_AUR_COMMIT =~ ^[0-9a-f]{40}$ ]] || die "CALAMARES_AUR_COMMIT must be a full 40-hex commit (got '$CALAMARES_AUR_COMMIT')"
# Brave (AUR brave-bin): pinned like calamares; an empty pin is resolved once and written back to pkg/pin.env
: "${SOURCE_MIRROR_BASES:=}"
: "${BRAVE_AUR_COMMIT:=}"
if [ -z "$BRAVE_AUR_COMMIT" ]; then
  echo "==> brave-bin AUR pin is empty: looking up AUR HEAD once (written to pkg/pin.env; review the PKGBUILD facts printed in step 4)"
  BRAVE_AUR_COMMIT=$(resolve_aur_head brave-bin) || die "could not reach aur.archlinux.org to pin brave-bin: set BRAVE_AUR_COMMIT in pkg/pin.env"
  sed -i -E "s/^BRAVE_AUR_COMMIT=.*/BRAVE_AUR_COMMIT=$BRAVE_AUR_COMMIT/" pkg/pin.env
fi
[[ $BRAVE_AUR_COMMIT =~ ^[0-9a-f]{40}$ ]] || die "BRAVE_AUR_COMMIT must be a full 40-hex commit (got '$BRAVE_AUR_COMMIT')"
case " $AUR_EXTRA " in *" brave-bin:"*) ;; *) AUR_EXTRA="$AUR_EXTRA brave-bin:$BRAVE_AUR_COMMIT" ;; esac
AUR_EXTRA_NAMES=""
for e in $AUR_EXTRA; do
  [[ $e =~ ^[a-z0-9@._+-]+:[0-9a-f]{40}$ ]] || die "AUR_EXTRA entries must be name:40-hex-commit (got '$e')"
  AUR_EXTRA_NAMES="$AUR_EXTRA_NAMES ${e%%:*}"
done
# Caelestia desktop shell chain (upstream caelestia-dots/shell + cli via the AUR), pinned like AUR_EXTRA, built in order in step 4b
: "${CAELESTIA_AUR:=}"; : "${QUICKSHELL_COMMIT:=}"; : "${M3SHAPES_COMMIT:=}"
[ -n "$CAELESTIA_AUR" ] || die "CAELESTIA_AUR is empty in pkg/pin.env (the desktop shell would be missing)"
CAELESTIA_NAMES=""
for e in $CAELESTIA_AUR; do
  [[ $e =~ ^[a-z0-9@._+-]+:[0-9a-f]{40}$ ]] || die "CAELESTIA_AUR entries must be name:40-hex-commit (got '$e')"
  CAELESTIA_NAMES="$CAELESTIA_NAMES ${e%%:*}"
done
for n in caelestia-shell caelestia-cli quickshell-git; do
  case " $CAELESTIA_NAMES " in *" $n "*) ;; *) die "CAELESTIA_AUR must contain $n" ;; esac
done
[[ $QUICKSHELL_COMMIT =~ ^[0-9a-f]{40}$ ]] || die "QUICKSHELL_COMMIT must be a full 40-hex commit (got '$QUICKSHELL_COMMIT')"
[[ $M3SHAPES_COMMIT =~ ^[0-9a-f]{40}$ ]] || die "M3SHAPES_COMMIT must be a full 40-hex commit (got '$M3SHAPES_COMMIT')"

# --- consistency: Calamares must unpack the exact squashfs mkarchiso will write ----------------------------------
inst_dir=$(bash -c 'declare -A file_permissions; . iso/profiledef.sh >/dev/null 2>&1; echo "$install_dir"')   # mkarchiso declares the assoc array first
[ -n "$inst_dir" ] || die "install_dir not set in iso/profiledef.sh"
sfs_path="/run/archiso/bootmnt/$inst_dir/x86_64/airootfs.sfs"
grep -qF "source: \"$sfs_path\"" calamares/modules/unpackfs.conf \
  || die "calamares/modules/unpackfs.conf must use source: \"$sfs_path\" (iso/profiledef.sh install_dir=\"$inst_dir\"). Change both together."

# wipe the local repo every run: no stale/unsigned leftovers when switching RALIE_SKIP_SIGN, no old calamares versions
rm -rf "$B/repo"; mkdir -p "$B" "$REPO" "$OUT"

echo "==> 1/6 pinned mirrorlist ($ARCHIVE_DATE)"
echo "Server = https://archive.archlinux.org/repos/$ARCHIVE_DATE/\$repo/os/\$arch" > "$B/mirrorlist"
sed "s|@MIRRORLIST@|$B/mirrorlist|; s|@REPO@|$B/repo|" iso/pacman.conf.in > "$B/pacman.conf"
sed '/^\[ralie\]/,$d' "$B/pacman.conf" > "$B/pacman-chroot.conf"     # chroot/check config: official repos only
# arch-nspawn/mkarchroot copy this file INTO the chroot, where the host path $B/mirrorlist does not exist
# ("config file .../build/mirrorlist could not be read"): inline the Server line instead of Include-ing the file.
sed -i "s|^Include *= *$B/mirrorlist\$|Server = https://archive.archlinux.org/repos/$ARCHIVE_DATE/\\\$repo/os/\\\$arch|" "$B/pacman-chroot.conf"
! grep -q "^Include.*$B/mirrorlist" "$B/pacman-chroot.conf" || die "pacman-chroot.conf still includes the host mirrorlist"
echo "$ARCHIVE_DATE" > snapshot
if [ -n "$RALIE_REPO_URL" ]; then echo "$RALIE_REPO_URL" > repo-url; else rm -f repo-url; fi

echo "==> 1b/6 repo signing key (generated once per build dir; never committed)"
SIGN=1; [ "${RALIE_SKIP_SIGN:-0}" = 1 ] && SIGN=0
FP=""
if [ "$SIGN" = 1 ]; then
  export GNUPGHOME=$B/gnupg
  install -d -m 700 "$GNUPGHOME"; chmod 700 "$GNUPGHOME"            # gpg refuses/ignores a homedir with loose permissions
  find "$GNUPGHOME" -type d -exec chmod 700 {} + 2>/dev/null || true
  find "$GNUPGHOME" -type f -exec chmod 600 {} + 2>/dev/null || true
  # repo-add and makepkg call plain `gpg`: give it batch + loopback pinentry through the homedir config, not just our own calls
  printf '%s\n' 'batch' 'no-tty' 'yes' 'pinentry-mode loopback' > "$GNUPGHOME/gpg.conf"
  printf '%s\n' 'allow-loopback-pinentry' > "$GNUPGHOME/gpg-agent.conf"
  chmod 600 "$GNUPGHOME/gpg.conf" "$GNUPGHOME/gpg-agent.conf"
  trap 'gpgconf --kill gpg-agent >/dev/null 2>&1 || true' EXIT
  GPG=(gpg --homedir "$GNUPGHOME" --batch --yes --pinentry-mode loopback)
  signing_fp() {   # primary-key fingerprint of the first SECRET key (40 hex), machine-readable
    "${GPG[@]}" --with-colons --fingerprint --list-secret-keys 2>/dev/null \
      | awk -F: '$1=="sec"{s=1; next} s && $1=="fpr"{print $10; exit}'
  }
  FP=$(signing_fp || true)
  if ! [[ $FP =~ ^[0-9A-Fa-f]{40}$ ]]; then
    echo "  generating a new ed25519 signing key"
    "${GPG[@]}" --passphrase '' --quick-generate-key "Ralie OS Repo Signing <repo@ralie-os.invalid>" ed25519 sign never
    FP=$(signing_fp || true)
  fi
  [[ $FP =~ ^[0-9A-Fa-f]{40}$ ]] || die "no usable signing key in $GNUPGHOME (re-run with RALIE_SKIP_SIGN=1 to build an unsigned local repo)"
  # prove signing works NOW, not 20 minutes later inside repo-add
  printf 'ralie' | "${GPG[@]}" --detach-sign --no-armor -u "$FP" >/dev/null \
    || die "gpg cannot sign with $FP (check $GNUPGHOME permissions / gpg-agent); re-run with RALIE_SKIP_SIGN=1 to skip signing"
  "${GPG[@]}" --export "$FP" > "$B/ralie.gpg"; echo "$FP:4:" > "$B/ralie-trusted"
  # mkarchiso/pacstrap verify with the HOST keyring: trust this build key there (local signature only).
  [ -d /etc/pacman.d/gnupg ] || { pacman-key --init; pacman-key --populate archlinux; }
  pacman-key --add "$B/ralie.gpg" >/dev/null && pacman-key --lsign-key "$FP" >/dev/null
  echo "  signing with $FP"
else
  echo "  RALIE_SKIP_SIGN=1: the local [ralie] repo is NOT signed; ralie-keyring ships an EMPTY keyring."
  echo "  Fine for local testing. Do not publish this ISO/repo."
  : > "$B/ralie.gpg"; : > "$B/ralie-trusted"
  sed -i '/^\[ralie\]/,$ s/^SigLevel.*/SigLevel = Optional/' "$B/pacman.conf"    # build-time config only; the template stays 'Required'
fi

echo "==> 2/6 verify every package resolves and Hyprland == $HYPRLAND_VER"
mkdir -p "$B/db"; PAC="pacman --config $B/pacman-chroot.conf --dbpath $B/db"   # private db: host untouched
# archive.archlinux.org is slow / rate-limits CI runners ("Connection timed out after 10001 milliseconds"): no download timeout, 5 attempts
synced=0
for try in 1 2 3 4 5; do
  if $PAC -Sy --disable-download-timeout >/dev/null; then synced=1; break; fi
  echo "   archive.archlinux.org did not answer (attempt $try/5), retrying in 30 s"; sleep 30
done
[ "$synced" = 1 ] || die "could not sync the pinned Arch Archive snapshot (is archive.archlinux.org reachable? re-run later)"
# everything in packages.x86_64 that is not built into [ralie] must come from the snapshot: fail now, not 40 minutes later in mkarchiso
snap_missing=()
for p in $(grep -v '^ralie-\|^calamares' iso/packages.x86_64); do
  case " $AUR_EXTRA_NAMES $CAELESTIA_NAMES " in *" $p "*) continue ;; esac
  $PAC -Si "$p" >/dev/null 2>&1 || { echo "  MISSING in snapshot: $p"; snap_missing+=("$p"); }
done
[ "${#snap_missing[@]}" = 0 ] || die "iso/packages.x86_64 lists packages that are not in core/extra at $ARCHIVE_DATE: ${snap_missing[*]} (move ARCHIVE_DATE or add them to AUR_EXTRA/CAELESTIA_AUR)"
have=$($PAC -Si hyprland | awk '/^Version/{print $3}')
case $have in "$HYPRLAND_VER"*) echo "  hyprland $have OK" ;; *) die "hyprland is $have, pin wants $HYPRLAND_VER: adjust ARCHIVE_DATE in pkg/pin.env" ;; esac

echo "==> 3/6 clean build chroot"
if [ -d "$CHROOT/root" ] && [ "$(cat "$CHROOT/.archive-date" 2>/dev/null || true)" != "$ARCHIVE_DATE" ]; then
  echo "  cached chroot was built for another archive date: recreating"; rm -rf "$CHROOT"
fi
if [ ! -d "$CHROOT/root" ]; then
  mkdir -p "$CHROOT"; mkarchroot -C "$B/pacman-chroot.conf" "$CHROOT/root" base-devel
  echo "$ARCHIVE_DATE" > "$CHROOT/.archive-date"
fi
# Pre-seed what the AUR calamares build needs (python + Qt6), so a PKGBUILD that under-declares them still builds,
# and bring the cached root chroot to the pinned snapshot. makechrootpkg copies this root for every build.
CAL_SEED=(python python-yaml python-jsonschema qt6-base qt6-svg qt6-declarative qt6-tools)
arch-nspawn -C "$B/pacman-chroot.conf" "$CHROOT/root" pacman -Syu --disable-download-timeout --noconfirm --needed "${CAL_SEED[@]}"

# makechrootpkg runs makepkg as the INVOKING user taken from $SUDO_USER; as plain root (CI container, root shell) that is empty and it
# dies with "id: '': no such user" + sudo usage + "Could not download sources". Give it a real unprivileged user.
BUILD_USER=${SUDO_USER:-}
{ [ -n "$BUILD_USER" ] && [ "$BUILD_USER" != root ]; } || BUILD_USER=builder
id "$BUILD_USER" >/dev/null 2>&1 || useradd -m -u 1001 -s /bin/bash "$BUILD_USER"
try_url() {  # url out expected-sha256 : download one candidate and accept it only if it matches the pinned checksum
  local url=$1 out=$2 want=$3 got
  curl -fsSL --connect-timeout 15 --max-time 900 --retry 2 --retry-all-errors --retry-delay 3 -o "$out.part" "$url" || { rm -f "$out.part"; return 1; }
  if [ -n "$want" ] && [ "$want" != SKIP ]; then
    got=$(sha256sum "$out.part" | cut -d' ' -f1)
    [ "$got" = "$want" ] || { echo "   rejected (checksum differs, not the same file): $url"; rm -f "$out.part"; return 1; }
  fi
  mv "$out.part" "$out"
}
prefetch_sources() {  # $1 = AUR dir: put URL sources in place BEFORE makepkg runs (makepkg then verifies the pinned checksums again)
  # Order: local cache (sources/, kept between CI runs; you can also drop a file there) -> the upstream URL -> mirrors. A mirror is only
  # accepted when its bytes match the PKGBUILD's sha256, so an unverified or wrong mirror can never inject anything.
  # Mirrors: every base in SOURCE_MIRROR_BASES (pkg/pin.env) as <base>/<file>, then the Internet Archive's raw copy of the upstream URL.
  # Calamares 3.4+ is released ONLY on codeberg.org (no GitHub mirror exists unless you upload one).
  local dir=$1 line name url want n=0 cache=$ROOT/sources base got=0
  local -a srcs=() sums=()
  [ -f "$dir/.SRCINFO" ] || return 0
  mkdir -p "$cache"
  while IFS= read -r line; do srcs+=("${line#*= }"); done < <(grep -E '^[[:space:]]*source(_x86_64)? = ' "$dir/.SRCINFO")
  while IFS= read -r line; do sums+=("${line#*= }"); done < <(grep -E '^[[:space:]]*sha256sums(_x86_64)? = ' "$dir/.SRCINFO")
  for line in "${srcs[@]}"; do
    want=${sums[$n]:-}; n=$((n + 1)); name=""; url=$line
    case $line in *::*) name=${line%%::*}; url=${line#*::} ;; esac
    case $url in http://*|https://*) ;; *) continue ;; esac
    [ -n "$name" ] || name=$(basename "$url")
    [ -e "$dir/$name" ] && continue
    if [ -s "$cache/$name" ]; then echo "   using cached source $name"; cp "$cache/$name" "$dir/$name"; continue; fi
    got=0
    for cand in "$url" $(for base in ${SOURCE_MIRROR_BASES:-}; do echo "${base%/}/$name"; done) "https://web.archive.org/web/2id_/$url"; do
      echo "   fetching $name from $cand"
      if try_url "$cand" "$dir/$name" "$want"; then cp "$dir/$name" "$cache/$name"; got=1; break; fi
    done
    [ "$got" = 1 ] || echo "   no source for $name could be downloaded (makepkg will try the original URL once more)"
  done
  chown -R "$BUILD_USER" "$dir"
}
build_pkg() {  # $1 = dir containing PKGBUILD; further args go to makechrootpkg (e.g. -I <pkgfile>)
  local dir=$1 f; shift
  rm -f "$dir"/*.pkg.tar.zst "$dir"/*.pkg.tar.zst.sig
  chown -R "$BUILD_USER" "$dir"        # makepkg (as $BUILD_USER) downloads sources and writes the package here
  prefetch_sources "$dir"
  # source downloads (codeberg.org, GitHub, AUR) occasionally fail on a flaky network or outage ("Could not resolve host"): retry the whole build 3 times
  local try
  for try in 1 2 3; do
    ( cd "$dir" && SUDO_USER=$BUILD_USER makechrootpkg -c -r "$CHROOT" "$@" ) && break
    [ "$try" = 3 ] && return 1
    echo "==> build of $(basename "$dir") failed (attempt $try/3), retrying in 20 s"; sleep 20
  done
  for f in "$dir"/*.pkg.tar.zst; do
    [ -e "$f" ] || die "makechrootpkg produced no package in $dir"
    if [ "$SIGN" = 1 ]; then
      gpg --homedir "$GNUPGHOME" --batch --yes --pinentry-mode loopback --detach-sign --no-armor -u "$FP" -o "$f.sig" "$f"
      cp "$f.sig" "$REPO/"
    fi
    cp "$f" "$REPO/"
  done
  # repo-add's own --sign/--verify failed on the 2nd package ("gpg: no signed data ... Database signature was NOT valid!"):
  # update the db unsigned, then sign + verify it ourselves with the same gpg call that signs the packages.
  ( cd "$REPO"
    repo-add -q ralie.db.tar.zst ./*.pkg.tar.zst
    if [ "$SIGN" = 1 ]; then
      for d in ralie.db.tar.zst ralie.files.tar.zst; do
        rm -f "$d.sig"
        gpg --homedir "$GNUPGHOME" --batch --yes --pinentry-mode loopback --detach-sign --no-armor -u "$FP" -o "$d.sig" "$d"
        gpg --homedir "$GNUPGHOME" --batch --verify "$d.sig" "$d" 2>/dev/null || die "signature check of $d failed"
      done
      ln -sf ralie.db.tar.zst.sig ralie.db.sig; ln -sf ralie.files.tar.zst.sig ralie.files.sig
    fi )
}
repo_pkg_args() {  # -I arguments for already-built [ralie] packages (chroot builds do not see the local repo)
  # exact pkgname match: strip -pkgver-pkgrel-arch from the file name (a pkgver may start with a letter, e.g. qt6-m3shapes-git r39.32ad9ce)
  local n f b; for n in "$@"; do for f in "$REPO/$n"-*.pkg.tar.zst; do
    [ -e "$f" ] || continue
    b=${f##*/}; b=${b%.pkg.tar.zst}; b=${b%-*}; b=${b%-*}; b=${b%-*}
    [ "$b" = "$n" ] && printf '%s\n' -I "$f"
  done; done
}
pin_git_source() {  # dir commit : rewrite every unpinned git+ source in a -git PKGBUILD to #commit=<commit> (work copy only)
  local f=$1/PKGBUILD c=$2
  [[ $c =~ ^[0-9a-f]{40}$ ]] || die "bad git pin '$c' for $1"
  # git.outfoxxed.me (quickshell's home) returns 502 in CI: fetch the same history from the official GitHub mirror (commit hashes are identical).
  # The AUR PKGBUILD has url='https://git.outfoxxed.me/quickshell/quickshell' (no .git) and uses source=("git+$url.git"), so match the path without .git.
  sed -i 's|git\.outfoxxed\.me/quickshell/quickshell|github.com/quickshell-mirror/quickshell|g' "$f"
  sed -i -E "/git\+/{/#(commit|tag|branch)=/!s|(git\+[^\"' )]+)|\1#commit=$c|}" "$f"
  grep -q "#commit=$c" "$f" || die "could not pin the git source of $f to $c"
}
aur_preflight() {  # name dir provided-names... : every (make)depends must be in core/extra (snapshot) or built earlier in this run
  local name=$1 dir=$2 d; shift 2; local -a miss=()
  [ -f "$dir/.SRCINFO" ] || { echo "  ($name has no .SRCINFO: dependency preflight skipped)"; return 0; }
  while IFS= read -r d; do
    d=${d%%[<>=]*}; [ -n "$d" ] || continue
    case " $* " in *" $d "*) continue ;; esac
    $PAC -Sp --noconfirm "$d" >/dev/null 2>&1 || miss+=("$d")
  done < <(sed -n -E 's/^[[:space:]]*(make)?depends(_x86_64)? = ([^ ]+).*/\3/p' "$dir/.SRCINFO" | sort -u)
  [ "${#miss[@]}" = 0 ] && return 0
  echo "ERROR: $name depends on packages that are neither in core/extra at $ARCHIVE_DATE nor built earlier: ${miss[*]}" >&2
  echo "       Add each one (in build order, BEFORE $name) to CAELESTIA_AUR in pkg/pin.env as name:<reviewed 40-hex AUR commit>, or move ARCHIVE_DATE." >&2
  exit 1
}
aur_checkout() {  # name commit dest : pinned, verified clone
  local name=$1 commit=$2 dest=$3 try
  [[ $name =~ ^[a-z0-9@._+-]+$ ]] || die "bad AUR package name '$name'"
  [[ $commit =~ ^[0-9a-f]{40}$ ]] || die "bad AUR commit for $name"
  for try in 1 2 3; do
    rm -rf "$dest"
    git clone -q "https://aur.archlinux.org/$name.git" "$dest" && break
    [ "$try" = 3 ] && die "cannot clone https://aur.archlinux.org/$name.git"
    sleep $((try * 5))
  done
  git -C "$dest" checkout -q "$commit" || die "pinned AUR commit $commit not found for $name"
  [ "$(git -C "$dest" rev-parse HEAD)" = "$commit" ] || die "AUR commit mismatch for $name"
}

echo "==> 3b/6 wallpaper photos (public domain / CC0 from Wikimedia Commons; offline/rate-limit => deterministic generated fallback)"
# bash/python3 invoked explicitly: never depends on +x bits. Network trouble is NOT fatal (fallback fills wallpapers/list.tsv).
RALIE_WALLPAPER_FALLBACK=${RALIE_WALLPAPER_FALLBACK:-auto} python3 tools/fetch_wallpapers.py \
  || die "wallpapers incomplete even with fallback (RALIE_WALLPAPER_FALLBACK=never?). See wallpapers/README.md"

echo "==> 4/6 build packages: ralie-keyring, Caelestia shell chain (AUR, pinned), ralie-desktop, calamares (AUR, pinned)"
PK=$B/pkgsrc; rm -rf "$PK"; mkdir -p "$PK"; cp -r pkg/ralie-keyring pkg/ralie-desktop "$PK/"
cp "$B/ralie.gpg" "$B/ralie-trusted" "$PK/ralie-keyring/"
build_pkg "$PK/ralie-keyring"

echo "==> 4b/6 upstream Caelestia shell + cli (caelestia-dots, GPL-3.0) and their AUR dependencies, in order"
# Built as $BUILD_USER inside the clean chroot of the pinned snapshot (makechrootpkg runs makepkg -s there), so quickshell and
# the QML plugins link against exactly the Qt the ISO installs. Each package gets every earlier one via -I; all land in the signed [ralie].
CAEL_BUILT=""; CAEL_IARGS=()
for e in $CAELESTIA_AUR; do
  n=${e%%:*}; c=${e##*:}
  if $PAC -Si "$n" >/dev/null 2>&1; then echo "  $n: provided by core/extra at $ARCHIVE_DATE, using the official package"; continue; fi
  echo "  AUR $n @ $c"
  aur_checkout "$n" "$c" "$B/aur-$n"
  case $n in
    quickshell-git)   pin_git_source "$B/aur-$n" "$QUICKSHELL_COMMIT" ;;
    qt6-m3shapes-git) pin_git_source "$B/aur-$n" "$M3SHAPES_COMMIT" ;;
  esac
  grep -E '^[[:space:]]*(pkgver|depends|makedepends) ' "$B/aur-$n/.SRCINFO" 2>/dev/null | sed 's/^[[:space:]]*/    /' || true
  # shellcheck disable=SC2086  # intentional word split of the name lists
  aur_preflight "$n" "$B/aur-$n" $CAELESTIA_NAMES
  build_pkg "$B/aur-$n" ${CAEL_IARGS[@]+"${CAEL_IARGS[@]}"}
  while IFS= read -r l; do CAEL_IARGS+=("$l"); done < <(repo_pkg_args "$n")
  CAEL_BUILT="$CAEL_BUILT $n"
done
for n in caelestia-shell caelestia-cli quickshell-git; do
  case " $CAEL_BUILT " in *" $n "*) ;; *) $PAC -Si "$n" >/dev/null 2>&1 || die "$n was neither built nor found in the snapshot" ;; esac
done
# staged copy of the tree with the build-time URL substituted (the git tree keeps @RALIE_URL@)
STAGE=$B/stage; rm -rf "$STAGE"; mkdir -p "$STAGE"
tar --exclude=./build --exclude=./out --exclude=./.git -cf - . | tar -xf - -C "$STAGE"
sed -i "s|@RALIE_URL@|$RALIE_URL|g" "$STAGE/calamares/branding/ralie/branding.desc" "$STAGE/iso/airootfs/etc/os-release"
tar -czf "$PK/ralie-desktop/ralie-src.tar.gz" --transform 's,^\.,ralie-os,' -C "$STAGE" .
# ralie-desktop depends on ralie-keyring and the Caelestia shell: they only exist in the local repo, so hand them to the chroot explicitly
mapfile -t IARGS < <(repo_pkg_args ralie-keyring)
build_pkg "$PK/ralie-desktop" "${IARGS[@]}" ${CAEL_IARGS[@]+"${CAEL_IARGS[@]}"}
# AUR packages: pinned to reviewed commits; PKGBUILD facts are shown so they can be reviewed before first use
PROVIDED="ralie-keyring ralie-desktop$AUR_EXTRA_NAMES$CAELESTIA_NAMES"
EXTRA_IARGS=()
for e in $AUR_EXTRA; do
  n=${e%%:*}; c=${e##*:}
  echo "  AUR extra: $n @ $c"
  aur_checkout "$n" "$c" "$B/aur-$n"
  build_pkg "$B/aur-$n"
  while IFS= read -r l; do EXTRA_IARGS+=("$l"); done < <(repo_pkg_args "$n")
done
aur_checkout calamares "$CALAMARES_AUR_COMMIT" "$B/aur-calamares"
echo "  --- calamares @ $CALAMARES_AUR_COMMIT (review) ---"
grep -E '^[[:space:]]*(pkgver|pkgrel|depends|makedepends) ' "$B/aur-calamares/.SRCINFO" 2>/dev/null | sed 's/^[[:space:]]*/    /' || true
echo "  --- end ---"
# preflight: every declared dependency must come from core/extra (archive snapshot) or from AUR_EXTRA
if [ -f "$B/aur-calamares/.SRCINFO" ]; then
  missing=()
  while IFS= read -r d; do
    d=${d%%[<>=]*}; [ -n "$d" ] || continue
    case " $PROVIDED " in *" $d "*) continue ;; esac
    $PAC -Sp --noconfirm "$d" >/dev/null 2>&1 || missing+=("$d")
  done < <(sed -n -E 's/^[[:space:]]*(make)?depends(_x86_64)? = ([^ ]+).*/\3/p' "$B/aur-calamares/.SRCINFO" | sort -u)
  if [ "${#missing[@]}" -gt 0 ]; then
    echo "ERROR: calamares@${CALAMARES_AUR_COMMIT:0:12} depends on packages that are not in core/extra at $ARCHIVE_DATE: ${missing[*]}" >&2
    echo "       Add each one to AUR_EXTRA in pkg/pin.env as name:<reviewed 40-hex AUR commit>, e.g. AUR_EXTRA=\"ckbcomp:<sha>\"," >&2
    echo "       or move ARCHIVE_DATE. (Look up a pin with: git ls-remote https://aur.archlinux.org/<name>.git HEAD)" >&2
    exit 1
  fi
fi
build_pkg "$B/aur-calamares"   # no -I: calamares needs nothing from the other AUR packages (brave-bin would only bloat its chroot)
unset GNUPGHOME      # not needed by mkarchiso; keep the repo-signing homedir out of its environment

# --- kernel: linux-zen ----------------------------------------------------------------------------------------
# linux-zen comes prebuilt from the pinned snapshot (no compile). releng is written for `linux`, so its boot menus (and, in some archiso
# versions, a mkinitcpio preset) name vmlinuz-linux / initramfs-linux.img. This renames every reference to the zen files, writes the
# archiso preset if releng has none, and fails loudly (instead of producing an unbootable ISO) if anything still points at `linux`.
use_zen_kernel() {
  local prof=$1 pdir=$1/airootfs/etc/mkinitcpio.d d cfg
  mkdir -p "$pdir"
  if [ -f "$pdir/linux.preset" ]; then
    sed 's/vmlinuz-linux\b/vmlinuz-linux-zen/g; s/initramfs-linux\b/initramfs-linux-zen/g' "$pdir/linux.preset" > "$pdir/linux-zen.preset"
    rm -f "$pdir/linux.preset"
  else
    echo "  (releng has no airootfs linux.preset: writing the archiso linux-zen preset)"
    cfg=/etc/mkinitcpio.conf
    [ -f "$prof/airootfs/etc/mkinitcpio.conf.d/archiso.conf" ] && cfg=/etc/mkinitcpio.conf.d/archiso.conf
    printf '%s\n' "# mkinitcpio preset for linux-zen on the live ISO (written by scripts/build.sh)" \
      "PRESETS=('archiso')" "ALL_kver='/boot/vmlinuz-linux-zen'" "archiso_config='$cfg'" \
      "archiso_image='/boot/initramfs-linux-zen.img'" > "$pdir/linux-zen.preset"
  fi
  grep -q 'vmlinuz-linux-zen' "$pdir/linux-zen.preset" || die "ISO mkinitcpio preset for linux-zen is wrong: $(cat "$pdir/linux-zen.preset" 2>/dev/null)"
  for d in syslinux efiboot grub; do
    [ -d "$prof/$d" ] || continue
    grep -rIl 'vmlinuz-linux\|initramfs-linux' "$prof/$d" 2>/dev/null \
      | xargs -r sed -i 's/vmlinuz-linux\([^-]\|$\)/vmlinuz-linux-zen\1/g; s/initramfs-linux\([^-]\|$\)/initramfs-linux-zen\1/g' || true
  done
  if grep -rInE 'vmlinuz-linux([^-]|$)|initramfs-linux([^-]|$)' "$prof/syslinux" "$prof/efiboot" "$prof/grub" "$pdir" 2>/dev/null; then
    die "a boot entry or preset still names vmlinuz-linux/initramfs-linux (the ISO ships linux-zen)"
  fi
  if ! grep -qx linux-zen "$prof/packages.x86_64" || grep -qx linux "$prof/packages.x86_64"; then
    die "packages.x86_64 must ship linux-zen and not linux"
  fi
}

echo "==> 5/6 assemble archiso profile"
rm -rf "$PROFILE"; cp -r /usr/share/archiso/configs/releng "$PROFILE"
rm -rf "$PROFILE/airootfs/etc/systemd/system" "$PROFILE/airootfs/etc/motd" "$PROFILE/airootfs/root/.automated_script.sh" "$PROFILE/airootfs/root/.zlogin" "$PROFILE/airootfs/etc/ssh" "$PROFILE/airootfs/etc/xdg/reflector"
cp iso/packages.x86_64 iso/profiledef.sh "$PROFILE/"; cp "$B/pacman.conf" "$PROFILE/pacman.conf"
for n in $AUR_EXTRA_NAMES; do grep -qx "$n" "$PROFILE/packages.x86_64" || echo "$n" >> "$PROFILE/packages.x86_64"; done
cp -r iso/airootfs/. "$PROFILE/airootfs/"
use_zen_kernel "$PROFILE"
A=$PROFILE/airootfs
# single source of truth for the live session's greetd config (installed.toml replaces it during install)
install -Dm644 config/etc/greetd/live.toml "$A/etc/greetd/config.toml"
grep -q '^\[initial_session\]' "$A/etc/greetd/config.toml" || die "live greetd config lost its [initial_session] (live autologin)"
# boot-hang guard (Plymouth <-> greetd ordering + plymouth-quit-wait timeout): same single-source drop-ins the ralie-desktop package ships;
# the /etc copy (same file name = it wins over /usr/lib) keeps the live image correct even if the repo package is stale
install -Dm644 config/etc/greetd-plymouth.conf "$A/etc/systemd/system/greetd.service.d/ralie.conf"
install -Dm644 config/etc/plymouth-quit-wait.conf "$A/etc/systemd/system/plymouth-quit-wait.service.d/ralie.conf"
sed -i "s|@RALIE_URL@|$RALIE_URL|g" "$A/etc/os-release"
# live user
echo 'ralie:x:1000:1000::/home/ralie:/bin/bash' >> "$A/etc/passwd"
echo 'ralie:x:1000:' >> "$A/etc/group"; echo 'ralie::14871::::::' >> "$A/etc/shadow"
echo 'ralie:!::' >> "$A/etc/gshadow"
awk -F: -v OFS=: 'BEGIN{n=split("wheel video audio input lp storage network",g," ");for(i=1;i<=n;i++)w[g[i]]=1} ($1 in w){$4=($4==""?"ralie":$4",ralie")} {print}' "$A/etc/group" > "$A/etc/group.new" && mv "$A/etc/group.new" "$A/etc/group"
# live home = exactly what /etc/skel gets on an installed system (same script the ralie-desktop package runs), so upstream Caelestia
# starts on the live ISO with the locked Ralie scheme, the pre-set wallpaper and shell.json. mkarchiso copies this overlay BEFORE pacstrap,
# so /etc/skel cannot simply be copied here.
python3 tools/build-assets.py "$B/assets" >/dev/null || die "asset generation failed"
bash tools/install-skel.sh "$A/home/ralie" "$B/assets" || die "live home: tools/install-skel.sh failed"
# live-only shell.json tweaks: installer first in the launcher favourites, no idle auto-lock (the live user has no password)
python3 - "$A/home/ralie/.config/caelestia/shell.json" <<'PYEOF' || die "live shell.json patch failed"
import json, sys
p = sys.argv[1]; c = json.load(open(p))
c.setdefault("launcher", {})["favouriteApps"] = ["ralie-install"] + [a for a in c["launcher"].get("favouriteApps", []) if a != "ralie-install"]
c.setdefault("general", {}).setdefault("idle", {})["timeouts"] = [{"timeout": 600, "idleAction": "dpms off", "returnAction": "dpms on"}]
c["general"]["idle"]["lockBeforeSleep"] = False
open(p, "w").write(json.dumps(c, indent=4) + "\n")
PYEOF
grep -q 'exec-once = ralie-shell-guard' config/hypr/hyprland.conf && [ -x bin/ralie-shell-guard ] || die "config/hypr/hyprland.conf does not start the Caelestia shell"
[ -s "$A/home/ralie/.local/state/caelestia/scheme.json" ] && [ -s "$A/home/ralie/.local/state/caelestia/wallpaper/path.txt" ] || die "live home lacks the seeded Caelestia state"
# lock screen = Caelestia's (its own PAM stack in /etc/xdg/quickshell/caelestia/assets/pam.d, nullok upstream): nothing to patch for the live user
chown -R 1000:1000 "$A/home/ralie"     # live user must be able to write ~/.config (mkarchiso keeps numeric owners)
# services: system + user (symlinks resolve once packages are installed)
S=$A/etc/systemd/system; mkdir -p "$S/multi-user.target.wants" "$S/sockets.target.wants" "$A/etc/systemd/user/sockets.target.wants" "$A/etc/systemd/user/default.target.wants"
# stripped base: no bluetooth (bluez installed, user can enable it), no cups, avahi/ModemManager masked (also inherited by installs,
# Calamares unpacks this tree). Keep in sync with calamares/modules/services-systemd.conf and docs/RAM.md.
for u in NetworkManager earlyoom ralie-power nftables; do ln -sf "/usr/lib/systemd/system/$u.service" "$S/multi-user.target.wants/$u.service"; done
# DNS: releng ships /etc/resolv.conf -> ../run/systemd/resolve/stub-resolv.conf, but the line above that wipes releng's etc/systemd/system also drops its
# systemd-resolved enablement, so that symlink dangles (Brave: ERR_NAME_NOT_RESOLVED). Drop the symlink, mask resolved, and let NetworkManager own a plain
# /etc/resolv.conf (iso/airootfs/etc/NetworkManager/conf.d/dns.conf: dns=default). Calamares unpacks this image, so the installed system inherits it.
rm -f "$A/etc/resolv.conf"; ln -sf /dev/null "$S/systemd-resolved.service"
mkdir -p "$A/etc/NetworkManager/conf.d"; printf '# Ralie OS: NetworkManager writes /etc/resolv.conf itself (plain file). systemd-resolved is masked, so no stub-resolv.conf symlink is needed.\n[main]\ndns=default\n' > "$A/etc/NetworkManager/conf.d/dns.conf"
[ ! -L "$A/etc/resolv.conf" ] || die "/etc/resolv.conf is still a symlink in the image"
grep -qx 'dns=default' "$A/etc/NetworkManager/conf.d/dns.conf" || die "NetworkManager dns.conf missing"
[ "$(readlink "$S/systemd-resolved.service")" = /dev/null ] || die "systemd-resolved is not masked"
[ -L "$S/multi-user.target.wants/NetworkManager.service" ] || die "NetworkManager.service is not enabled"
ln -sf /etc/systemd/system/pacman-init.service "$S/multi-user.target.wants/pacman-init.service"   # keyring init on live boot (unit shipped in iso/airootfs)
for u in avahi-daemon.service avahi-daemon.socket ModemManager.service NetworkManager-wait-online.service cups.service cups.socket cups.path; do ln -sf /dev/null "$S/$u"; done
for u in bluetooth cups; do [ ! -e "$S/multi-user.target.wants/$u.service" ] && [ ! -e "$S/sockets.target.wants/$u.socket" ] || die "$u is enabled in the live image"; done
ln -sfn /usr/lib/systemd/system/graphical.target "$S/default.target"; ln -sfn /usr/lib/systemd/system/greetd.service "$S/display-manager.service"
# boot must reach graphical.target through greetd, and greetd must never wait for plymouth-quit-wait (that was the "no limit" hang)
[ "$(readlink "$S/default.target")" = /usr/lib/systemd/system/graphical.target ] || die "default.target is not graphical.target"
[ "$(readlink "$S/display-manager.service")" = /usr/lib/systemd/system/greetd.service ] || die "display-manager.service does not point at greetd.service"
g=$S/greetd.service.d/ralie.conf; q=$S/plymouth-quit-wait.service.d/ralie.conf
grep -q '^Before=plymouth-quit-wait.service' "$g" && grep -q '^Conflicts=getty@tty1.service plymouth-quit-wait.service' "$g" \
  && grep -q '^ExecStartPre=-/usr/bin/plymouth quit --retain-splash' "$g" || die "greetd drop-in lost its Plymouth ordering"
grep -E '^After=.*plymouth-quit' "$g" && die "greetd drop-in orders greetd after plymouth-quit*: boot deadlock"
grep -q '^JobTimeoutSec=10s' "$q" || die "plymouth-quit-wait.service has no fail-safe JobTimeoutSec"
for s in pipewire pipewire-pulse; do ln -sf "/usr/lib/systemd/user/$s.socket" "$A/etc/systemd/user/sockets.target.wants/$s.socket"; done
ln -sf /usr/lib/systemd/user/wireplumber.service "$A/etc/systemd/user/default.target.wants/wireplumber.service"
# boot entries: branding, RAM-light live overlay, quiet
# boot menus (syslinux, systemd-boot, grub): no Arch name or logo anywhere. releng also has "MENU TITLE Arch Linux" in files that do not say
# "install medium", and a splash.png carrying the Arch logo: rename every boot-menu text file, swap the splash for the flat navy one.
cp "$B/assets/syslinux/splash.png" "$PROFILE/syslinux/splash.png"
boot_dirs=(); for d in syslinux efiboot grub; do [ -d "$PROFILE/$d" ] && boot_dirs+=("$PROFILE/$d"); done
grep -rIl 'Arch Linux' "${boot_dirs[@]}" 2>/dev/null | xargs -r sed -i 's/Arch Linux install medium/Ralie OS (Try or Install)/g; s/Arch Linux/Ralie OS/g'
# UEFI live menu (systemd-boot): short timeout, mode picked by the firmware, no cmdline editing, newest archiso entry is the default
[ -d "$PROFILE/efiboot/loader" ] && printf 'timeout 5\ndefault 01-archiso-*.conf\nconsole-mode auto\neditor no\n' > "$PROFILE/efiboot/loader/loader.conf"
# quiet, Plymouth splash, no cursor blink, no udev/kernel chatter
KP='cow_spacesize=1G quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0 systemd.show_status=false rd.systemd.show_status=false'
sed -i "s|^\(APPEND .*archisobasedir=[^ ]*\)|\1 $KP|" "$PROFILE"/syslinux/*.cfg
sed -i "s|^\(options .*archisobasedir=[^ ]*\)|\1 $KP|" "$PROFILE"/efiboot/loader/entries/*.conf
[ -d "$PROFILE/grub" ] && for f in "$PROFILE"/grub/*.cfg; do sed -i "s|^\([[:space:]]*linux .*archisobasedir=[^ ]*\)|\1 $KP|" "$f"; done
if grep -rIiq 'arch linux' "${boot_dirs[@]}"; then grep -rIin 'arch linux' "${boot_dirs[@]}" >&2; die "Arch Linux text left in the boot menus"; fi
cmp -s "$B/assets/syslinux/splash.png" "$PROFILE/syslinux/splash.png" || die "syslinux splash.png is not the Ralie one"
grep -q 'quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0 systemd.show_status=false rd.systemd.show_status=false' "$PROFILE"/syslinux/archiso_sys-linux.cfg "$PROFILE"/efiboot/loader/entries/01-archiso-linux.conf 2>/dev/null \
  || echo "  (note: could not confirm the boot parameters in the releng entry files: check the generated menus)" >&2

echo "==> 6/6 mkarchiso"
# mkarchiso downloads ~300 packages from archive.archlinux.org, which can stall a CI runner for a moment. Packages already fetched stay in
# pacman's cache, so a retry only downloads what is missing. Work dir is wiped between attempts (mkarchiso refuses a half-built one).
built=0
for try in 1 2 3 4; do
  if mkarchiso -v -w "$B/work" -o "$OUT" "$PROFILE"; then built=1; break; fi
  echo "   mkarchiso failed (attempt $try/4), probably a slow/throttled archive.archlinux.org; retrying in 30 s"
  rm -rf "$B/work"; sleep 30
done
[ "$built" = 1 ] || die "mkarchiso failed 4 times (see the log above; if it is only download errors, re-run the workflow later)"
iso=$(ls -t "$OUT"/*.iso | head -n1)
# the installer unpacks this exact file: prove it is on the medium
listing=$(bsdtar -tf "$iso" 2>/dev/null) || listing=""
if [ -n "$listing" ]; then
  printf '%s\n' "$listing" | grep -Eq "^(\./)?$inst_dir/x86_64/airootfs\.sfs\$" \
    || die "$iso has no $inst_dir/x86_64/airootfs.sfs: Calamares unpackfs ($sfs_path) would fail"
  echo "  ISO contains $inst_dir/x86_64/airootfs.sfs (matches calamares unpackfs.conf)"
else
  echo "  (could not list the ISO with bsdtar: skipped the airootfs.sfs path check)"
fi
ls -lh "$OUT"/*.iso
