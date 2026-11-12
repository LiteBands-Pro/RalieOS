#!/usr/bin/env bash
# Download + validate the wallpaper photos (Wikimedia Commons, public domain / CC0 only).
# Needs: python3, ImageMagick (convert or magick), network. Re-runnable; pinned by wallpapers/wallpapers.lock.
#   tools/fetch-wallpapers.sh            fetch/validate everything
#   tools/fetch-wallpapers.sh --verify   check files against the lock
# If downloads fail: drop 3840x2160+ JPEGs into wallpapers/ (names in wallpapers/list.tsv, or add rows to wallpapers/manual.tsv).
set -euo pipefail
cd "$(dirname "$0")/.."
command -v python3 >/dev/null || { echo "python3 missing"; exit 1; }
command -v magick >/dev/null || command -v convert >/dev/null || { echo "install imagemagick"; exit 1; }
exec python3 tools/fetch_wallpapers.py "$@"
