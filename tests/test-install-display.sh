#!/usr/bin/env bash
# Real-hardware installer/display guards: airootfs image detection + unpackfs patching, pkexec/polkit/XWayland launch, Quickshell restart guard,
# EDID-less VGA template. Everything runs against fixtures (no root, no Calamares).
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
ok()  { printf '  ok   %s\n' "$1"; }
bad() { printf '  FAIL %s\n' "$1"; fail=1; }
chk() { if (eval "$2") >/dev/null 2>&1; then ok "$1"; else bad "$1"; fi; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
I=$PWD/bin/ralie-install
img() { RALIE_ARCHISO_RUN=$t/run RALIE_CMDLINE=$t/cmdline sh "$I" --print-image; }
mk() { rm -rf "$t/run"; for f in "$@"; do mkdir -p "$t/run/$(dirname "$f")"; : > "$t/run/$f"; done; : > "$t/cmdline"; }

echo "== unpackfs: airootfs image detection"
mk copytoram/airootfs.sfs bootmnt/arch/x86_64/airootfs.sfs
chk "copytoram image wins over bootmnt" '[ "$(img)" = "$t/run/copytoram/airootfs.sfs" ]'
mk bootmnt/arch/x86_64/airootfs.sfs
chk "default bootmnt/arch/x86_64 path" '[ "$(img)" = "$t/run/bootmnt/arch/x86_64/airootfs.sfs" ]'
mk bootmnt/ralie/x86_64/airootfs.sfs; echo "quiet archisobasedir=ralie archisolabel=X" > "$t/cmdline"
chk "custom archisobasedir from the kernel command line" '[ "$(img)" = "$t/run/bootmnt/ralie/x86_64/airootfs.sfs" ]'
mk bootmnt/weird/x86_64/airootfs.erofs
chk "find fallback, erofs image" '[ "$(img)" = "$t/run/bootmnt/weird/x86_64/airootfs.erofs" ]'
mk bootmnt/arch/boot/x86_64/vmlinuz-linux-zen
chk "no image -> non-zero exit" '! img'
cat > "$t/fakeid" <<'X'
#!/bin/sh
[ "$1" = -u ] && echo 0 || /usr/bin/id "$@"
X
chmod +x "$t/fakeid"; mkdir -p "$t/bin"; cp "$t/fakeid" "$t/bin/id"
cp calamares/modules/unpackfs.conf "$t/unpackfs.conf"
mk copytoram/airootfs.sfs
chk "patch rewrites source/sourcefs to the copytoram image" 'PATH=$t/bin:$PATH RALIE_UNPACKFS_CONF=$t/unpackfs.conf RALIE_ARCHISO_RUN=$t/run RALIE_CMDLINE=$t/cmdline sh $I --patch && grep -q "source: \"$t/run/copytoram/airootfs.sfs\"" $t/unpackfs.conf && grep -q "sourcefs: \"squashfs\"" $t/unpackfs.conf && grep -q "destination: \"\"" $t/unpackfs.conf'
mk bootmnt/arch/x86_64/airootfs.erofs
chk "patch switches sourcefs to erofs" 'PATH=$t/bin:$PATH RALIE_UNPACKFS_CONF=$t/unpackfs.conf RALIE_ARCHISO_RUN=$t/run RALIE_CMDLINE=$t/cmdline sh $I --patch && grep -q "sourcefs: \"erofs\"" $t/unpackfs.conf && grep -q "airootfs.erofs\"" $t/unpackfs.conf'
chk "repo default stays bootmnt/arch (build.sh checks it)" 'grep -qF "source: \"/run/archiso/bootmnt/arch/x86_64/airootfs.sfs\"" calamares/modules/unpackfs.conf'
chk "as-root refuses foreign variables" '! PATH=$t/bin:$PATH sh $I --as-root LD_PRELOAD=/x'

echo "== launcher: pkexec, polkit, XWayland"
chk "desktop entry runs ralie-install (no sudo -E calamares)" 'grep -q "Exec=ralie-install" pkg/ralie-desktop/PKGBUILD && ! grep -q "sudo -E calamares" pkg/ralie-desktop/PKGBUILD'
chk "polkit action org.ralie.install: exec path + allow_gui" 'python3 - <<PY
import xml.etree.ElementTree as E
r=E.parse("config/etc/org.ralie.policy").getroot(); a=[x for x in r if x.get("id")=="org.ralie.install"][0]
d={n.get("key"):n.text for n in a.findall("annotate")}
assert d["org.freedesktop.policykit.exec.path"]=="/usr/bin/ralie-install" and d["org.freedesktop.policykit.exec.allow_gui"]=="true"
PY'
chk "launcher uses pkexec, passes the display, grants and revokes xhost for root" 'grep -q "pkexec /usr/bin/ralie-install --as-root" bin/ralie-install && grep -q "xhost +si:localuser:root" bin/ralie-install && grep -q "xhost -si:localuser:root" bin/ralie-install && grep -q "WAYLAND_DISPLAY XDG_RUNTIME_DIR DISPLAY XAUTHORITY" bin/ralie-install'
chk "xorg-xhost in the ISO" 'grep -qx xorg-xhost iso/packages.x86_64'
chk "live-only polkit rule, removed by preinstall and postinstall" 'grep -q "org.ralie.install" iso/airootfs/etc/polkit-1/rules.d/49-ralie-live-install.rules && grep -q 49-ralie-live-install lib/ralie-preinstall && grep -q 49-ralie-live-install lib/ralie-postinstall'

echo "== Quickshell restart guard + EDID-less VGA"
mkdir -p "$t/g"; printf '#!/bin/sh\necho x >> %s/starts\n' "$t" > "$t/g/caelestia"; printf '#!/bin/sh\nexit 1\n' > "$t/g/pgrep"; chmod +x "$t/g/"*
PATH=$t/g:$PATH RALIE_GUARD_INTERVAL=0 RALIE_GUARD_SETTLE=0 RALIE_GUARD_LOOPS=4 RALIE_GUARD_BURST=2 RALIE_GUARD_PAUSE=0 sh bin/ralie-shell-guard >/dev/null 2>&1
chk "guard starts the shell once, then restarts it while it is gone" '[ "$(wc -l < $t/starts)" -ge 3 ]'
printf '#!/bin/sh\nexit 0\n' > "$t/g/pgrep"; rm -f "$t/starts"
PATH=$t/g:$PATH RALIE_GUARD_INTERVAL=0 RALIE_GUARD_LOOPS=3 sh bin/ralie-shell-guard >/dev/null 2>&1
chk "guard leaves a running shell alone" '[ ! -e $t/starts ]'
chk "Hyprland starts the guard, VGA-1 monitorv2 + modeline templates present, no active VGA line" 'grep -q "^exec-once = ralie-shell-guard" config/hypr/hyprland.conf && grep -q "^#monitorv2 {" config/hypr/hyprland.conf && grep -q "^#.*output = VGA-1" config/hypr/hyprland.conf && grep -q "^#monitor = VGA-1, modeline" config/hypr/hyprland.conf && ! grep -q "^monitor.*VGA-1" config/hypr/hyprland.conf'
chk "scripts parse (sh -n)" 'sh -n bin/ralie-install && sh -n bin/ralie-shell-guard'
[ $fail = 0 ] && echo "install/display guards ok"; exit $fail
