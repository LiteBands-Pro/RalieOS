#!/bin/bash
# Usage: ~/vm.sh          (BIOS boot, safest)
#        ~/vm.sh uefi     (UEFI boot, if BIOS stays black)
#        ~/vm.sh stop
MODE=${1:-bios}

pkill -f qemu-system 2>/dev/null; pkill -f websockify 2>/dev/null
sudo fuser -k 5901/tcp 6080/tcp 2>/dev/null
[ "$MODE" = "stop" ] && { echo "Stopped."; exit 0; }
sleep 1

# Install anything missing
for p in qemu-system-x86 novnc websockify ovmf; do
  dpkg -s $p >/dev/null 2>&1 || NEED="$NEED $p"
done
[ -n "$NEED" ] && { sudo apt-get update -qq; sudo apt-get install -y $NEED; }

cd /workspaces/AetherOS || exit 1
ISO=$(ls iso-out/aether-2026.11*.iso 2>/dev/null | tail -1)
[ -z "$ISO" ] && { echo "ISO not found in iso-out/"; ls iso-out; exit 1; }

# RAM: ~60% of total, between 2G and 8G
MEM=$(free -g | awk '/Mem:/{m=int($2*0.6); if(m>8)m=8; if(m<2)m=2; print m}')G
CPUS=$(nproc)

# KVM or slow fallback
if [ -w /dev/kvm ]; then
  ACC="-enable-kvm -cpu host"; echo "KVM: yes"
else
  ACC="-cpu max"; echo "KVM: NO (slow, wait 5-10 min for boot)"
fi

# UEFI option
BIOS=""
if [ "$MODE" = "uefi" ]; then
  F=$(ls /usr/share/ovmf/OVMF.fd /usr/share/qemu/OVMF.fd /usr/share/OVMF/OVMF_CODE*.fd 2>/dev/null | head -1)
  [ -n "$F" ] && BIOS="-bios $F" || echo "No OVMF file found"
fi

echo "RAM: $MEM  CPUs: $CPUS  Mode: $MODE"

setsid nohup qemu-system-x86_64 $ACC $BIOS -m $MEM -smp $CPUS \
  -cdrom "$ISO" -boot d \
  -vga std -device qemu-xhci -device usb-tablet \
  -audio none -display none -vnc 127.0.0.1:1 \
  > /tmp/qemu.log 2>&1 &
sleep 3
pgrep -f qemu-system >/dev/null || { echo "QEMU DIED:"; cat /tmp/qemu.log; exit 1; }

setsid nohup websockify --web /usr/share/novnc 6080 127.0.0.1:5901 > /tmp/ws.log 2>&1 &
sleep 2
gh codespace ports visibility 6080:public -c "$CODESPACE_NAME" 2>/dev/null

ss -tlnp | grep -E '5901|6080'
echo
echo "Open in Brave:"
echo "https://${CODESPACE_NAME}-6080.app.github.dev/vnc.html?autoconnect=1&resize=scale"
