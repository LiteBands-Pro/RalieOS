#!/usr/bin/env bash
# Runs INSIDE the build container. /src = your tree (read-only), /cache = persistent volume, /out = where the ISO lands.
set -euo pipefail
W=/work/aether-os
rm -rf "$W"; mkdir -p "$W" /cache/build /out
# copy to the container's own filesystem: keeps permissions, symlinks and chown working even if /src is NTFS/macOS/virtiofs
tar -C /src --exclude=./build --exclude=./out --exclude=./.git -cf - . | tar -C "$W" -xf -
ln -s /cache/build "$W/build"
cd "$W"
# pacman-key/gpg need a sane tty-less environment
export GPG_TTY=; export LANG=C.UTF-8
# No systemd/dbus runs inside this container, so systemd-nspawn (used by mkarchroot/arch-nspawn/makechrootpkg via devtools)
# dies with "Failed to allocate scope: Launch helper exited ...". Skip machine registration + scope allocation.
# Replace the binary itself (not just a PATH shim) so sudo's secure_path or absolute paths cannot bypass it.
NSPAWN=$(command -v systemd-nspawn || true)
if [ -n "$NSPAWN" ] && [ ! -e "$NSPAWN.real" ]; then
  mv "$NSPAWN" "$NSPAWN.real"
  printf '#!/bin/sh\nexec %s.real --register=no --keep-unit "$@"\n' "$NSPAWN" > "$NSPAWN"
  chmod +x "$NSPAWN"
  echo "==> systemd-nspawn wrapped (--register=no --keep-unit): $NSPAWN"
fi
# nspawn needs (1) a host machine-id and (2) its propagate dir on a tmpfs: on Docker's overlay /run it refuses to clean up
# ("Failed to retrieve machine ID" / "Attempted to remove disk file system under /run/systemd/nspawn/propagate/... and we can't allow that").
[ -s /etc/machine-id ] || tr -d - < /proc/sys/kernel/random/uuid > /etc/machine-id
mkdir -p /run/systemd/nspawn
mountpoint -q /run/systemd/nspawn || mount -t tmpfs -o mode=755 tmpfs /run/systemd/nspawn
./scripts/build.sh
cp -v out/*.iso /out/
( cd /out && sha256sum ./*.iso > SHA256SUMS )
echo "ISO + SHA256SUMS in /out. The repo signing key stays in the cache volume (aether-cache)."
