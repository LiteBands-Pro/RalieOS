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
chk "pin: CALAMARES_AUR_COMMIT is a 40-hex literal in pin.env (survives sudo)" 'grep -qE "^CALAMARES_AUR_COMMIT=[0-9a-f]{40}$" pkg/pin.env'
chk "build.sh: loads pin.env itself, helpers run via bash/python3, skip-sign flag" 'grep -q "pkg/pin.env" scripts/build.sh && grep -q "python3 tools/fetch_wallpapers.py" scripts/build.sh && grep -q "AETHER_SKIP_SIGN" scripts/build.sh && grep -q "pinentry-mode loopback" scripts/build.sh'
chk "unpackfs.conf matches iso/profiledef.sh install_dir" 'd=$(bash -c "declare -A file_permissions; . iso/profiledef.sh >/dev/null 2>&1; echo \$install_dir"); [ -n "$d" ] && grep -qF "/run/archiso/bootmnt/$d/x86_64/airootfs.sfs" calamares/modules/unpackfs.conf'
chk "calamares: shellprocess@pre runs before users" 'awk "/shellprocess@pre/{p=NR} /- users/{u=NR} END{exit !(p && u && p<u)}" calamares/settings.conf'
chk "postinstall: archiso hooks removed + greetd installed.toml" 'grep -q "archiso.conf" lib/aether-postinstall && grep -q "greetd/installed.toml" lib/aether-postinstall'
exit $fail
