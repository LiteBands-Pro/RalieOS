#!/usr/bin/env bash
# Regression guards for the "kernel missing / truncated in /boot" installer + boot failures:
#   1) mkinitcpio: "Invalid option -k -- '/boot/vmlinuz-linux-zen' must be readable"   (kernel is on the archiso medium, not in airootfs.sfs)
#   2) GRUB:       "premature end of file /@/boot/vmlinuz-linux-zen"                    (sparse/truncated copy on Btrfs)
# Also: the QEMU launchers must attach a real qcow2 disk and pick safe accel/display flags.
set -uo pipefail; cd "$(dirname "$0")/.." || exit 1; fail=0
chk() { local n=$1; shift; if bash -c "$*" >/dev/null 2>&1; then echo "  ok   $n"; else echo "  FAIL $n"; fail=1; fi; }

echo "-- Calamares wiring"
chk "unpackfs.conf unpacks airootfs.sfs and documents the kernel step"   'grep -q "airootfs.sfs" calamares/modules/unpackfs.conf && grep -q "vmlinuz-linux-zen" calamares/modules/unpackfs.conf && grep -q "shellprocess@kernel" calamares/modules/unpackfs.conf'
chk "shellprocess-kernel runs outside the chroot with \${ROOT}"          'grep -q "^dontChroot: true" calamares/modules/shellprocess-kernel.conf && grep -q "ralie-kernel-copy \${ROOT}" calamares/modules/shellprocess-kernel.conf'
chk "settings.conf declares the kernel instance"                         'grep -q "id: kernel" calamares/settings.conf && grep -q "config: shellprocess-kernel.conf" calamares/settings.conf'
chk "sequence: unpackfs -> shellprocess@kernel -> ... -> grubcfg -> bootloader -> shellprocess@post" 'python3 - <<PY
import re,sys
s=open("calamares/settings.conf").read(); seq=s[s.index("  - exec:"):]
order=[m for m in re.findall(r"^\s+- ([a-z@]+)", seq, re.M)]
need=["unpackfs","shellprocess@kernel","grubcfg","bootloader","shellprocess@post"]
pos=[order.index(n) for n in need]
sys.exit(0 if pos==sorted(pos) and order.index("mount")<order.index("unpackfs") else 1)
PY'

echo "-- postinstall"
chk "postinstall copies/verifies the kernel before mkinitcpio -P"        'a=$(grep -n "ralie-kernel-copy /" lib/ralie-postinstall | head -1 | cut -d: -f1); b=$(grep -n "^mkinitcpio -P" lib/ralie-postinstall | cut -d: -f1); [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]'
chk "postinstall rejects a kernel under 5 MB"                            'grep -q "5000000" lib/ralie-postinstall'
chk "postinstall checks mkinitcpio exit + both images non-empty"         'grep -q "mkinitcpio failed" lib/ralie-postinstall && grep -q "initramfs-linux-zen-fallback.img" lib/ralie-postinstall && grep -q "is missing or empty after mkinitcpio" lib/ralie-postinstall'
chk "postinstall checks grub-mkconfig + Btrfs rootflags=subvol=@"        'grep -q "grub-mkconfig failed" lib/ralie-postinstall && grep -q "rootflags=subvol=@" lib/ralie-postinstall'
chk "kernel-copy: size floor, SHA-256, sync, plain cat copy"             'grep -q "min=5000000" lib/ralie-kernel-copy && grep -q sha256sum lib/ralie-kernel-copy && grep -q "sync" lib/ralie-kernel-copy && grep -q "cat \"\$src\"" lib/ralie-kernel-copy'

chk "kernel-copy marks /boot + kernel No_COW (uncompressed on Btrfs) and verifies it" 'grep -q "chattr +C" lib/ralie-kernel-copy && grep -q "drop_caches" lib/ralie-kernel-copy && grep -q "chattr +C /boot" lib/ralie-postinstall'

