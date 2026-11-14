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
# dies with "Failed to allocate scope: Launch helper exited ..." / "Parent died too early". Skip machine registration + scope allocation.
if [ -x /usr/bin/systemd-nspawn ]; then
  printf '#!/bin/sh\nexec /usr/bin/systemd-nspawn --register=no --keep-unit "$@"\n' > /usr/local/bin/systemd-nspawn
  chmod +x /usr/local/bin/systemd-nspawn
fi
./scripts/build.sh
cp -v out/*.iso /out/
( cd /out && sha256sum ./*.iso > SHA256SUMS )
echo "ISO + SHA256SUMS in /out. The repo signing key stays in the cache volume (aether-cache)."
