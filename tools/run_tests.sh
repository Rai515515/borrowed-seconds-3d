#!/usr/bin/env bash
# Headless smoke (every scene under levels/ + tests/perf, 120 frames) + unit tests + scripted sims.
# Non-zero exit on any error line / failed check.
cd "$(dirname "$0")/.."
LOG=$(mktemp); FAIL=0
godot --headless --import >/dev/null 2>&1
for s in $(find levels tests -name '*.tscn' -not -path 'tests/sim/*' 2>/dev/null | sort); do
  echo "== load $s"
  timeout 120 godot --headless --quit-after 120 "res://$s" >"$LOG" 2>&1
  if grep -qE "ERROR|SCRIPT ERROR|Parse Error" "$LOG"; then grep -E "ERROR|Parse Error" "$LOG" | head -5; FAIL=1; fi
done
for u in $(ls tests/unit/*.gd 2>/dev/null); do
  echo "== unit $u"
  timeout 60 godot --headless --script "res://$u" >"$LOG" 2>&1 || FAIL=1
  if grep -qE "ERROR|FAIL" "$LOG"; then grep -E "ERROR|FAIL" "$LOG" | head -5; FAIL=1; fi
done
for s in $(find tests/sim -name '*.tscn' 2>/dev/null | sort); do
  echo "== sim $s"
  timeout 240 godot --headless --fixed-fps 60 "res://$s" >"$LOG" 2>&1 || FAIL=1
  grep -E "^SIM|FAIL|SCRIPT ERROR" "$LOG" | head -8
  grep -q "^SIM PASS" "$LOG" || FAIL=1
  grep -qE "SCRIPT ERROR|Parse Error" "$LOG" && { echo "  script error in $s"; FAIL=1; }
done
# camera gate: a bot plays 150 s; the Debtor must be hidden <= 2 % of the time, arm pulled in <= 12 %
echo "== camera meter"
FADE_IGNORE=2.2 timeout 400 godot --headless --fixed-fps 60 res://tools/camera_check/occl.tscn >"$LOG" 2>&1
line=$(grep "^OCC FINAL" "$LOG"); echo "  $line"
echo "$line" | awk '{split($3,a,"[=%]"); split($4,b,"[=%]"); exit !($1=="OCC" && a[2]+0<=2.0 && b[2]+0<=12.0)}' || { echo "  camera gate FAILED"; FAIL=1; }
# camera scans (H16): hub every zone <= 2.0 %; Mission 1 at or below its recorded baseline
echo "== camscan hub"
SCAN=hub timeout 300 godot --headless --fixed-fps 60 res://tools/camera_check/camscan.tscn >"$LOG" 2>&1
grep "^SCAN " "$LOG" | sed 's/^/  /'
awk '/^SCAN /{for(i=1;i<=NF;i++) if ($i ~ /^blocked=/){split($i,a,"="); split(a[2],b,"%"); if (b[1]+0 > 2.0) bad=1; n++}} END{exit (bad || n < 2)}' "$LOG" || { echo "  camscan hub FAILED"; FAIL=1; }
echo "== camscan mission 1"
timeout 300 godot --headless --fixed-fps 60 res://tools/camera_check/camscan.tscn >"$LOG" 2>&1
grep "^SCAN " "$LOG" | sed 's/^/  /'
awk '/^SCAN /{z=$2; lim=(z=="start"?2.0:(z=="a1"?2.2:(z=="alley1"?2.6:(z=="a2"?2.0:(z=="alley2"?1.4:0.8))))); for(i=1;i<=NF;i++) if ($i ~ /^blocked=/){split($i,a,"="); split(a[2],b,"%"); if (b[1]+0 > lim) bad=1; n++}} END{exit (bad || n < 6)}' "$LOG" || { echo "  camscan mission FAILED"; FAIL=1; }
[ $FAIL = 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit $FAIL
