#!/usr/bin/env bash
# Headless smoke, unit, simulation and camera checks. Preserve each case's log.
set -u
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
MULT="${BS3D_TEST_TIMEOUT_MULT:-1}"
JOBS="${BS3D_TEST_JOBS:-1}"
if ! [[ "$MULT" =~ ^([1-9]|10)$ && "$JOBS" =~ ^[1-4]$ ]]; then
  echo "timeout multiplier must be 1..10, jobs 1..4"; exit 2
fi
LOG_DIR="${BS3D_TEST_LOG_DIR:-$(mktemp -d)}"
mkdir -p "$LOG_DIR"; LOG_DIR="$(realpath "$LOG_DIR")"
FAIL=0
echo "Test logs: $LOG_DIR"
if ! "$GODOT_BIN" --headless --import >"$LOG_DIR/import.log" 2>&1 || grep -qE 'ERROR|Parse Error' "$LOG_DIR/import.log"; then
  # On a fresh checkout Godot can request the theme before its font has imported.
  # Preserve first-pass errors, then require a clean repeat.
  echo "First import reported errors; retrying once (log retained)."
  if ! "$GODOT_BIN" --headless --import >"$LOG_DIR/import-retry.log" 2>&1 || grep -qE 'ERROR|Parse Error' "$LOG_DIR/import-retry.log"; then
    echo "Import failed: $LOG_DIR/import-retry.log"; exit 1
  fi
fi
run_case() {
  local kind="$1" path="$2" seconds="$3" log rc=0
  local name="${path//\//_}"
  log="$LOG_DIR/$name.log"
  mkdir -p "$LOG_DIR/user/$name"
  local -a args=(--headless)
  case "$kind" in
    load) args+=(--quit-after 120 "res://$path");;
    unit) args+=(--script "res://$path");;
    sim) args+=(--fixed-fps 60 "res://$path");;
  esac
  XDG_DATA_HOME="$LOG_DIR/user/$name" timeout "$((seconds * MULT))" "$GODOT_BIN" "${args[@]}" >"$log" 2>&1 || rc=$?
  if [ "$rc" -ne 0 ] || grep -qE 'ERROR|Parse Error|(^|[[:space:]])FAIL([[:space:]]|$)' "$log" || { [[ "$kind" == sim ]] && ! grep -q '^SIM PASS' "$log"; }; then
    echo "== $kind $path : FAIL (exit=$rc)"
    grep -E 'ERROR|Parse Error|FAIL|^SIM' "$log" | head -10
    return 1
  fi
  echo "== $kind $path : PASS"
}
pids=()
queue_case() {
  run_case "$@" &
  pids+=("$!")
  if (( ${#pids[@]} >= JOBS )); then
    wait "${pids[0]}" || FAIL=1
    pids=("${pids[@]:1}")
  fi
}
flush_cases() {
  local pid
  for pid in "${pids[@]}"; do wait "$pid" || FAIL=1; done
  pids=()
}
while IFS= read -r s; do queue_case load "$s" 120; done < <(find levels tests -name '*.tscn' -not -path 'tests/sim/*' | sort)
flush_cases
while IFS= read -r u; do queue_case unit "$u" 60; done < <(find tests/unit -maxdepth 1 -name '*.gd' | sort)
flush_cases
while IFS= read -r s; do
  # These are deliberately long full-mission/stress suites (thousands of
  # physics frames across several levels). Preserve every test; allow them
  # enough wall time on CPU-only/contended CI rather than silently shortening
  # the exercise or reporting a false gameplay failure at 240 s.
  case "$s" in
    *sim_acts.tscn|*sim_abuse.tscn) queue_case sim "$s" 600;;
    *) queue_case sim "$s" 240;;
  esac
done < <(find tests/sim -name '*.tscn' | sort)
flush_cases
check_camera_log() {
  if grep -qE 'ERROR|Parse Error|FAIL' "$LOG"; then
    grep -E 'ERROR|Parse Error|FAIL' "$LOG" | head -10
    FAIL=1
  fi
}
# camera gate: a bot plays 150 s; the Debtor must be hidden <= 2 % of the time, arm pulled in <= 12 %
echo "== camera meter"
LOG="$LOG_DIR/camera-meter.log"
FADE_IGNORE=2.2 timeout "$((400 * MULT))" "$GODOT_BIN" --headless --fixed-fps 60 res://tools/camera_check/occl.tscn >"$LOG" 2>&1 || FAIL=1
check_camera_log
line=$(grep "^OCC FINAL" "$LOG"); echo "  $line"
echo "$line" | awk '{split($3,a,"[=%]"); split($4,b,"[=%]"); exit !($1=="OCC" && a[2]+0<=2.0 && b[2]+0<=12.0)}' || { echo "  camera gate FAILED"; FAIL=1; }
# camera scans (H16): hub every zone <= 2.0 %; Mission 1 at or below its recorded baseline
echo "== camscan hub"
LOG="$LOG_DIR/camscan-hub.log"
SCAN=hub timeout "$((300 * MULT))" "$GODOT_BIN" --headless --fixed-fps 60 res://tools/camera_check/camscan.tscn >"$LOG" 2>&1 || FAIL=1
check_camera_log
grep "^SCAN " "$LOG" | sed 's/^/  /'
awk '/^SCAN /{for(i=1;i<=NF;i++) if ($i ~ /^blocked=/){split($i,a,"="); split(a[2],b,"%"); if (b[1]+0 > 2.0) bad=1; n++}} END{exit (bad || n < 2)}' "$LOG" || { echo "  camscan hub FAILED"; FAIL=1; }
echo "== camscan mission 1"
LOG="$LOG_DIR/camscan-mission1.log"
timeout "$((300 * MULT))" "$GODOT_BIN" --headless --fixed-fps 60 res://tools/camera_check/camscan.tscn >"$LOG" 2>&1 || FAIL=1
check_camera_log
grep "^SCAN " "$LOG" | sed 's/^/  /'
awk '/^SCAN /{z=$2; lim=(z=="start"?2.0:(z=="a1"?2.2:(z=="alley1"?2.6:(z=="a2"?2.0:(z=="alley2"?1.4:0.8))))); for(i=1;i<=NF;i++) if ($i ~ /^blocked=/){split($i,a,"="); split(a[2],b,"%"); if (b[1]+0 > lim) bad=1; n++}} END{exit (bad || n < 6)}' "$LOG" || { echo "  camscan mission FAILED"; FAIL=1; }
[ $FAIL = 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit $FAIL
