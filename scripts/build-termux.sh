#!/data/data/com.termux/files/usr/bin/env bash
# Termux cannot run mkarchiso itself (no privileged mounts/chroot, aarch64 CPU, no Docker without root), so Termux is the REMOTE CONTROL:
#   ./scripts/build-termux.sh ssh user@host     -> rsync tree to a Linux box with Docker/Podman, build there, pull the ISO back
#   ./scripts/build-termux.sh github            -> dispatch the GitHub Actions workflow (needs `pkg install gh`, `gh auth login`), download the ISO
set -euo pipefail
cd "$(dirname "$0")/.."
case ${1:-} in
ssh)
  host=${2:?user@host}; dir=${3:-aether-os-build}
  pkg list-installed 2>/dev/null | grep -q '^rsync' || pkg install -y rsync openssh
  rsync -az --delete --exclude build --exclude out --exclude .git ./ "$host:$dir/"
  ssh -t "$host" "cd $dir && AETHER_URL='${AETHER_URL:-}' CALAMARES_AUR_COMMIT='${CALAMARES_AUR_COMMIT:-}' ./scripts/build-container.sh"
  mkdir -p out; rsync -avP "$host:$dir/out/" out/ ;;
github)
  command -v gh >/dev/null || pkg install -y gh
  gh workflow run build-iso.yml -f calamares_commit="${CALAMARES_AUR_COMMIT:-}" -f aether_url="${AETHER_URL:-}"
  sleep 8; id=$(gh run list --workflow build-iso.yml --limit 1 --json databaseId -q '.[0].databaseId')
  gh run watch "$id" --exit-status; mkdir -p out; gh run download "$id" -D out ;;
*) echo "usage: $0 ssh user@host [dir] | github" >&2; exit 2 ;;
esac
