#!/usr/bin/env bash
# Regression guards: boot shows only Aether OS branding (no Arch logo/title in menus, Plymouth, os-release, issue, kernel cmdline).
set -u; cd "$(dirname "$0")/.."; fail=0
ok()  { printf '  ok   %s\n' "$1"; }
bad() { printf '  FAIL %s\n' "$1"; fail=1; }
chk() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
KP='quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0'
chk "no Arch Linux text in os-release/issue/lsb-release" '! grep -qi "arch linux" iso/airootfs/etc/os-release iso/airootfs/etc/issue iso/airootfs/etc/lsb-release'
chk "os-release NAME/PRETTY_NAME = Aether OS"  'grep -qx "NAME=\"Aether OS\"" iso/airootfs/etc/os-release && grep -qx "PRETTY_NAME=\"Aether OS\"" iso/airootfs/etc/os-release'
chk "issue identifies Aether OS"               'head -n1 iso/airootfs/etc/issue | grep -q "^Aether OS"'
chk "lsb-release identifies Aether OS"         'grep -qx "DISTRIB_ID=\"Aether OS\"" iso/airootfs/etc/lsb-release'
chk "no image/SVG assets in iso/ or plymouth/ (Plymouth images are generated from design/brand)" '[ -z "$(find iso plymouth -type f \( -iname "*.png" -o -iname "*.svg" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.bmp" \))" ]'
chk "no file named *arch* among images in design/, grub/, calamares/, plymouth/, iso/" '[ -z "$(find design grub calamares plymouth iso -type f \( -iname "*arch*.png" -o -iname "*arch*.svg" -o -iname "*arch*.jpg" \))" ]'
chk "no Arch text in plymouth/, grub/, calamares/branding" '! grep -rIiq "arch linux\|archlinux" plymouth grub calamares/branding'
chk "Plymouth theme is the script theme and only references generated Aether images" 'grep -qx "ModuleName=script" plymouth/aether/aether.plymouth && for i in $(grep -o "Image(\"[^\"]*\")" plymouth/aether/aether.script | sed "s/Image(\"//; s/\")//"); do grep -q "plymouth/$i" tools/build-assets.py || exit 1; done'
chk "Plymouth theme has no BGRT/vendor logo"   '! grep -qi "bgrt\|watermark\|vendor" plymouth/aether/aether.script plymouth/aether/aether.plymouth'
chk "live image: plymouthd.conf Theme=aether"  'grep -qx "Theme=aether" iso/airootfs/etc/plymouth/plymouthd.conf'
chk "postinstall: plymouth theme set and asserted; hook plymouth in HOOKS" 'grep -q "plymouth-set-default-theme aether >/dev/null 2>&1 || bad" lib/aether-postinstall && grep -q "Theme=aether" lib/aether-postinstall && grep -q "^hooks=\"base udev plymouth " lib/aether-postinstall'
chk "postinstall: GRUB_DISTRIBUTOR Aether OS + all kernel params enforced + no Arch entry" 'grep -q "GRUB_DISTRIBUTOR .\"Aether OS\"." lib/aether-postinstall && grep -q "vt.global_cursor_default=0" lib/aether-postinstall && grep -q "still has an .Arch. menu entry" lib/aether-postinstall'
chk "calamares: horizontal QML step bar (calamares-sidebar.qml + sidebar: qml,top)" 'grep -q "^sidebar: qml,top" calamares/branding/aether/branding.desc && grep -q "ViewManager" calamares/branding/aether/calamares-sidebar.qml && grep -q "Branding.styleString" calamares/branding/aether/calamares-sidebar.qml'
chk "calamares: friendly progress names (i18n) on every shellprocess step" 'for f in calamares/modules/shellprocess-*.conf; do grep -q "^i18n:" $f || exit 1; done'
chk "calamares: asks before installing (prompt-install: true)" 'grep -q "^prompt-install: true" calamares/settings.conf'
chk "calamares kernel_params complete"         'grep -q "kernel_params: .*quiet.*splash.*loglevel=3.*rd.udev.log_level=3.*vt.global_cursor_default=0.*systemd.show_status=false" calamares/modules/grubcfg.conf'
chk "build.sh: live entries get $KP"           'grep -qF "$KP" scripts/build.sh'
chk "build.sh: renames Arch Linux in syslinux/efiboot/grub and fails if any remains" 'grep -q "grep -rIl .Arch Linux. \"\${boot_dirs\[@\]}\"" scripts/build.sh && grep -q "Arch Linux text left in the boot menus" scripts/build.sh'
chk "build.sh: replaces syslinux splash.png with the generated Aether one" 'grep -q "cp \"\$B/assets/syslinux/splash.png\" \"\$PROFILE/syslinux/splash.png\"" scripts/build.sh && grep -q "syslinux/splash.png" tools/build-assets.py'
chk "GRUB theme titled Aether OS, solid colors" 'grep -q "title-text: \"Aether OS\"" grub/aether/theme.txt && grep -q "^desktop-color" grub/aether/theme.txt'
chk "generated syslinux splash is a flat navy PNG" 'd=$(mktemp -d) && python3 tools/build-assets.py "$d" >/dev/null && python3 -I -c "
import sys,zlib,struct
b=open(sys.argv[1],\"rb\").read(); assert b[:8]==b\"\\x89PNG\\r\\n\\x1a\\n\"; w,h=struct.unpack(\">II\",b[16:24]); assert (w,h)==(640,480) and len(b)<4096" "$d/syslinux/splash.png"; r=$?; rm -rf "$d"; [ $r = 0 ]'
[ $fail = 0 ] && echo "branding guards ok"; exit $fail
