#!/usr/bin/env bash
# GitHub Release pipeline guards: workflow wiring + scripts/release-assets.sh behaviour (single asset, 2 GiB split, join, checksums).
set -uo pipefail; cd "$(dirname "$0")/.." || exit 1; fail=0
chk() { local n=$1; shift; if bash -c "$*" >/dev/null 2>&1; then echo "  ok   $n"; else echo "  FAIL $n"; fail=1; fi; }
w=.github/workflows/build-iso.yml
chk "workflow: valid YAML"                                  "python3 -c 'import yaml;yaml.safe_load(open(\"$w\"))'"
chk "workflow: builds on v* tags and manual dispatch"        "grep -q 'tags: \[\"v\*\"\]' $w && grep -q workflow_dispatch $w"
chk "workflow: contents: write permission for releases"      "grep -q 'contents: write' $w"
chk "workflow: prepares assets with release-assets.sh"       "grep -q 'scripts/release-assets.sh' $w"
chk "workflow: publishes with gh release create/upload"      "grep -q 'gh release create' $w && grep -q 'gh release upload' $w"
chk "workflow: still uploads the ISO as an artifact"         "grep -q 'actions/upload-artifact' $w"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; mkdir -p "$t/out"; head -c 3000000 /dev/urandom > "$t/out/ralie-2026.01.01-x86_64.iso"
chk "small ISO: one asset + SHA256SUMS that verifies"        "bash scripts/release-assets.sh $t/out && [ -f $t/out/release/ralie-2026.01.01-x86_64.iso ] && cd $t/out/release && sha256sum -c SHA256SUMS"
chk "ISO over the limit: split into parts, none over it"     "RALIE_MAX_ASSET=1000000 RALIE_CHUNK=1M bash scripts/release-assets.sh $t/out && ls $t/out/release/*.part* | wc -l | grep -q '^3\$' && [ ! -e $t/out/release/ralie-2026.01.01-x86_64.iso ]"
chk "parts join back to the identical ISO (checksum verified)" "cd $t/out/release && cat ralie-2026.01.01-x86_64.iso.part* > ralie-2026.01.01-x86_64.iso && sha256sum -c --ignore-missing SHA256SUMS"
chk "no ISO -> script fails instead of publishing nothing"   "! bash scripts/release-assets.sh $t/empty"
[ "$fail" = 0 ] && echo "release guards ok" || { echo "release guards FAILED"; exit 1; }
