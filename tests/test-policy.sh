#!/usr/bin/env bash
# Static regression guards for the security fixes (see docs/CHANGES.md). Pure grep: runs anywhere.
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
no()  { local pat=$1; shift; if grep -rnE -- "$pat" "$@" 2>/dev/null | grep -v '^[^:]*:[0-9]*:\s*#'; then echo "FAIL: forbidden /$pat/"; fail=1; fi; }
yes() { local pat=$1 f=$2; grep -qE -- "$pat" "$f" || { echo "FAIL: $f missing /$pat/"; fail=1; }; }
no 'TrustAll' iso lib scripts pkg config
no 'nullok' config/etc
no 'fuser +-k' lib bin
no 'example\.org' os-release iso calamares config lib scripts pkg
no 'StyledText' greeter
yes 'textFormat: Text.PlainText' greeter/Txt.qml
yes 'passwd -l root' lib/ralie-postinstall
yes 'Required DatabaseRequired' iso/pacman.conf.in
yes 'Required DatabaseRequired' lib/ralie-postinstall
# lock: Caelestia's lock screen (Super+L, idle timeout, lock before suspend on installed systems)
yes 'bind = \$mod, L, global, caelestia:lock' config/hypr/binds.conf
yes '"lockBeforeSleep": true' config/skel/.config/caelestia/shell.json
yes '"idleAction": "lock"' config/skel/.config/caelestia/shell.json
yes 'pin_git_source "\$B/aur-\$n" "\$QUICKSHELL_COMMIT"' scripts/build.sh
yes 'chown -R 1000:1000 "\$A/home/ralie"' scripts/build.sh
yes 'archlinux-keyring' lib/ralie-update
yes 'allow_active>auth_self' config/etc/org.ralie.policy
grep -q 'allow_active>yes' config/etc/org.ralie.policy && { echo "FAIL: polkit allow_active yes"; fail=1; }
grep -A3 'org.ralie.module' config/etc/org.ralie.policy | grep -q auth_admin_keep && { echo "FAIL: module policy auth_admin_keep"; fail=1; }
# pin consistency
grep -q HYPRBARS pkg/pin.env && { echo "FAIL: stale HYPRBARS pin (hyprbars was removed)"; fail=1; }
grep -qE '^ARCHIVE_DATE=[0-9]{4}/[0-9]{2}/[0-9]{2}$' pkg/pin.env || { echo "FAIL: pin.env ARCHIVE_DATE format"; fail=1; }
# every packages.x86_64 entry required by the task
for p in rsync squashfs-tools nftables vulkan-virtio spice-vdagent qemu-guest-agent virtualbox-guest-utils ralie-keyring; do grep -qx "$p" iso/packages.x86_64 || { echo "FAIL: package $p missing"; fail=1; }; done
# greetd autologin goes through ralie-session, which uses start-hyprland when available
for f in config/etc/greetd/live.toml iso/airootfs/etc/greetd/config.toml; do grep -q "ralie-session hyprland" "$f" || { echo "FAIL: $f"; fail=1; }; done
grep -q start-hyprland bin/ralie-session || { echo "FAIL: bin/ralie-session lost start-hyprland"; fail=1; }
[ $fail = 0 ] && echo "policy guards ok"; exit $fail
