#!/usr/bin/env bash
# aether-gamemode: on saves + sets, off restores exactly, double-on keeps the original values (fake sysfs, nothing real is touched).
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
p=$t/sys/devices/system/cpu/cpufreq/policy0; mkdir -p "$p" "$t/sys/devices/system/cpu/intel_pstate" "$t/sys/class/drm/card0/device" "$t/proc/sys/vm"
echo "performance powersave" > "$p/scaling_available_governors"; echo powersave > "$p/scaling_governor"; echo balance_power > "$p/energy_performance_preference"
echo 1 > "$t/sys/devices/system/cpu/intel_pstate/no_turbo"; echo 0x1002 > "$t/sys/class/drm/card0/device/vendor"; echo auto > "$t/sys/class/drm/card0/device/power_dpm_force_performance_level"; echo 60 > "$t/proc/sys/vm/swappiness"
g() { AETHER_SYS=$t/sys AETHER_PROC=$t/proc AETHER_STATE=$t/state AETHER_DRY_RUN=1 bash lib/aether-gamemode "$@"; }
ck() { [ "$(cat "$2")" = "$3" ] && echo "ok   $1" || { echo "FAIL $1: got '$(cat "$2")' want '$3'"; fail=1; }; }
g on
ck "governor"  "$p/scaling_governor" performance;  ck "EPP" "$p/energy_performance_preference" performance
ck "turbo on"  "$t/sys/devices/system/cpu/intel_pstate/no_turbo" 0
ck "amd gpu"   "$t/sys/class/drm/card0/device/power_dpm_force_performance_level" high; ck "swappiness" "$t/proc/sys/vm/swappiness" 10
[ "$(g status)" = on ] && echo "ok   status on" || { echo "FAIL status on"; fail=1; }
g on; g off
ck "restore governor" "$p/scaling_governor" powersave; ck "restore EPP" "$p/energy_performance_preference" balance_power
ck "restore turbo" "$t/sys/devices/system/cpu/intel_pstate/no_turbo" 1; ck "restore gpu" "$t/sys/class/drm/card0/device/power_dpm_force_performance_level" auto
ck "restore swappiness (double-on kept original)" "$t/proc/sys/vm/swappiness" 60
[ "$(g status)" = off ] && echo "ok   status off" || { echo "FAIL status off"; fail=1; }
g bogus >/dev/null 2>&1 && { echo "FAIL bogus accepted"; fail=1; }
exit $fail
