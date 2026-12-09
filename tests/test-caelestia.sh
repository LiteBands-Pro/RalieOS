#!/usr/bin/env bash
# Upstream Caelestia shell integration guards (pure files + python3, runs anywhere):
# AUR pins + build order, signed [ralie] repo, ISO package list, ralie-desktop deps, /etc/skel + live home, Hyprland, stripped base.
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
ok()  { printf '  ok   %s\n' "$1"; }
bad() { printf '  FAIL %s\n' "$1"; fail=1; }
chk() { if (eval "$2") >/dev/null 2>&1; then ok "$1"; else bad "$1"; fi; }
H=config/hypr/hyprland.conf; B=config/hypr/binds.conf; P=pkg/ralie-desktop/PKGBUILD; K=iso/packages.x86_64
SJ=config/skel/.config/caelestia/shell.json; SC=config/skel/.local/state/caelestia/scheme.json

echo "== AUR chain (pkg/pin.env, scripts/build.sh)"
CAELESTIA_AUR=$(sed -n 's/^CAELESTIA_AUR="\(.*\)"$/\1/p' pkg/pin.env)
order=""; for e in $CAELESTIA_AUR; do [[ $e =~ ^[a-z0-9@._+-]+:[0-9a-f]{40}$ ]] || bad "bad CAELESTIA_AUR entry '$e'"; order="$order ${e%%:*}"; done
chk "chain lists every AUR package caelestia-shell/cli need" 'for n in quickshell-git qt6-m3shapes-git libcava ttf-rubik-vf python-materialyoucolor caelestia-cli caelestia-shell; do case " $order " in *" $n "*) ;; *) exit 1;; esac; done'
pos() { local i=0 x; for x in $order; do i=$((i+1)); [ "$x" = "$1" ] && { echo $i; return; }; done; echo 0; }
chk "build order: deps before dependents" '[ $(pos cpptrace) -lt $(pos quickshell-git) ] && [ $(pos quickshell-git) -lt $(pos caelestia-shell) ] && [ $(pos qt6-m3shapes-git) -lt $(pos caelestia-shell) ] && [ $(pos libcava) -lt $(pos caelestia-shell) ] && [ $(pos ttf-rubik-vf) -lt $(pos caelestia-shell) ] && [ $(pos python-materialyoucolor) -lt $(pos caelestia-cli) ] && [ $(pos caelestia-cli) -lt $(pos caelestia-shell) ]'
chk "dead ttf-material-icons-git not in the chain (shell uses ttf-material-symbols-variable)" '! grep -q "ttf-material-icons-git:" pkg/pin.env && grep -qx ttf-material-symbols-variable $K'
chk "quickshell/m3shapes pinned to caelestia-shell v2.5.0 flake.lock commits" 'grep -qx "QUICKSHELL_COMMIT=2d3b3e9c70ef380dff751b61d334dc88df016c29" pkg/pin.env && grep -qx "M3SHAPES_COMMIT=32ad9ce328bb77ed349b40a3be10ee9ea610b8ab" pkg/pin.env'
chk "build.sh builds the chain in the pinned chroot (makechrootpkg, non-root builder) with -I of earlier packages" 'grep -q "for e in \$CAELESTIA_AUR" scripts/build.sh && grep -q "build_pkg \"\$B/aur-\$n\" \${CAEL_IARGS\[@\]+" scripts/build.sh && grep -q "makechrootpkg" scripts/build.sh && grep -q "BUILD_USER" scripts/build.sh'
chk "build.sh: dependency preflight + snapshot check is fatal" 'grep -q "aur_preflight \"\$n\"" scripts/build.sh && grep -q "snap_missing\[@\]" scripts/build.sh'
chk "build.sh: ralie-desktop built with the Caelestia packages available" 'grep -q "build_pkg \"\$PK/ralie-desktop\" \"\${IARGS\[@\]}\" \${CAEL_IARGS" scripts/build.sh'
# functional: git-source pinning on a copy of the real AUR source line shapes
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
{ echo 'die(){ echo "DIE $*"; exit 1; }'; sed -n '/^repo_pkg_args() {/,/^}/p;/^pin_git_source() {/,/^}/p' scripts/build.sh; } > "$t/f.sh"
mkdir -p "$t/qs" "$t/m3" "$t/repo"
printf 'source=("$_pkgsrc"::"git+$url.git"\n        "quickshell-check.hook")\n' > "$t/qs/PKGBUILD"
printf 'source=("$pkgname::git+$url.git")\n' > "$t/m3/PKGBUILD"
touch "$t/repo/qt6-m3shapes-git-r39.32ad9ce-1-x86_64.pkg.tar.zst" "$t/repo/caelestia-shell-2.5.0-1-x86_64.pkg.tar.zst" "$t/repo/caelestia-shell-extra-1-1-any.pkg.tar.zst"
out=$(bash -c ". '$t/f.sh'; pin_git_source '$t/qs' 2d3b3e9c70ef380dff751b61d334dc88df016c29 && pin_git_source '$t/m3' 32ad9ce328bb77ed349b40a3be10ee9ea610b8ab && pin_git_source '$t/qs' 2d3b3e9c70ef380dff751b61d334dc88df016c29 && REPO='$t/repo' repo_pkg_args qt6-m3shapes-git caelestia-shell" 2>&1)
chk "pin_git_source rewrites to #commit= once (idempotent)" 'grep -q "\"git+\$url.git#commit=2d3b3e9c70ef380dff751b61d334dc88df016c29\"" "$t/qs/PKGBUILD" && [ "$(grep -o "#commit=" "$t/qs/PKGBUILD" | wc -l)" = 1 ] && grep -q "git+\$url.git#commit=32ad9ce328bb77ed349b40a3be10ee9ea610b8ab\")" "$t/m3/PKGBUILD"'
chk "repo_pkg_args: letter-first pkgver found, look-alike names ignored" 'printf "%s\n" "$out" | grep -q "qt6-m3shapes-git-r39" && [ "$(printf "%s\n" "$out" | grep -c caelestia-shell)" = 1 ] && ! printf "%s\n" "$out" | grep -q extra'
mkdir -p "$t/ox"; printf '%s\n' "url='https://git.outfoxxed.me/quickshell/quickshell'" 'source=("$_pkgsrc"::"git+$url.git"' '        quickshell-check.hook)' > "$t/ox/PKGBUILD"
bash -c ". '$t/f.sh'; pin_git_source '$t/ox' 2d3b3e9c70ef380dff751b61d334dc88df016c29" >/dev/null 2>&1
chk "quickshell source (real AUR shape: url= + git+\$url.git) moves from git.outfoxxed.me (502 in CI) to the GitHub mirror, pin kept" 'grep -q "^url=.https://github.com/quickshell-mirror/quickshell.\$" "$t/ox/PKGBUILD" && grep -qF "git+\$url.git#commit=2d3b3e9c70ef380dff751b61d334dc88df016c29" "$t/ox/PKGBUILD" && ! grep -q outfoxxed "$t/ox/PKGBUILD"'
chk "executables are git mode 100755 (scripts, bin, lib, tools, tests)" '[ -z "$(git ls-files -s scripts/*.sh bin/* lib/* tools/*.sh tools/*.py tests/*.sh | awk "\$1!=\"100755\"")" ]'

