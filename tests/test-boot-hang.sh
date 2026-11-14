#!/usr/bin/env bash
# Regression guards for the "A start job is running for Hold until boot process finishes up (... / no limit)" boot hang
# (greetd <-> plymouth-quit-wait ordering deadlock) and for the VM/bare-metal session launcher.
set -u; cd "$(dirname "$0")/.."; fail=0
ok()  { printf '  ok   %s\n' "$1"; }
bad() { printf '  FAIL %s\n' "$1"; fail=1; }
chk() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
g=config/etc/greetd-plymouth.conf; q=config/etc/plymouth-quit-wait.conf
chk "greetd drop-in: After= resets then orders after user-sessions, getty@tty1, plymouth-start" 'grep -qx "After=" $g && grep -qx "After=systemd-user-sessions.service getty@tty1.service plymouth-start.service" $g'
chk "greetd drop-in: Before=plymouth-quit-wait.service"            'grep -qx "Before=plymouth-quit-wait.service" $g'
chk "greetd drop-in: Conflicts=getty@tty1 + plymouth-quit-wait"    'grep -qx "Conflicts=getty@tty1.service plymouth-quit-wait.service" $g'
chk "greetd drop-in: ExecStartPre=-plymouth quit --retain-splash"  'grep -qx "ExecStartPre=-/usr/bin/plymouth quit --retain-splash" $g'
chk "greetd drop-in: never After= plymouth-quit* (the deadlock)"   '! grep -E "^After=.*plymouth-quit" $g'
chk "greetd drop-in: no Conflicts=plymouth-quit.service"           '! grep -E "^Conflicts=.*plymouth-quit\.service" $g'
chk "plymouth-quit-wait drop-in: JobTimeoutSec=10s fail-safe"      'grep -qx "JobTimeoutSec=10s" $q && grep -qx "TimeoutStartSec=10s" $q'
chk "plymouth-quit-wait drop-in: never reboots/hangs on timeout"   'grep -qx "JobTimeoutAction=none" $q'
chk "PKGBUILD ships both drop-ins"                                 'grep -q "greetd.service.d/aether.conf" pkg/aether-desktop/PKGBUILD && grep -q "plymouth-quit-wait.service.d/aether.conf" pkg/aether-desktop/PKGBUILD'
chk "build.sh installs drop-ins into the live image + asserts symlinks" 'grep -q "greetd.service.d/aether.conf" scripts/build.sh && grep -q "plymouth-quit-wait.service.d/aether.conf" scripts/build.sh && grep -q "display-manager.service does not point at greetd.service" scripts/build.sh'
chk "build.sh: display-manager.service -> greetd, default.target -> graphical" 'grep -q "ln -sfn /usr/lib/systemd/system/greetd.service \"\$S/display-manager.service\"" scripts/build.sh && grep -q "ln -sfn /usr/lib/systemd/system/graphical.target \"\$S/default.target\"" scripts/build.sh'
chk "postinstall: set-default graphical + enable greetd + asserts" 'grep -q "set-default graphical.target" lib/aether-postinstall && grep -q "enable greetd.service" lib/aether-postinstall && grep -q "JobTimeoutSec=10s" lib/aether-postinstall'
# session launcher
for f in config/etc/greetd/installed.toml config/etc/greetd/live.toml iso/airootfs/etc/greetd/config.toml; do
  chk "$f uses aether-session greeter" "grep -q 'command = \"aether-session greeter\"' $f"; done
for f in config/etc/greetd/live.toml iso/airootfs/etc/greetd/config.toml; do
  chk "$f autologin uses aether-session hyprland" "grep -q 'command = \"aether-session hyprland\"' $f"; done
chk "live greetd configs identical (build.sh copies live.toml over airootfs)" 'cmp -s config/etc/greetd/live.toml iso/airootfs/etc/greetd/config.toml'
chk "aether-session: executable, valid sh, start-hyprland with Hyprland fallback" '[ -x bin/aether-session ] && sh -n bin/aether-session && grep -q "start-hyprland" bin/aether-session && grep -q "exec Hyprland" bin/aether-session'
chk "aether-session: software cursor + software renderer fallbacks" 'grep -q "WLR_NO_HARDWARE_CURSORS=1" bin/aether-session && grep -q "WLR_RENDERER_ALLOW_SOFTWARE=1" bin/aether-session && grep -q "AQ_NO_MODIFIERS=1" bin/aether-session && grep -q "LIBGL_ALWAYS_SOFTWARE=1" bin/aether-session'
chk "hyprland.conf sources the generated GPU fallback" 'grep -q "hypr-gpu\*.conf" config/hypr/hyprland.conf'

