#!/usr/bin/env bash
# release-assets.sh <out-dir>  - turn the built ISO into GitHub Release assets.
#   out/release/            the files to upload: the ISO (or ISO parts when it is over GitHub's 2 GiB per-file limit) + SHA256SUMS
#   out/release-notes.md    the release description (how to verify / join / test)
# env: RALIE_MAX_ASSET (bytes, default 2000000000)   RALIE_CHUNK (split size, default 1900M)   RELEASE_TAG (shown in the notes)
set -euo pipefail
out=${1:-out}; max=${RALIE_MAX_ASSET:-2000000000}; chunk=${RALIE_CHUNK:-1900M}; tag=${RELEASE_TAG:-}
iso=$(ls -t "$out"/ralie-*.iso 2>/dev/null | head -n1 || true)
[ -n "$iso" ] && [ -s "$iso" ] || { echo "release-assets: no ISO in $out" >&2; exit 1; }
name=$(basename "$iso"); size=$(stat -c %s "$iso"); rel=$out/release
rm -rf "$rel"; mkdir -p "$rel"

sum=$(sha256sum "$iso" | cut -d' ' -f1); echo "$sum  $name" > "$rel/SHA256SUMS"
if [ "$size" -le "$max" ]; then
  ln "$iso" "$rel/$name" 2>/dev/null || cp "$iso" "$rel/$name"; parts=0
else
  split -b "$chunk" -d -a 2 "$iso" "$rel/$name.part"
  ( cd "$rel" && sha256sum "$name".part* >> SHA256SUMS )
  parts=$(ls "$rel/$name".part* | wc -l)
fi
mib=$(( size / 1048576 ))

{
  echo "# Ralie OS ${tag}"
  echo
  echo "Live + installer ISO (\`$name\`, ${mib} MiB). Boot it in a VM or from a USB stick, try it, then run **Install Ralie OS**."
  echo
  echo "> Test build: the live session boots; full installs are still being verified. Please report what you see."
  echo
  if [ "$parts" -gt 0 ]; then
    echo "## Download (split in $parts parts: GitHub limits files to 2 GiB)"
    echo '```bash'
    echo "cat $name.part* > $name"
    echo "sha256sum -c --ignore-missing SHA256SUMS"
    echo '```'
    echo "(Windows PowerShell: \`cmd /c copy /b $name.part* $name\`, then \`Get-FileHash $name\`.)"
  else
    echo "## Verify"
    echo '```bash'
    echo "sha256sum -c SHA256SUMS"
    echo '```'
  fi
  echo
  echo "SHA-256 of the ISO: \`$sum\`"
  echo
  echo "## Try it in QEMU"
  echo '```bash'
  echo "scripts/test-qemu.sh uefi $name      # Linux (creates a 30 GB virtual disk for the install)"
  echo '```'
  echo "Windows: \`powershell -ExecutionPolicy Bypass -File scripts\\build-windows.ps1 -SkipBuild -Iso $name\`"
} > "$out/release-notes.md"

echo "release assets in $rel:"; ls -l "$rel"
