#!/usr/bin/env bash
# shellcheck disable=SC2054  # commas are QEMU option syntax, not array separators
# Boot the ISO in QEMU. usage: test-qemu.sh [uefi|bios] [path.iso]   (virtio-gpu + 3D for Hyprland)
set -euo pipefail
mode=${1:-uefi}; iso=${2:-$(ls -t "$(dirname "$0")"/../out/aether-*.iso | head -1)}
args=(-enable-kvm -cpu host -smp 4 -m 2G -boot d -cdrom "$iso" -device virtio-vga-gl -display gtk,gl=on
      -device qemu-xhci -device usb-tablet -audiodev pipewire,id=a -device intel-hda -device hda-duplex,audiodev=a
      -nic user,model=virtio-net-pci)
if [ "$mode" = uefi ]; then
  code=$(ls /usr/share/edk2/x64/OVMF_CODE.4m.fd /usr/share/OVMF/OVMF_CODE.fd 2>/dev/null | head -1)
  args+=(-drive if=pflash,format=raw,readonly=on,file="$code")
fi
[ -f /tmp/aether-test.qcow2 ] || qemu-img create -f qcow2 /tmp/aether-test.qcow2 30G
args+=(-drive file=/tmp/aether-test.qcow2,if=virtio)
exec qemu-system-x86_64 "${args[@]}"
