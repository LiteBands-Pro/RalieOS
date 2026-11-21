#!/usr/bin/env bash
# shellcheck disable=SC2054  # commas are QEMU option syntax, not array separators
# Boot the ISO in QEMU (virtio-gpu + 3D for Hyprland).
#   usage: test-qemu.sh [uefi|bios] [path.iso | none]      ("none" boots the installed disk only)
#   env:   AETHER_DISK=<path>  virtual disk (default: ./aether-disk.qcow2, 30 GB, created on first run)
#          AETHER_NOGL=1       no OpenGL: -vga virtio -display gtk (use if GL/DMABUF errors or corruption appear)
# The virtual disk is REQUIRED for real testing: without it the live system only has the ~1 GB RAM cowspace overlay and package/Flatpak installs
# fail with "Not enough disk space", and there is nothing to install Aether OS onto.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
mode=${1:-uefi}; iso=${2:-$(ls -t "$here"/out/aether-*.iso 2>/dev/null | head -1 || true)}
disk=${AETHER_DISK:-$here/aether-disk.qcow2}
command -v qemu-system-x86_64 >/dev/null || { echo "qemu-system-x86_64 not found (Fedora: dnf install qemu-system-x86 qemu-img edk2-ovmf; Arch: pacman -S qemu-full edk2-ovmf)" >&2; exit 1; }

[ -f "$disk" ] || { echo "==> creating 30 GB dynamic disk $disk"; qemu-img create -f qcow2 "$disk" 30G; }

# acceleration: KVM when /dev/kvm is usable, otherwise slow-but-working TCG
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then accel=(-enable-kvm -cpu host); else
  echo "==> /dev/kvm not usable: falling back to software emulation (slow). Fix: add yourself to the kvm group, enable virtualization in the BIOS." >&2
  accel=(-accel tcg,thread=multi -cpu qemu64); fi

# display: virtio-gpu with GL on Linux hosts; AETHER_NOGL=1 for a plain virtio VGA
if [ "${AETHER_NOGL:-0}" = 1 ]; then gpu=(-vga virtio -display gtk); else gpu=(-device virtio-vga-gl -display gtk,gl=on); fi

audio=(-audiodev none,id=a)
[ -S "${XDG_RUNTIME_DIR:-/nonexistent}/pipewire-0" ] && audio=(-audiodev pipewire,id=a)

args=("${accel[@]}" -smp 4 -m 4G "${gpu[@]}"
      -device qemu-xhci -device usb-tablet "${audio[@]}" -device intel-hda -device hda-duplex,audiodev=a
      -nic user,model=virtio-net-pci
      -drive "file=$disk,if=virtio,format=qcow2")

if [ "$iso" != none ] && [ -n "$iso" ]; then
  [ -f "$iso" ] || { echo "ISO not found: $iso (build one first, or pass 'none' to boot the installed disk)" >&2; exit 1; }
  args+=(-boot order=dc -cdrom "$iso")
fi

if [ "$mode" = uefi ]; then
  code=""; vars=""
  for d in /usr/share/edk2/ovmf /usr/share/edk2/x64 /usr/share/OVMF /usr/share/edk2-ovmf/x64 /usr/share/qemu; do
    for f in OVMF_CODE.fd OVMF_CODE.4m.fd OVMF_CODE_4M.fd edk2-x86_64-code.fd; do [ -z "$code" ] && [ -f "$d/$f" ] && code=$d/$f; done
    for f in OVMF_VARS.fd OVMF_VARS.4m.fd OVMF_VARS_4M.fd; do [ -z "$vars" ] && [ -f "$d/$f" ] && vars=$d/$f; done
  done
  [ -n "$code" ] || { echo "OVMF firmware not found (install edk2-ovmf), or run: $0 bios" >&2; exit 1; }
  args+=(-drive "if=pflash,format=raw,readonly=on,file=$code")
  if [ -n "$vars" ]; then   # writable NVRAM copy, so the installed system's boot entry survives reboots
    nv=${disk%.qcow2}.OVMF_VARS.fd; [ -f "$nv" ] || cp "$vars" "$nv"
    args+=(-drive "if=pflash,format=raw,file=$nv")
  fi
fi
echo "==> qemu-system-x86_64 ${args[*]}"
exec qemu-system-x86_64 "${args[@]}"
