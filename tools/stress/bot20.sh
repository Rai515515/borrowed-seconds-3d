#!/usr/bin/env bash
# Stress P4.2: Mission 1 bot 20 times, 4 at a time. Prints clear rate, time, deaths and engine errors/warnings.
cd "$(dirname "$0")/../.."
out=build/bot_runs/stress; mkdir -p "$out"
run() { # name dodge jitter seed
	BOT_DODGE=$2 BOT_JITTER=$3 BOT_SEED=$4 BOT_MAXT=900 BOT_REPORT="$PWD/$out/$1_$4.json" \
		timeout 900 godot --headless --fixed-fps 60 res://tools/playtest_bot/bot.tscn > "$out/$1_$4.log" 2>&1
}
i=0
for cfg in mid:0.75:0.06:{7,31,53,61,67,71,73,79} good:0.95:0.03:{11,13,17,19,23,29} casual:0.5:0.1:{5,37,41,43,47,59}; do
	IFS=: read -r n d j s <<< "$cfg"
	run "$n" "$d" "$j" "$s" &
	i=$((i+1)); [ $((i % 4)) = 0 ] && wait
done
wait
python3 - "$out" <<'P'
import json, glob, sys, re, os, collections
rows = []
for f in sorted(glob.glob(sys.argv[1] + "/*.json")):
    r = json.load(open(f)); rows.append((os.path.basename(f)[:-5], r))
for n, r in rows:
    print("%-10s clear=%-5s time=%6.1f deaths=%2d grade=%s" % (n, r["mission_clear"], r["time_s"], r["deaths"], r["clear_stats"].get("grade")))
ok = [r for _, r in rows if r["mission_clear"]]
ts = sorted(r["time_s"] for r in ok)
print("runs=%d clear=%d median_time=%.1f max_time=%.1f deaths_total=%d deaths_max=%d" % (len(rows), len(ok), ts[len(ts)//2], ts[-1],
    sum(r["deaths"] for _, r in rows), max(r["deaths"] for _, r in rows)))
c = collections.Counter()
for f in glob.glob(sys.argv[1] + "/*.log"):
    for line in open(f, errors="replace"):
        if re.match(r"\s*(SCRIPT ERROR|ERROR|WARNING)", line):
            c[re.sub(r"\d+", "N", line.strip())] += 1
print("engine errors/warnings (count  message):", "none" if not c else "")
for m, k in c.most_common(12):
    print("  %4d  %s" % (k, m[:170]))
P
