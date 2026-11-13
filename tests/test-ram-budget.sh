#!/usr/bin/env bash
# docs/RAM.md: rows must sum to the stated total, and the total must stay <= 350 MB (the project goal; the real limit is 500, see scripts/measure.sh).
set -u; cd "$(dirname "$0")/.." || exit 1
read -r sum tot < <(awk -F'|' '/^\| / && $3 ~ /^ *[0-9]+ *$/ {s+=$3} /\*\*Total\*\*/ {gsub(/[^0-9]/,"",$3); t=$3} END{print s, t}' docs/RAM.md)
[ "$sum" = "$tot" ] && [ "$tot" -le 350 ] && { echo "ok   RAM budget: rows=$sum total=$tot (<= 350)"; exit 0; }
echo "FAIL RAM budget: rows sum to $sum, stated total $tot, limit 350"; exit 1
