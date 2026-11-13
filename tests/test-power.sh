#!/usr/bin/env bash
# aether-power mode detection against fake /sys/class/power_supply trees (no root, nothing written to /sys).
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mk() { mkdir -p "$t/$1/$2"; echo "$3" > "$t/$1/$2/type"; [ -n "${4:-}" ] && echo "$4" > "$t/$1/$2/online"; return 0; }
check() { local name=$1 want=$2 got; got=$(AETHER_PS_DIR="$t/$name" AETHER_DRY_RUN=1 bash lib/aether-power auto)
  [ "$got" = "$want" ] && echo "ok   $name -> $got" || { echo "FAIL $name: want $want got $got"; fail=1; }; }
mk laptop_ac AC Mains 1;      mk laptop_ac BAT0 Battery;                      check laptop_ac ac
mk laptop_batt AC Mains 0;    mk laptop_batt BAT0 Battery;                    check laptop_batt battery
mk usb_only AC Mains 1;       mk usb_only usb0 USB 0; mk usb_only BAT0 Battery; check usb_only ac        # offline USB must not force battery
mk usb_offline AC Mains 0;    mk usb_offline ucsi USB 1; mk usb_offline BAT0 Battery; check usb_offline battery   # online USB is not mains
mk two_mains ACAD Mains 0;    mk two_mains ADP1 Mains 1; mk two_mains BAT0 Battery; check two_mains ac
mk desktop_none X Unknown;                                                     check desktop_none ac
mkdir -p "$t/empty";                                                           check empty ac
mk bat_only BAT0 Battery;                                                      check bat_only ac       # no mains supply at all: don't guess battery
for m in battery ac; do [ "$(AETHER_PS_DIR=$t/empty AETHER_DRY_RUN=1 bash lib/aether-power $m)" = "$m" ] || { echo "FAIL explicit $m"; fail=1; }; done
AETHER_DRY_RUN=1 bash lib/aether-power bogus >/dev/null 2>&1 && { echo "FAIL: bogus mode accepted"; fail=1; }
exit $fail