echo "== repo + package list"
chk "[ralie] repo is signed (no TrustAll anywhere)" 'grep -A1 "^\[ralie\]" iso/pacman.conf.in | grep -q "SigLevel = Required DatabaseRequired" && ! grep -v "^#" iso/pacman.conf.in | grep -q TrustAll'
chk "packages.x86_64: Caelestia + official deps" 'for p in quickshell-git caelestia-shell caelestia-cli aubio ddcutil fish libqalculate lm_sensors qt6-shadertools swappy grim slurp wl-clipboard brightnessctl; do grep -qx "$p" $K || exit 1; done'
chk "packages.x86_64: no cups / hyprbars" '! grep -qxE "cups|cups-filters|ipp-usb|ralie-hyprbars|system-config-printer" $K'
chk "ralie-desktop: depends on caelestia-shell/cli + quickshell-git, not hypridle/hyprbars/printing" 'd=$(bash -c "source $P; echo \" \${depends[*]} \""); for n in caelestia-shell caelestia-cli quickshell-git; do case "$d" in *" $n "*) ;; *) exit 1;; esac; done; case "$d" in *" quickshell "*|*hypridle*|*hyprbars*|*cups*|*system-config-printer*) exit 1;; esac'
chk "old custom shell, hyprbars and shell helpers removed" '[ ! -e shell ] && [ ! -e pkg/ralie-hyprbars ] && for f in ralie-ctl ralie-snap ralie-snapd ralie-minimize ralie-windows-conf ralie-theme ralie-close; do [ ! -e bin/$f ] || exit 1; done && [ ! -e lib/ralie-placed ] && [ ! -e config/skel/.config/ralie ]'
chk "greeter is self-contained (shared QML moved out of shell/)" 'for f in Theme Anim Motion Txt Elev Icon Settings shell; do [ -f greeter/$f.qml ] || exit 1; done && ! grep -q "ralie/shell" $P'
chk "ralie scheme installed as a caelestia-cli scheme" 'grep -q "caelestia-scheme.py --txt \"\$d\$py/caelestia/data/schemes\"" $P'

