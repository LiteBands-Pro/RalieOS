#!/usr/bin/env bash
# Create/boot a VirtualBox VM for the ISO. usage: test-vbox.sh [path.iso]
set -euo pipefail
iso=${1:-$(ls -t "$(dirname "$0")"/../out/aether-*.iso | head -1)}; vm=Aether-Test
VBoxManage createvm --name "$vm" --ostype ArchLinux_64 --register >/dev/null 2>&1 || true
VBoxManage modifyvm "$vm" --memory 2048 --cpus 2 --vram 128 --graphicscontroller vmsvga --firmware efi --nic1 nat --audio-driver pulse --audio-out on --usb-xhci on
VBoxManage createmedium disk --filename "$HOME/$vm.vdi" --size 30720 >/dev/null 2>&1 || true
VBoxManage storagectl "$vm" --name SATA --add sata >/dev/null 2>&1 || true
VBoxManage storageattach "$vm" --storagectl SATA --port 0 --device 0 --type hdd --medium "$HOME/$vm.vdi"
VBoxManage storageattach "$vm" --storagectl SATA --port 1 --device 0 --type dvddrive --medium "$iso"
VBoxManage startvm "$vm"
