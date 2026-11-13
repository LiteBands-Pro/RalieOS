#!/usr/bin/env bash
# Download + validate the wallpaper photos (Wikimedia Commons, public domain / CC0 only).
# Needs: python3; ImageMagick (convert or magick) to convert real photos; network. Re-runnable; pinned by wallpapers/wallpapers.lock.
#   bash tools/fetch-wallpapers.sh                fetch/validate everything
#   bash tools/fetch-wallpapers.sh --verify       check files against the lock
#   bash tools/fetch-wallpapers.sh --offline      no network: generate the deterministic placeholder set
# Offline, rate-limited or without ImageMagick the missing slugs of wallpapers/list.tsv are generated (see tools/fetch_wallpapers.py);
# AETHER_WALLPAPER_FALLBACK=never restores the strict behaviour. Always run as `bash tools/fetch-wallpapers.sh` (no +x needed).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
command -v python3 >/dev/null || { echo "python3 missing (pacman -S python)"; exit 1; }
command -v magick >/dev/null || command -v convert >/dev/null || echo "note: ImageMagick missing: real photos cannot be converted (pacman -S imagemagick); placeholders will be generated" >&2
exec python3 tools/fetch_wallpapers.py "$@"
