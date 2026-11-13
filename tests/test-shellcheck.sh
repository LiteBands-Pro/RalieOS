#!/usr/bin/env bash
# Runs the shell linter over every shell script (skipped with a loud notice when it is not installed: CI should install it).
cd "$(dirname "$0")/.." || exit 1
command -v shellcheck >/dev/null || { echo "SKIP: shellcheck not installed (install it; this gate is NOT passing, only skipped)"; exit 0; }
files=$(for f in bin/* lib/* scripts/*.sh tools/*.sh tests/*.sh iso/profiledef.sh; do head -1 "$f" | grep -qE 'sh$|bash$' && echo "$f"; done)
# shellcheck disable=SC2086
shellcheck -x -S warning $files
