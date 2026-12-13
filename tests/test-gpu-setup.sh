#!/usr/bin/env bash
# ralie-gpu-setup: PCI vendor -> package list (fake /sys/bus/pci), per task spec.
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
dev() { mkdir -p "$t/pci/$1"; echo "$2" > "$t/pci/$1/class"; echo "$3" > "$t/pci/$1/vendor"; }
out() { RALIE_PCI=$t/pci RALIE_DRY_RUN=1 bash lib/ralie-gpu-setup; }
want() { for p in $2; do out | grep -qw -- "$p" || { echo "FAIL $1 lacks $p"; fail=1; return; }; done; echo "ok   $1"; }
dev 0000:00:02.0 0x030000 0x8086; dev 0000:00:1f.3 0x040300 0x10de     # intel GPU + an NVIDIA *audio* device (not a GPU)
want "Intel" "mesa lib32-mesa vulkan-intel lib32-vulkan-intel intel-media-driver libva-intel-driver"
out | grep -q nvidia && { echo "FAIL non-display NVIDIA device pulled the driver"; fail=1; } || echo "ok   audio function is ignored"
rm -rf "$t/pci"; dev 0000:03:00.0 0x030000 0x1002
want "AMD" "mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon libva-mesa-driver lib32-libva-mesa-driver"
rm -rf "$t/pci"; dev 0000:01:00.0 0x030200 0x10de
want "NVIDIA" "nvidia-dkms nvidia-utils lib32-nvidia-utils nvidia-settings"; out | grep -q 'nvidia_drm.modeset=1 nvidia_drm.fbdev=1' && echo "ok   NVIDIA cmdline" || { echo "FAIL NVIDIA cmdline"; fail=1; }
exit $fail
