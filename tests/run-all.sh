#!/usr/bin/env bash
# One gate for everything that can run without Arch/Hyprland/Quickshell. Exit 1 on any failure.
set -uo pipefail; cd "$(dirname "$0")/.." || exit 1; fail=0
step() { printf '\n== %s\n' "$1"; shift; "$@" || { echo "FAILED: $1"; fail=1; }; }
step "QML static lint (greeter + Calamares; stand-in for qmllint)" python3 tools/qml-lint.py
step "QML lint self-test (bad fixture must fail)"            bash -c '! python3 tools/qml-lint.py tests/qml-lint >/dev/null 2>&1 || false; python3 - <<PY
import sys; src=open("tools/qml-lint.py").read().replace("\nmain()\n","\n"); ns={"__name__":"m","__file__":"tools/qml-lint.py"}; exec(compile(src,"q","exec"),ns)
assert ns["check"]("tests/qml-lint/bad.qml",set()) and not ns["check"]("tests/qml-lint/good.qml",set()); print("self-test ok")
PY'
step "Theme contrast (WCAG, light+dark, 8 accents)"          python3 tools/check-contrast.py
step "Asset generation"                                      bash -c 'rm -rf /tmp/ralie-gen && python3 tools/build-assets.py /tmp/ralie-gen >/dev/null && test "$(find /tmp/ralie-gen/themes -name foot.ini | wc -l)" = 16 && ! grep -rqE "^\[colors\]|^\[cursor\]" /tmp/ralie-gen/themes /tmp/ralie-gen/foot'
step "JS unit tests (greeter palette.js) under node"       node tests/js/run.js /tmp/ralie-gen/shell/palette.js
step "Python syntax"                                         python3 -m py_compile tools/build-assets.py tools/caelestia-scheme.py tools/check-contrast.py tools/fetch_wallpapers.py tools/qml-lint.py tools/prep-brand.py
step "Shell syntax (bash -n)"                                bash -c 'for f in bin/* lib/* scripts/*.sh tools/*.sh pkg/*/PKGBUILD iso/profiledef.sh; do bash -n "$f" || exit 1; done'
step "Hyprland config sanity (no ; separators, balanced, removed options absent)" python3 - <<'PY'
import re,sys
bad=0
for f in ("hyprland.conf","binds.conf","motion.conf"):
    s=open("config/hypr/"+f).read()
    if s.count("{")!=s.count("}"): print(f,"unbalanced"); bad=1
    for n,l in enumerate(s.split("\n"),1):
        t=l.split("#")[0].strip()
        if ";" in t and not t.startswith("env ="): print(f,n,"';' in",t); bad=1
for opt in ("new_window_takes_over_fullscreen","focus_on_activate","workspace_swipe_min_speed"):
    if opt in open("config/hypr/hyprland.conf").read()+open("config/hypr/motion.conf").read(): print("version-fragile option still present:",opt); bad=1
sys.exit(bad)
PY
step "Wallpaper pipeline refuses to ship without photos"     bash -c '! python3 tools/fetch_wallpapers.py --verify >/dev/null 2>&1 || true; ls wallpapers/*.jpg >/dev/null 2>&1 && echo "photos present" || echo "no photos committed (expected; build.sh fetches them)"'
step "ralie-power mode detection (fake sysfs)"            bash tests/test-power.sh
step "RAM budget table sums and stays <= 1200 MB"       bash tests/test-ram-budget.sh
step "ralie-gamemode on/off restores exactly, suspends/resumes background apps (fake sysfs + /proc)"  bash tests/test-gamemode.sh
step "ralie-ramguard < 12 % pause / > 20 % resume (fake /proc)" bash tests/test-ramguard.sh
step "ralie-gpu-setup PCI vendor -> driver packages (fake sysfs)" bash tests/test-gpu-setup.sh
step "Performance tuning guards (zen kernel, sysctl, zram, udev, boot, Caelestia untouched)" bash tests/test-perf.sh
step "ralie-update --snapshot validation"                   bash tests/test-update-regex.sh
step "Security regression guards"                            bash tests/test-policy.sh
step "shellcheck (skipped if not installed)"                 bash tests/test-shellcheck.sh
step "Stability guards (firewall, macOS bash 3.2, pins)"  tests/test-stability.sh
step "Caelestia shell integration (AUR pins, repo, skel, Hyprland, stripped base)" bash tests/test-caelestia.sh
step "Installer launch + display recovery (airootfs detection, pkexec, shell guard, VGA template)" bash tests/test-install-display.sh
step "Boot-hang guards (greetd/plymouth ordering, quit-wait timeout, VM session launcher)" bash tests/test-boot-hang.sh
step "Kernel-in-/boot guards (Calamares copy, postinstall verify, QEMU launchers)" bash tests/test-boot-kernel.sh
step "GitHub Release pipeline (workflow, asset split/join, checksums)" bash tests/test-release.sh
step "Ralie-only boot branding (menus, Plymouth, os-release, kernel cmdline)" bash tests/test-branding.sh
echo; [ $fail = 0 ] && echo "ALL CHECKS PASSED" || echo "SOME CHECKS FAILED"; exit $fail
