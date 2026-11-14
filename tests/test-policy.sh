#!/usr/bin/env bash
# Static regression guards for the security fixes (see docs/CHANGES.md). Pure grep: runs anywhere.
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
no()  { local pat=$1; shift; if grep -rnE -- "$pat" "$@" 2>/dev/null | grep -v '^[^:]*:[0-9]*:\s*#'; then echo "FAIL: forbidden /$pat/"; fail=1; fi; }
yes() { local pat=$1 f=$2; grep -qE -- "$pat" "$f" || { echo "FAIL: $f missing /$pat/"; fail=1; }; }
no 'TrustAll' iso lib scripts pkg config
no 'nullok' config/etc/pam.d
no 'fuser +-k' lib bin
no 'example\.org' os-release iso calamares config lib scripts pkg
no 'password", *pw|"password"' shell/Panel.qml
no 'Sys\.sh\(|win\.run\("' shell/Launcher.qml shell/Layouts.qml shell/Bar.qml shell/SettingsApp.qml shell/Panel.qml
# shellcheck disable=SC2046  # intentional: file list is split into arguments
no 'StyledText' $(for f in shell/*.qml; do [ "$f" = shell/NotifCard.qml ] || printf '%s ' "$f"; done)
yes 'textFormat: Text.PlainText' shell/Txt.qml
yes 'passwd -l root' lib/aether-postinstall
yes 'Required DatabaseRequired' iso/pacman.conf.in
yes 'Required DatabaseRequired' lib/aether-postinstall
yes 'lock_cmd *= aether-ctl ui lock' config/hypr/hypridle.conf
yes 'before_sleep_cmd *= loginctl lock-session' config/hypr/hypridle.conf
yes '#commit=' pkg/aether-hyprbars/PKGBUILD
yes 'chown -R 1000:1000 "\$A/home/aether"' scripts/build.sh
yes 'archlinux-keyring' lib/aether-update
yes 'allow_active>auth_self' config/etc/org.aether.policy
grep -q 'allow_active>yes' config/etc/org.aether.policy && { echo "FAIL: polkit allow_active yes"; fail=1; }
grep -A3 'org.aether.module' config/etc/org.aether.policy | grep -q auth_admin_keep && { echo "FAIL: module policy auth_admin_keep"; fail=1; }
# pin consistency
pc=$(sed -n 's/^HYPRBARS_COMMIT=//p' pkg/pin.env); pk=$(sed -n 's/^_commit=//p' pkg/aether-hyprbars/PKGBUILD)
[ -n "$pc" ] && [ "$pc" = "$pk" ] || { echo "FAIL: pin.env HYPRBARS_COMMIT ($pc) != PKGBUILD _commit ($pk)"; fail=1; }
grep -qE '^ARCHIVE_DATE=[0-9]{4}/[0-9]{2}/[0-9]{2}$' pkg/pin.env || { echo "FAIL: pin.env ARCHIVE_DATE format"; fail=1; }
# every packages.x86_64 entry required by the task
for p in rsync squashfs-tools nftables vulkan-virtio spice-vdagent qemu-guest-agent virtualbox-guest-utils aether-keyring; do grep -qx "$p" iso/packages.x86_64 || { echo "FAIL: package $p missing"; fail=1; }; done
# greetd autologin goes through aether-session, which uses start-hyprland when available
for f in config/etc/greetd/live.toml iso/airootfs/etc/greetd/config.toml; do grep -q "aether-session hyprland" "$f" || { echo "FAIL: $f"; fail=1; }; done
grep -q start-hyprland bin/aether-session || { echo "FAIL: bin/aether-session lost start-hyprland"; fail=1; }
# NotifCard sanitizer behaviour (same regex chain as shell/NotifCard.qml, run under node)
if command -v node >/dev/null; then node -e '
const s=t=>String(t||"").replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/&lt;(\/?)([biu])&gt;/gi,"<$1$2>");
const c=[["<b>x</b>","<b>x</b>"],["<img src=\"file:///etc/passwd\">","&lt;img src=\"file:///etc/passwd\"&gt;"],["<a href=\"http://e\">l</a>","&lt;a href=\"http://e\"&gt;l&lt;/a&gt;"],["<b onclick=x>","&lt;b onclick=x&gt;"],["a & b","a &amp; b"],["<I>y</I>","<I>y</I>"]];
let bad=0; for(const [i,o] of c) if(s(i)!==o){console.log("FAIL sanitize",i,"=>",s(i));bad=1}
process.exit(bad)' || fail=1; grep -q 'replace(/&lt;(\\/?)(\[biu\])&gt;/gi' shell/NotifCard.qml || { echo "FAIL: test regex drifted from NotifCard.qml"; fail=1; }; fi
[ $fail = 0 ] && echo "policy guards ok"; exit $fail
