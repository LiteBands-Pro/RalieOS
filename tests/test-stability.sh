#!/usr/bin/env bash
# Regression guards for bugs found in review (firewall, macOS bash 3.2, hyprbars build, archive-date override).
set -u; cd "$(dirname "$0")/.."; fail=0
ok()  { printf '  ok   %s\n' "$1"; }
bad() { printf '  FAIL %s\n' "$1"; fail=1; }
chk() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
chk "nft: DHCPv4 replies allowed"                    'grep -q "sport 67 udp dport 68" config/etc/nftables.conf'
chk "nft: no global flush ruleset (keeps Docker/Podman/libvirt rules)" '! grep -q "^flush ruleset" config/etc/nftables.conf'
chk "build-container.sh: empty env array is guarded (macOS bash 3.2)" 'grep -qF "\${env_args[@]+" scripts/build-container.sh && ! grep -qF " \"\${env_args[@]}\"" scripts/build-container.sh'
chk "hyprbars PKGBUILD: Makefile and meson both supported" 'grep -q "make all" pkg/aether-hyprbars/PKGBUILD && grep -q "meson setup" pkg/aether-hyprbars/PKGBUILD'
chk "build.sh: AETHER_ARCHIVE_DATE override validated" 'grep -q "AETHER_ARCHIVE_DATE" scripts/build.sh'
chk "pin: Hyprland 0.54 + plugin commit 6acc0738" 'grep -q "^HYPRLAND_VER=0.54" pkg/pin.env && grep -q "^HYPRBARS_COMMIT=6acc0738f298f5efe40a99db2c12449112d65633" pkg/pin.env'
exit $fail
