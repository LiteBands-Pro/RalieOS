#!/usr/bin/env bash
# shellcheck on every shell script (skipped with a loud notice when shellcheck is not installed: CI should install it).
cd "$(dirname "$0")/.."
command -v shellcheck >/dev/null || { echo "SKIP: shellcheck not installed (install it; this gate is NOT passing, only skipped)"; exit 0; }
files=$(for f in bin/* lib/* scripts/*.sh tools/*.sh tests/*.sh iso/profiledef.sh; do head -1 "$f" | grep -qE 'sh$|bash$' && echo "$f"; done)
# shellcheck disable=SC2086
shellcheck -x -S warning $files
