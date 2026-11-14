#!/usr/bin/env bash
# Run inside the booted Aether session (after ~60 s idle). Prints PASS/FAIL against the targets.
ram=$(free -m | awk '/Mem:/{print $3}')
boot=$(systemd-analyze | awk -F' = ' '/Startup finished/{print $2}' | sed 's/s$//' | awk '{print $1}')
cpu=$(top -bn2 -d5 | awk '/^%Cpu/{v=100-$8} END{print v}')
echo "RAM used:  ${ram} MB  (hard limit < 500: $([ "$ram" -lt 500 ] && echo PASS || echo FAIL); goal 350: $([ "$ram" -le 350 ] && echo MET || echo not-yet))"
echo "Boot time: ${boot}    (target < 15 s)           $(awk -v b="${boot:-99}" 'BEGIN{print (b<15)?"PASS":"FAIL"}')"
echo "Idle CPU:  ${cpu}%    (target < 1%)             $(awk -v c="${cpu:-99}" 'BEGIN{print (c<1)?"PASS":"FAIL"}')"
echo; echo "Top PSS consumers:"; { command -v smem >/dev/null && smem -rtk || ps -eo rss,comm --sort=-rss | awk 'NR==1{next} {printf "%7.1f MB  %s\n",$1/1024,$2}'; } 2>/dev/null | head -12   # smem is AUR-only: ps RSS fallback
echo; echo "Idle wakeups (should be quiet): run  sudo perf stat -a -e task-clock sleep 30"
