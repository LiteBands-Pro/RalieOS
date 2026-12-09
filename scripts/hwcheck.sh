#!/usr/bin/env bash
# Phase 11: automated part of the real-hardware checklist. Run in a logged-in Ralie session; prints OK/WARN/FAIL.
ok(){ printf '  [ OK ] %s\n' "$*"; }; warn(){ printf '  [WARN] %s\n' "$*"; }; bad(){ printf '  [FAIL] %s\n' "$*"; }
chk(){ if eval "$2" >/dev/null 2>&1; then ok "$1"; else bad "$1"; fi; }
chw(){ if eval "$2" >/dev/null 2>&1; then ok "$1"; else warn "$1 (hardware may be absent)"; fi; }
echo "== CPU / firmware";  chk "microcode loaded" "journalctl -k -b | grep -qi microcode"; chw "fwupd sees devices" "fwupdmgr get-devices"
echo "== GPU / display";  chk "DRM render node" "ls /dev/dri/renderD*"; chk "Hyprland running" "hyprctl version"
hyprctl -j monitors 2>/dev/null | jq -r '.[]|"  monitor \(.name) \(.width)x\(.height)@\(.refreshRate|floor) scale \(.scale)"'
echo "== Network";  chw "Wi-Fi device" "nmcli -t dev | grep -q ':wifi:'"; chw "rfkill not blocking" "! rfkill list | grep -q 'blocked: yes'"
echo "== Bluetooth"; chw "BlueZ adapter (bluetooth.service is off by default: sudo systemctl enable --now bluetooth)" "bluetoothctl list | grep -q Controller"
echo "== Audio";     chk "PipeWire sink" "wpctl status | grep -A8 Sinks | grep -q '[0-9]\\.'"; chw "microphone source" "wpctl status | grep -A8 Sources | grep -q '[0-9]\\.'"
echo "== Input";     chw "touchpad" "libinput list-devices | grep -qi touchpad"; chw "fingerprint reader" "fprintd-list \"$USER\" 2>&1 | grep -qv 'No devices'"
echo "== Camera";    chw "webcam" "v4l2-ctl --list-devices | grep -q video"
echo "== Stripped";  chk "no cups/avahi/ModemManager running" "! systemctl is-active -q cups.socket cups avahi-daemon ModemManager"; chk "journald runtime cap 32M" "systemd-analyze cat-config systemd/journald.conf | grep -q '^RuntimeMaxUse=32M'"
echo "== Power";     chk "power-profiles-daemon" "powerprofilesctl get"; chw "battery present" "ls /sys/class/power_supply/BAT*"
echo "== Memory";    chk "zram swap active" "zramctl | grep -q zram0"; chk "swappiness 180" "[ \"\$(sysctl -n vm.swappiness)\" = 180 ]"
echo "== Snapshots"; chw "snapper config" "snapper -c root list"; chw "grub-btrfsd" "systemctl is-active grub-btrfsd"
echo "== Windows";   chk "dwindle layout" "hyprctl getoption general:layout | grep -q dwindle"; chk "Caelestia shell running" "pgrep -f 'qs .*-c caelestia|quickshell .*-c caelestia' || caelestia shell -s"; chk "Ralie scheme locked" "grep -q '\"name\": \"ralie\"' ~/.local/state/caelestia/scheme.json"
