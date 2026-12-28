#!/usr/bin/env bash
# Export a debug APK. This script never uploads or replaces an installed app.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
mkdir -p build
LOG=build/android-build.log
if ! "$GODOT_BIN" --headless --import >"$LOG" 2>&1; then
  echo "Import failed; see $LOG"; exit 1
fi
"$GODOT_BIN" --headless --export-debug Android build/borrowed-seconds-3d-debug.apk >>"$LOG" 2>&1
if grep -Eq 'ERROR|Parse Error' "$LOG"; then
  echo "Build has error output; see $LOG. Do not distribute it."; exit 1
fi
APK=build/borrowed-seconds-3d-debug.apk
unzip -tq "$APK"
if command -v apksigner >/dev/null; then
  apksigner verify --verbose "$APK"
else
  echo "Warning: add Android SDK build-tools to PATH and verify the APK signature."
fi
if command -v aapt2 >/dev/null; then
  aapt2 dump badging "$APK"
else
  echo "Warning: use aapt2 to check package, version and required features before install."
fi
if command -v zipalign >/dev/null; then
  zipalign -c -P 16 4 "$APK"
else
  echo "Warning: use zipalign -c -P 16 4 to check APK alignment."
fi
sha256sum "$APK"
ls -lh "$APK"
echo "Debug export only. Android manifest and real-device checks remain mandatory."
