#!/usr/bin/env bash
# ralie-ramguard: < 12 % available -> compact + SIGSTOP idle non-focused browsers; focus return or > 20 % -> SIGCONT; stands down in game mode.
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/proc/sys/vm" "$t/st"; : > "$t/proc/sys/vm/compact_memory"
mkproc() { mkdir -p "$t/proc/$1"; echo "$2" > "$t/proc/$1/comm"; printf 'Name:\t%s\nPPid:\t%s\nUid:\t%s\t%s\t%s\t%s\n' "$2" "$4" "$3" "$3" "$3" "$3" > "$t/proc/$1/status"; }
mkproc 100 firefox 1000 1; mkproc 101 brave 1000 1; mkproc 102 brave 1000 101; mkproc 103 discord 1000 1; mkproc 200 Hyprland 1000 1
mkproc 300 kitty 1000 1; mkproc 400 firefox 0 1
meminfo() { printf 'MemTotal: 4000000 kB\nMemAvailable: %s kB\n' "$1" > "$t/proc/meminfo"; }
r() { RALIE_PROC=$t/proc RALIE_STATE_DIR=$t/st RALIE_GM_STATE=$t/nogm RALIE_BG_CONF=$t/none RALIE_DRY_RUN=1 RALIE_FOCUS_PID=${FOCUS:-300} bash lib/ralie-ramguard "$@"; }
has() { grep -q "$2" "$t/st/ramguard.actions" && echo "ok   $1" || { echo "FAIL $1"; fail=1; }; }
hasnt() { grep -q "$2" "$t/st/ramguard.actions" && { echo "FAIL $1"; fail=1; } || echo "ok   $1"; }
meminfo 1000000; r tick; hasnt "25 % available: nothing stopped" "STOP"
meminfo 400000; r tick
for x in 100 101 102 103; do has "11 % available: STOP $x" "STOP $x"; done
hasnt "Hyprland / terminal / root process left alone" "STOP \(200\|300\|400\)"
[ "$(cat "$t/proc/sys/vm/compact_memory")" = 1 ] && echo "ok   compact_memory triggered" || { echo "FAIL compact_memory"; fail=1; }
: > "$t/st/ramguard.actions"; meminfo 300000; r tick; hasnt "second tick does not stop them twice" "STOP"
meminfo 500000; r tick; hasnt "12.5 % (hysteresis zone): still stopped, no CONT yet" "CONT"
FOCUS=101 r tick; for x in 100 101 102 103; do has "focus back on brave: CONT $x" "CONT $x"; done
meminfo 400000; FOCUS=300 r tick; : > "$t/st/ramguard.actions"; meminfo 900000; FOCUS=300 r tick
for x in 100 101 102 103; do has "recovered above 20 %: CONT $x" "CONT $x"; done
meminfo 400000; FOCUS=101 r tick; hasnt "focused browser tree is not stopped" "STOP \(101\|102\)"; has "other idle app is" "STOP 103"
r resume; [ ! -s "$t/st/ramguard.stopped" ] && echo "ok   resume empties the list" || { echo "FAIL resume"; fail=1; }
echo on > "$t/gm"; : > "$t/st/ramguard.actions"; meminfo 200000; RALIE_GM_STATE=$t/gm RALIE_PROC=$t/proc RALIE_STATE_DIR=$t/st RALIE_BG_CONF=$t/none RALIE_DRY_RUN=1 RALIE_FOCUS_PID=300 bash lib/ralie-ramguard tick; hasnt "game mode on: guard stands down" "STOP"
exit $fail
