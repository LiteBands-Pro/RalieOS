#!/usr/bin/env bash
# aether-update --snapshot date validation (regex ^[0-9]{4}/[0-9]{2}/[0-9]{2}$ + real calendar date).
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
ok()  { bash lib/aether-update --test-validate "$1" || { echo "FAIL (should accept): '$1'"; fail=1; }; }
bad() { bash lib/aether-update --test-validate "$1" && { echo "FAIL (should reject): '$1'"; fail=1; }; }
ok 2026/11/01; ok 2024/02/29; ok 2026/12/31
bad ""; bad 2026-11-01; bad 2026/1/1; bad 2026/11/01/; bad "2026/11/01 "; bad "2026/11/01
x"; bad 'x/../../etc'; bad '2026/11/01$(id)'; bad '2026/11/01;id'; bad 2026/13/01; bad 2026/02/30; bad 2023/02/29; bad '../2026/11/01'
[ $fail = 0 ] && echo "update-regex: all cases ok"; exit $fail
