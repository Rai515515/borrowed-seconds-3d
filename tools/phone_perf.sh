#!/usr/bin/env bash
# usage: tools/phone_perf.sh [seconds]
# Installs the debug APK on a USB-connected phone, starts it, records the game's BS3D_PERF lines until Ctrl+C
# (or for [seconds]), saves them under build/perf/ and prints a summary per place.
cd "$(dirname "$0")/.."
N=${1:-0}
ADB=${ADB:-$(command -v adb || echo "$HOME/Android/Sdk/platform-tools/adb")}
APK=build/borrowed-seconds-3d-debug.apk
[ -x "$ADB" ] || { echo "No adb found ($ADB). Install Android platform-tools or set ADB=/path/to/adb."; exit 1; }
if ! "$ADB" devices 2>/dev/null | grep -qE $'\tdevice$'; then
	echo "No phone found. Plug it in with USB, turn on USB debugging, tap 'Allow' on the phone, then run this again."
	exit 1
fi
[ -f "$APK" ] || { echo "No APK at $APK. Build it first: tools/build_apk.sh"; exit 1; }
"$ADB" install -r "$APK" || exit 1
mkdir -p build/perf
OUT=build/perf/perf_$(date +%Y%m%d_%H%M%S).log
"$ADB" logcat -c
"$ADB" shell am start -n org.borrowedseconds.threed/com.godot.game.GodotApp >/dev/null
echo "Recording. Play the game, then press Ctrl+C here."
trap : INT
LIMIT=(); [ "$N" -gt 0 ] && LIMIT=(timeout "$N")
"${LIMIT[@]}" "$ADB" logcat -s godot:I | grep --line-buffered BS3D_PERF | { trap '' INT; tee "$OUT"; }
echo
echo "Saved $OUT"
awk '/BS3D_PERF/ {
	delete v; for (i = 1; i <= NF; i++) if (split($i, kv, "=") == 2) v[kv[1]] = kv[2]
	p = v["place"]; n[p]++; sum[p] += v["avg"]
	if (!(p in low) || v["low"] + 0 < low[p]) low[p] = v["low"] + 0
	if (v["draws"] + 0 > draws[p]) draws[p] = v["draws"] + 0
	if (v["enemies"] + 0 > en[p]) en[p] = v["enemies"] + 0
}
END {
	if (length(n) == 0) { print "No BS3D_PERF lines were captured (is this a debug APK? did you play for 5 s or more?)"; exit }
	printf "%-12s %8s %8s %8s %10s %8s\n", "place", "samples", "avg fps", "low fps", "max draws", "enemies"
	for (p in n) printf "%-12s %8d %8.1f %8.1f %10d %8d\n", p, n[p], sum[p] / n[p], low[p], draws[p], en[p]
}' "$OUT"
