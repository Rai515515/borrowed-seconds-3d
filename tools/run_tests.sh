#!/usr/bin/env bash
# Headless smoke + unit tests. Non-zero exit on any error line.
cd "$(dirname "$0")/.."
LOG=$(mktemp); FAIL=0
godot --headless --import >/dev/null 2>&1
for s in $(find levels tests -name '*.tscn' 2>/dev/null | sort); do
  echo "== load $s"
  timeout 120 godot --headless --quit-after 120 "res://$s" >"$LOG" 2>&1
  if grep -qE "ERROR|SCRIPT ERROR|Parse Error" "$LOG"; then grep -E "ERROR|Parse Error" "$LOG" | head -5; FAIL=1; fi
done
for u in $(ls tests/unit/*.gd 2>/dev/null); do
  echo "== unit $u"
  godot --headless --script "res://$u" >"$LOG" 2>&1 || FAIL=1
  grep -qE "ERROR|FAIL" "$LOG" && { grep -E "ERROR|FAIL" "$LOG" | head -5; FAIL=1; }
done
[ $FAIL = 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit $FAIL
