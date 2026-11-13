#!/usr/bin/env bash
# shellcheck disable=SC2034
iso_name="aether"
iso_label="AETHER_$(date +%Y%m)"
iso_publisher="Aether OS"
iso_application="Aether OS Live/Install"
iso_version="$(date +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/etc/sudoers.d/aether-live"]="0:0:440"
  ["/root"]="0:0:750"
  ["/home/aether"]="1000:1000:750"
)
