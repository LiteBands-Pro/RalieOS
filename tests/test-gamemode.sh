#!/usr/bin/env bash
# ralie-gamemode: on saves + sets, off restores exactly, double-on keeps the original values, background apps are suspended and
# resumed, the game's tree and the whitelist are never touched (fake sysfs + fake /proc, nothing real is touched).
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
p=$t/sys/devices/system/cpu/cpufreq/policy0; mkdir -p "$p" "$t/sys/devices/system/cpu/intel_pstate" "$t/sys/class/drm/card0/device" "$t/sys/class/drm/card1/device" "$t/sys/kernel/mm/transparent_hugepage" "$t/proc/sys/vm"
echo "performance powersave" > "$p/scaling_available_governors"; echo powersave > "$p/scaling_governor"; echo balance_performance > "$p/energy_performance_preference"
echo 1 > "$t/sys/devices/system/cpu/intel_pstate/no_turbo"; echo 0x1002 > "$t/sys/class/drm/card0/device/vendor"; echo auto > "$t/sys/class/drm/card0/device/power_dpm_force_performance_level"
echo 0x8086 > "$t/sys/class/drm/card1/device/vendor"; echo 350 > "$t/sys/class/drm/card1/gt_min_freq_mhz"; echo 1250 > "$t/sys/class/drm/card1/gt_RP0_freq_mhz"
echo "always [madvise] never" > "$t/sys/kernel/mm/transparent_hugepage/enabled"
echo 180 > "$t/proc/sys/vm/swappiness"; echo 20 > "$t/proc/sys/vm/compaction_proactiveness"; : > "$t/proc/sys/vm/compact_memory"; : > "$t/proc/sys/vm/drop_caches"
# fake processes: pid name uid ppid
mkproc() { mkdir -p "$t/proc/$1"; echo "$2" > "$t/proc/$1/comm"; printf 'Name:\t%s\nPPid:\t%s\nUid:\t%s\t%s\t%s\t%s\n' "$2" "$4" "$3" "$3" "$3" "$3" > "$t/proc/$1/status"; }
mkproc 100 firefox 1000 1; mkproc 101 discord 1000 1; mkproc 102 spotify 1000 1; mkproc 103 steamwebhelper 1000 1; mkproc 104 brave 1000 1
mkproc 200 Hyprland 1000 1; mkproc 201 pipewire 1000 1; mkproc 202 gamescope 1000 1; mkproc 203 java 1000 1; mkproc 204 wineserver 1000 1
mkproc 300 mygame.exe 1000 1; mkproc 301 chrome 1000 300        # a browser child of the game: protected
mkproc 400 firefox 0 1                                              # root-owned: never touched
g() { RALIE_SYS=$t/sys RALIE_PROC=$t/proc RALIE_STATE=$t/state RALIE_BG_CONF=$t/none RALIE_DRY_RUN=1 bash lib/ralie-gamemode "$@"; }
ck() { [ "$(cat "$2")" = "$3" ] && echo "ok   $1" || { echo "FAIL $1: got '$(cat "$2")' want '$3'"; fail=1; }; }
has() { grep -q "$2" "$t/state.actions" && echo "ok   $1" || { echo "FAIL $1"; fail=1; }; }
hasnt() { grep -q "$2" "$t/state.actions" && { echo "FAIL $1"; fail=1; } || echo "ok   $1"; }
g on 300
ck "governor"  "$p/scaling_governor" performance;  ck "EPP" "$p/energy_performance_preference" performance
ck "turbo on"  "$t/sys/devices/system/cpu/intel_pstate/no_turbo" 0
ck "amd gpu"   "$t/sys/class/drm/card0/device/power_dpm_force_performance_level" high
ck "intel gt_min_freq = RP0" "$t/sys/class/drm/card1/gt_min_freq_mhz" 1250
ck "THP always" "$t/sys/kernel/mm/transparent_hugepage/enabled" always
ck "compaction_proactiveness 0" "$t/proc/sys/vm/compaction_proactiveness" 0
ck "compact_memory triggered" "$t/proc/sys/vm/compact_memory" 1; ck "drop_caches=2 (slab only)" "$t/proc/sys/vm/drop_caches" 2
ck "swappiness untouched (zram needs it high)" "$t/proc/sys/vm/swappiness" 180
for x in "100 firefox" "101 discord" "102 spotify" "103 steamwebhelper" "104 brave"; do has "STOP ${x#* }" "STOP $x"; done
for x in 200 201 202 203 204 300 301 400; do hasnt "pid $x not stopped" "STOP $x "; done
[ "$(g status)" = on ] && echo "ok   status on" || { echo "FAIL status on"; fail=1; }
g on; g off
for x in 100 101 102 103 104; do has "CONT $x" "CONT $x"; done
ck "restore governor" "$p/scaling_governor" powersave; ck "restore EPP" "$p/energy_performance_preference" balance_performance
ck "restore turbo" "$t/sys/devices/system/cpu/intel_pstate/no_turbo" 1; ck "restore amd gpu" "$t/sys/class/drm/card0/device/power_dpm_force_performance_level" auto
ck "restore intel gt_min_freq" "$t/sys/class/drm/card1/gt_min_freq_mhz" 350
ck "restore THP = madvise" "$t/sys/kernel/mm/transparent_hugepage/enabled" madvise
ck "restore compaction_proactiveness (double-on kept original)" "$t/proc/sys/vm/compaction_proactiveness" 20
[ "$(g status)" = off ] && echo "ok   status off" || { echo "FAIL status off"; fail=1; }
g off && echo "ok   off twice is harmless" || { echo "FAIL off twice"; fail=1; }
printf 'SUSPEND_APPS="firefox"\nKEEP_APPS="firefox"\n' > "$t/bg.conf"
RALIE_SYS=$t/sys RALIE_PROC=$t/proc RALIE_STATE=$t/state RALIE_BG_CONF=$t/bg.conf RALIE_DRY_RUN=1 bash lib/ralie-gamemode on; hasnt "KEEP_APPS in the config wins" "STOP 100 "; g off
g bogus >/dev/null 2>&1 && { echo "FAIL bogus accepted"; fail=1; }
exit $fail