# behaviour: run the launcher against fake binaries; it must reach exec with a sane environment and never abort on probes
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; mkdir "$t/bin" "$t/home"
printf '#!/bin/sh\nenv | grep -E "^(WLR_|AQ_|LIBGL_|GALLIUM_)" | sort; echo "ARGS: $*"\n' > "$t/bin/cage"
printf '#!/bin/sh\necho START-HYPRLAND\n' > "$t/bin/start-hyprland"
printf '#!/bin/sh\necho "kvm"\n' > "$t/bin/systemd-detect-virt"
chmod +x "$t"/bin/*
out=$(env -i PATH="$t/bin:/usr/bin:/bin" HOME="$t/home" sh bin/aether-session greeter 2>&1)
chk "launcher (greeter, VM): execs cage with -s and sets software cursor" 'printf "%s" "$out" | grep -q "^ARGS: -s -- qs -p /usr/share/aether/greeter" && printf "%s" "$out" | grep -q "^WLR_NO_HARDWARE_CURSORS=1" && printf "%s" "$out" | grep -q "^AQ_NO_MODIFIERS=1"'
out=$(env -i PATH="$t/bin:/usr/bin:/bin" HOME="$t/home" sh bin/aether-session hyprland 2>&1)
chk "launcher (hyprland, VM): runs start-hyprland and writes no_hardware_cursors conf" 'printf "%s" "$out" | grep -q START-HYPRLAND && grep -q "no_hardware_cursors = 1" "$t/home/.cache/aether/hypr-gpu.conf"'
printf '#!/bin/sh\necho none; exit 1\n' > "$t/bin/systemd-detect-virt"
out=$(env -i PATH="$t/bin:/usr/bin:/bin" HOME="$t/home" sh bin/aether-session hyprland 2>&1); rc=$?
chk "launcher (no VM, no render node here): still starts, exit 0" '[ $rc = 0 ] && printf "%s" "$out" | grep -q START-HYPRLAND'
env -i PATH="$t/bin:/usr/bin:/bin" HOME="$t/home" sh bin/aether-session bogus >/dev/null 2>&1; chk "launcher: unknown mode exits 2" '[ $? = 2 ]'

# optional: real systemd ordering-cycle check (skipped when systemd-analyze cannot run unprivileged)
if command -v systemd-analyze >/dev/null; then
  u="$t/units"; mkdir -p "$u/greetd.service.d" "$u/plymouth-quit-wait.service.d"
  cat > "$u/greetd.service" <<'EOF'
[Unit]
Description=Greeter daemon
After=systemd-user-sessions.service plymouth-quit-wait.service
After=getty@tty1.service
Conflicts=getty@tty1.service
[Service]
Type=simple
ExecStart=/bin/true
EOF
  cp "$g" "$u/greetd.service.d/aether.conf"; cp "$q" "$u/plymouth-quit-wait.service.d/aether.conf"
  printf '[Unit]\nDescription=Hold until boot process finishes up\nAfter=plymouth-start.service systemd-user-sessions.service\n[Service]\nType=oneshot\nExecStart=/bin/true\n' > "$u/plymouth-quit-wait.service"
  for n in plymouth-start systemd-user-sessions getty@tty1 plymouth-quit; do printf '[Service]\nExecStart=/bin/true\n' > "$u/$n.service"; done
  vout=$(SYSTEMD_UNIT_PATH="$u:" systemd-analyze verify "$u/greetd.service" "$u/plymouth-quit-wait.service" 2>&1)
  if printf '%s' "$vout" | grep -qiE 'ordering cycle|Found dependency|Failed to (load|create)|Unknown (key|section)'; then bad "systemd-analyze verify: $vout"; else ok "systemd-analyze verify: drop-ins parse (weak check: does not prove absence of cycles)"; fi
fi
[ $fail = 0 ] && echo "boot-hang guards ok"; exit $fail
