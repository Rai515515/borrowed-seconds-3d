#!/usr/bin/env bash
# Headless bot playtests of Mission 1 (or BOT_MISSION=2..5). Prints one line per run + writes build/bot_runs/*.json.
# Usage: tools/playtest_bot/run_bots.sh   (about 1-2 min per run on the laptop)
cd "$(dirname "$0")/../.."
mkdir -p build/bot_runs
for cfg in "mid:0.75:0.06:7" "mid:0.75:0.06:31" "mid:0.75:0.06:53" "good:0.95:0.03:11" "casual:0.5:0.1:5"; do
  IFS=: read name d j s <<< "$cfg"
  out="$PWD/build/bot_runs/m${BOT_MISSION:-1}_${name}_${s}.json"
  BOT_DODGE=$d BOT_JITTER=$j BOT_SEED=$s BOT_MAXT=900 BOT_REPORT="$out" timeout 900 godot --headless --fixed-fps 60 res://tools/playtest_bot/bot.tscn > /dev/null 2>&1
  python3 -c "import json;r=json.load(open('$out'));print('$name seed $s', 'clear', r['mission_clear'], 'time', r['time_s'], 'arena_s', r['arena_times'], 'deaths', r['deaths'], 'best', r['best_rank'], 'perfect', r['perfect_dodges'], 'wrong_move', len(r['intent_mismatch']), 'rank', r['clear_stats'].get('grade'), 'chips', r['clear_stats'].get('chips'), 'debt', r['clear_stats'].get('debt'), 'arena_deaths', r['arena_deaths'])"
done
