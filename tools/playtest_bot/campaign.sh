#!/usr/bin/env bash
# The bot plays all 12 missions in order, on one isolated save.
# Usage: campaign.sh [name dodge jitter seed profile]; profiles in five_styles.sh.
# A false clear, missing report or timeout stops the campaign. Engine errors are
# retained as a strict QA failure even if the game reports a clear.
set -uo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/bot_runs
name=${1:-mid}; d=${2:-0.75}; j=${3:-0.06}; s=${4:-7}; style=${5:-balanced}
godot_bin=${GODOT_BIN:-godot}
run=$(mktemp -d "$PWD/build/bot_runs/campaign_${name}_${s}_XXXXXX") || exit 2
save="$run/campaign.save"
mkdir -p "$run/user"
echo "CAMPAIGN_RUN_DIR $run profile=$style seed=$s"
strict=0
count=0
total=0
for m in ${BOT_LIST:-1 2 3 6 7 8 9 10 4 11 12 5}; do
  total=$((total+1))
  out="$run/m$m.json"
  code=0
  XDG_DATA_HOME="$run/user" BOT_SAVE="$save" BOT_MISSION="$m" BOT_DODGE="$d" BOT_JITTER="$j" BOT_SEED="$s" BOT_STYLE="$style" BOT_MAXT="${BOT_MAXT:-1200}" BOT_REPORT="$out" timeout "${BOT_WALL_TIMEOUT:-900}" "$godot_bin" --headless --fixed-fps 60 res://tools/playtest_bot/bot.tscn > "$out.log" 2>&1 || code=$?
  if grep -qE 'ERROR|Parse Error|FELL_OUT|CLOCKER_FELL' "$out.log"; then
    strict=1
    grep -E 'ERROR|Parse Error|FELL_OUT|CLOCKER_FELL' "$out.log" | sort | uniq -c | head -10 || true
  fi
  if ! python3 - "$out" "$m" "$style" "$s" "$code" <<'PYREPORT'
import json, sys
from pathlib import Path
p, mission, style, seed, code = sys.argv[1:]
if not Path(p).is_file():
    print(style, seed, "M"+mission, "FAIL no report", "exit", code, flush=True)
    sys.exit(1)
try:
    r = json.loads(Path(p).read_text())
except (OSError, ValueError) as e:
    print(style, seed, "M"+mission, "FAIL invalid report", str(e), flush=True)
    sys.exit(1)
clear = bool(r.get("mission_clear") and r.get("saved_clear")) and r.get("mission_id") == mission
if mission == "5":
    clear = clear and bool(r.get("ending_restored")) and len(r.get("ending_films", [])) >= 2
print(style, seed, "M"+mission, "clear", clear, "time", r.get("time_s"),
      "deaths", r.get("deaths"), "hurt", int(r.get("damage_taken", 0)),
      "rank", r.get("clear_stats", {}).get("grade"), "borrowed", r.get("borrowed"),
      "bank", r.get("bank"), "lv", sum(r.get("levels", {}).values()),
      "fell", r.get("clocker_fell"), "stuck_s", round(r.get("stuck_player_s",0),1),
      "enemy_stuck", len(r.get("enemy_stuck_reports", [])), "switches", r.get("weapon_switches"),
      "ending_restored", r.get("ending_restored"), "exit", code, flush=True)
sys.exit(0 if clear and code == "0" else 1)
PYREPORT
  then
    echo "CAMPAIGN FAIL $style stopped after $count clear(s), mission $m, logs: $run"
    exit 1
  fi
  count=$((count+1))
done
if [ "$strict" -ne 0 ]; then
  echo "CAMPAIGN QA FAIL $style $count/$total game clears; engine/fall errors, logs: $run"
  exit 1
fi
echo "CAMPAIGN PASS $style $count/$total game clears, logs: $run"