echo "== /etc/skel + live home"
chk "PKGBUILD and build.sh use the same skel installer" 'grep -q "bash tools/install-skel.sh \"\$d/etc/skel\"" $P && grep -q "bash tools/install-skel.sh \"\$A/home/ralie\"" scripts/build.sh && grep -q "chown -R 1000:1000 \"\$A/home/ralie\"" scripts/build.sh'
python3 tools/build-assets.py "$t/gen" >/dev/null 2>&1 && bash tools/install-skel.sh "$t/skel" "$t/gen" >/dev/null 2>&1; rc=$?
chk "install-skel.sh produces a complete home" '[ $rc = 0 ] && for f in .config/caelestia/shell.json .local/state/caelestia/scheme.json .local/state/caelestia/wallpaper/path.txt .config/hypr/hyprland.conf .config/foot/foot.ini .config/gtk-3.0/gtk.css .config/gtk-4.0/settings.ini .config/qt6ct/qt6ct.conf .config/brave-flags.conf; do [ -s "$t/skel/$f" ] || exit 1; done'
chk "shell.json: valid, visualiser/desktop clock/transparency off, wallpaper dir set" "python3 -c '
import json; c=json.load(open(\"$SJ\"))
assert c[\"background\"][\"visualiser\"][\"enabled\"] is False and c[\"background\"][\"desktopClock\"][\"enabled\"] is False
assert c[\"appearance\"][\"transparency\"][\"enabled\"] is False and c[\"services\"][\"smartScheme\"] is False
assert c[\"dashboard\"][\"showMedia\"] is False and c[\"paths\"][\"wallpaperDir\"] == \"/usr/share/backgrounds/ralie\"'"
chk "scheme.json: locked Ralie slate/cyan, generated by tools/caelestia-scheme.py" "python3 tools/caelestia-scheme.py --check $SC && python3 -c '
import json; c=json.load(open(\"$SC\")); k=c[\"colours\"]
assert c[\"name\"]==\"ralie\" and c[\"mode\"]==\"dark\" and len(k)==120
assert k[\"background\"]==\"0f172a\" and k[\"surfaceContainer\"]==\"1e293b\" and k[\"primary\"]==\"38bdf8\"'"
chk "wallpaper pre-set to the shipped default (no first-run prompt)" '[ "$(cat config/skel/.local/state/caelestia/wallpaper/path.txt)" = /usr/share/backgrounds/ralie/default.jpg ] && grep -q "ln -sf \"\$def.jpg\" \"\$d/usr/share/backgrounds/ralie/default.jpg\"" $P && grep -q "ln -sfn ralie \"\$d/usr/share/backgrounds/ralieos\"" $P'
# live-only shell.json patch (extracted from build.sh, run on a copy)
sed -n "/^python3 - \"\$A\/home\/ralie\/.config\/caelestia\/shell.json\" <<'PYEOF'/,/^PYEOF$/p" scripts/build.sh | sed '1d;$d' > "$t/live.py"
cp "$SJ" "$t/live.json"
chk "live shell.json: installer first, no idle lock, still valid" "python3 '$t/live.py' '$t/live.json' && python3 -c '
import json; c=json.load(open(\"$t/live.json\"))
assert c[\"launcher\"][\"favouriteApps\"][0]==\"ralie-install\" and c[\"general\"][\"idle\"][\"lockBeforeSleep\"] is False
assert all(x[\"idleAction\"]!=\"lock\" for x in c[\"general\"][\"idle\"][\"timeouts\"]) and c[\"background\"][\"visualiser\"][\"enabled\"] is False'"

echo "== Hyprland"
chk "starts upstream Caelestia through ralie-shell-guard (which runs caelestia shell -d)" 'grep -q "^exec-once = ralie-shell-guard" $H && grep -q "caelestia shell -d" bin/ralie-shell-guard'
chk "dwindle auto-tiling, auto-scale catch-all monitor (VM line kept)" 'grep -qE "^\s*layout = dwindle" $H && grep -qE "^monitor = , preferred, auto, auto" $H && grep -qE "^monitor = Virtual-1," $H'
chk "1px borders: #38bdf8 active, #334155 inactive" 'grep -qE "^\s*border_size = 1\b" $H && grep -qE "col.active_border = rgb\(38bdf8\)" $H && grep -qE "col.inactive_border = rgb\(334155\)" $H'
chk "blur + shadows + animations off" 'awk "/blur \{/{b=1} b&&/enabled/{print; exit}" $H | grep -q false && awk "/shadow \{/{b=1} b&&/enabled/{print; exit}" $H | grep -q false && grep -qE "^\s*enabled = false" config/hypr/motion.conf'
chk "no global float rules, no plugins, no old shell" '! grep -qE "^\s*windowrule *= *float" $H $B config/hypr/motion.conf && ! grep -qE "^\s*plugin *=" $H && ! grep -qE "qs -p /usr/share/ralie/shell|ralie-ctl|hypridle|ralie-snap|ralie-minimize|ralie-close" $H $B config/hypr/motion.conf'
chk "binds use Caelestia global shortcuts" 'grep -q "global, caelestia:launcher" $B && grep -q "global, caelestia:lock" $B && grep -q "global, caelestia:session" $B'

echo "== stripped base"
chk "zram: ram / 2, zstd, priority 100 (+ sysctl tuning)" 'grep -qx "zram-size = ram / 2" config/etc/zram-generator.conf && grep -qx "compression-algorithm = zstd" config/etc/zram-generator.conf && grep -qx "swap-priority = 100" config/etc/zram-generator.conf && grep -qx "vm.swappiness = 180" config/etc/sysctl-ralie.conf && grep -qx "vm.page-cluster = 0" config/etc/sysctl-ralie.conf && grep -qx zram-generator $K'
chk "journald RuntimeMaxUse=32M" 'grep -qx "RuntimeMaxUse=32M" config/etc/journald-ralie.conf'
chk "live image: bluetooth/cups not enabled, avahi/ModemManager masked" '! grep -qE "for u in .*bluetooth.* do ln -sf" scripts/build.sh && ! grep -q "cups.socket \"\$S/sockets.target.wants" scripts/build.sh && grep -q "for u in avahi-daemon.service avahi-daemon.socket ModemManager.service" scripts/build.sh'
chk "installer: bluetooth disabled, avahi/ModemManager masked, no cups" 'c=calamares/modules/services-systemd.conf; grep -q "\"bluetooth.service\", action: \"disable\"" $c && grep -q "\"avahi-daemon.service\", action: \"mask\"" $c && grep -q "\"ModemManager.service\", action: \"mask\"" $c && ! grep -qE "name: \"cups" $c'

echo "== attribution"
chk "README + LICENSE + docs/LICENSES.md credit caelestia-dots shell/cli (GPL-3.0)" 'for f in README.md LICENSE docs/LICENSES.md; do grep -q "caelestia-dots/shell" $f && grep -q "caelestia-dots/cli" $f && grep -q "GPL-3.0" $f || exit 1; done'
[ $fail = 0 ] && echo "caelestia guards ok"; exit $fail
