#!/usr/bin/env bash
# docs/RAM.md: rows must sum to the stated total, and the total must stay <= 1200 MB (upstream Caelestia + stripped base, 4-6 GB PCs;
# scripts/measure.sh checks the same limit on a running system).
set -u; cd "$(dirname "$0")/.." || exit 1
LIMIT=1200
read -r sum tot < <(awk -F'|' '/^\| / && $3 ~ /^ *[0-9]+ *$/ {s+=$3} /\*\*Total\*\*/ {gsub(/[^0-9]/,"",$3); t=$3} END{print s, t}' docs/RAM.md)
[ "$sum" = "$tot" ] && [ "$tot" -le "$LIMIT" ] && { echo "ok   RAM budget: rows=$sum total=$tot (<= $LIMIT)"; exit 0; }
echo "FAIL RAM budget: rows sum to $sum, stated total $tot, limit $LIMIT"; exit 1
