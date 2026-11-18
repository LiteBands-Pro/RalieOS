#!/usr/bin/env bash
# Build the ISO on ANY Linux distro (or macOS) with Docker or Podman. Also what the Windows wrapper and CI call.
#   ./scripts/build-container.sh            -> ./out/*.iso
# Env passthrough: AETHER_URL AETHER_REPO_URL CALAMARES_AUR_COMMIT AETHER_ARCHIVE_DATE=YYYY/MM/DD ; ENGINE=docker|podman ; PLATFORM=linux/amd64
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -z "${ENGINE:-}" ]; then   # (a && b || c && d) printed BOTH names when docker exists -> "docker\npodman": command not found
  if command -v docker >/dev/null; then ENGINE=docker; elif command -v podman >/dev/null; then ENGINE=podman; else ENGINE=; fi
fi
[ -n "$ENGINE" ] || { echo "Install Docker or Podman first."; exit 1; }
PLATFORM=${PLATFORM:-linux/amd64}      # on ARM hosts (Apple Silicon, Pi) this runs under qemu emulation: works, but expect 5-10x slower
IMG=aether-builder
"$ENGINE" build --platform "$PLATFORM" -t "$IMG" -f docker/Dockerfile docker
mkdir -p out
env_args=(); for v in AETHER_URL AETHER_REPO_URL CALAMARES_AUR_COMMIT AETHER_ARCHIVE_DATE; do [ -n "${!v:-}" ] && env_args+=(-e "$v=${!v}"); done
# --privileged: mkarchroot/makechrootpkg/mkarchiso need mount namespaces and loop-free but privileged chroot setup.
"$ENGINE" run --rm --privileged --dns 1.1.1.1 --dns 8.8.8.8 --platform "$PLATFORM" ${env_args[@]+"${env_args[@]}"} \
  -v "$PWD":/src:ro -v "$PWD/out":/out -v aether-cache:/cache \
  "$IMG" /src/scripts/container-entrypoint.sh
[ "$(id -u)" = 0 ] || { [ "$ENGINE" = docker ] && docker run --rm -v "$PWD/out":/out "$IMG" chown -R "$(id -u):$(id -g)" /out || true; }
ls -lh out/*.iso
