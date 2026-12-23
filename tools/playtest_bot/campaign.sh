#!/usr/bin/env bash
# The bot plays the whole game in order on one save: earns, buys, fights on. One line per mission.
# Usage: tools/playtest_bot/campaign.sh [name dodge jitter seed]
cd "$(dirname "$0")/../.."
mkdir -p build/bot_runs
name=${1:-mid}; d=${2:-0.75}; j=${3:-0.06}; s=${4:-7}
save="$PWD/build/bot_runs/campaign_${name}_${s}.save"; rm -f "$save"
for m in ${BOT_LIST:-1 2 3 6 7 8 9 10 4 11 12 5}; do
  out="$PWD/build/bot_runs/campaign_${name}_${s}_m$m.json"
  BOT_SAVE="$save" BOT_MISSION=$m BOT_DODGE=$d BOT_JITTER=$j BOT_SEED=$s BOT_MAXT=1200 BOT_REPORT="$out" timeout 900 godot --headless --fixed-fps 60 res://tools/playtest_bot/bot.tscn > "$out.log" 2>&1
  python3 -c "import json;r=json.load(open('$out'));print('$name $s', 'M$m', 'clear', r['mission_clear'], 'time', r['time_s'], 'deaths', r['deaths'], 'hurt', int(r['damage_taken']), 'rank', r['clear_stats'].get('grade'), 'borrowed', r.get('borrowed'), 'bank', r['bank'], 'lv', sum(r.get('levels',{}).values()), 'fell', r['clocker_fell'], 'stuck_s', round(r['stuck_player_s'],1), 'enemy_stuck', len(r['enemy_stuck_reports']))"
  grep -hE "SCRIPT ERROR|FELL_OUT" "$out.log" | sort | uniq -c | head -5
done
