#!/usr/bin/env bash
# usage: tools/phone_perf.sh [seconds=300]  Installs APK, launches, captures PERF logcat lines.
cd "$(dirname "$0")/.."
N=${1:-300}; ADB=${ADB:-$HOME/Android/Sdk/platform-tools/adb}
OUT=build/perf_$(date +%Y%m%d_%H%M%S).log
$ADB install -r build/borrowed-seconds-3d-debug.apk || exit 1
$ADB logcat -c
$ADB shell am start -n org.borrowedseconds.threed/com.godot.game.GodotApp >/dev/null
timeout "$N" $ADB logcat -s godot:I | grep --line-buffered PERF | tee "$OUT"
echo "saved $OUT"