echo "-- ralie-kernel-copy behaviour (fake medium + fake target root)"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/mnt/arch/boot/x86_64" "$t/root/boot"
head -c 6000000 /dev/urandom > "$t/mnt/arch/boot/x86_64/vmlinuz-linux-zen"
chk "copies from the medium, byte-identical, mode 644"                   "RALIE_BOOTMNT=$t/mnt bash lib/ralie-kernel-copy $t/root && cmp $t/mnt/arch/boot/x86_64/vmlinuz-linux-zen $t/root/boot/vmlinuz-linux-zen && [ \$(stat -c %a $t/root/boot/vmlinuz-linux-zen) = 644 ] && [ ! -e $t/root/boot/vmlinuz-linux-zen.part ]"
# a sparse source (like squashfs) must come out as a fully allocated file
rm -rf "$t/mnt/arch/boot/x86_64/vmlinuz-linux-zen" "$t/root/boot/vmlinuz-linux-zen"; truncate -s 6000000 "$t/mnt/arch/boot/x86_64/vmlinuz-linux-zen"
chk "sparse source -> non-sparse, identical copy"                        "RALIE_BOOTMNT=$t/mnt bash lib/ralie-kernel-copy $t/root && cmp $t/mnt/arch/boot/x86_64/vmlinuz-linux-zen $t/root/boot/vmlinuz-linux-zen && [ \$(stat -c %b $t/root/boot/vmlinuz-linux-zen) -ge \$(( 6000000 / 512 - 8 )) ]"
# truncated source must be refused and must not leave a kernel behind
rm -f "$t/root/boot/vmlinuz-linux-zen"; head -c 1000 /dev/urandom > "$t/mnt/arch/boot/x86_64/vmlinuz-linux-zen"
chk "kernel under 5 MB is refused, nothing written"                      "! RALIE_BOOTMNT=$t/mnt bash lib/ralie-kernel-copy $t/root && [ ! -e $t/root/boot/vmlinuz-linux-zen ]"
# no medium (chroot case): falls back to <root>/usr/lib/modules/*/vmlinuz
rm -rf "$t/mnt/arch"; mkdir -p "$t/root/usr/lib/modules/7.0.3-arch1-1"; head -c 6000000 /dev/urandom > "$t/root/usr/lib/modules/7.0.3-arch1-1/vmlinuz"; echo linux > "$t/root/usr/lib/modules/7.0.3-arch1-1/pkgbase"
chk "no medium: uses the packaged kernel under usr/lib/modules"          "RALIE_BOOTMNT=$t/none bash lib/ralie-kernel-copy $t/root && cmp $t/root/usr/lib/modules/7.0.3-arch1-1/vmlinuz $t/root/boot/vmlinuz-linux-zen"

echo "-- QEMU launchers"
chk "test-qemu.sh: auto-creates a 30G qcow2 and attaches it"             'grep -q "ralie-disk.qcow2" scripts/test-qemu.sh && grep -q "qemu-img create -f qcow2" scripts/test-qemu.sh && grep -q "30G" scripts/test-qemu.sh && grep -q "if=virtio,format=qcow2" scripts/test-qemu.sh'
chk "test-qemu.sh: /dev/kvm detection, OVMF search, GL display"          'grep -q "/dev/kvm" scripts/test-qemu.sh && grep -q "enable-kvm -cpu host" scripts/test-qemu.sh && grep -q OVMF_CODE scripts/test-qemu.sh && grep -q "virtio-vga-gl -display gtk,gl=on" scripts/test-qemu.sh && grep -q "tcg" scripts/test-qemu.sh'
chk "build-windows.ps1: qcow2 disk + WHPX with TCG fallback"             'grep -q "ralie-disk.qcow2" scripts/build-windows.ps1 && grep -q "qemu-img.exe" scripts/build-windows.ps1 && grep -q "whpx,kernel-irqchip=off" scripts/build-windows.ps1 && grep -q "tcg,thread=multi" scripts/build-windows.ps1 && grep -q "qemu64" scripts/build-windows.ps1'
chk "build-windows.ps1: no GL/DMABUF flags (-vga virtio -display gtk)"   'grep -q "\"-vga\",\"virtio\",\"-display\",\"gtk\"" scripts/build-windows.ps1 && ! grep -qE "virtio-vga-gl|gl=on" scripts/build-windows.ps1'

[ "$fail" = 0 ] && echo "boot-kernel guards ok" || { echo "boot-kernel guards FAILED"; exit 1; }
