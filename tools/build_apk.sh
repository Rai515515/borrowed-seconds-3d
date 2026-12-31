#!/usr/bin/env bash
# Export a debug APK. This script never uploads or replaces an installed app.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
KEYSTORE="${BS3D_KEYSTORE:-$HOME/.config/bs3d/debug.keystore}"
[ -f "$KEYSTORE" ] || { echo "No signing key at $KEYSTORE. Run tools/setup_android.sh (or set BS3D_KEYSTORE)."; exit 1; }
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER="${BS3D_KEY_ALIAS:-androiddebugkey}"
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="${BS3D_KEY_PASS:-android}"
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
for t in apksigner aapt2 zipalign python3; do
  command -v "$t" >/dev/null || { echo "Missing $t: run tools/setup_android.sh"; exit 1; }
done
apksigner verify --verbose --print-certs "$APK" | grep -E '^Verifies|scheme|certificate SHA-256'
aapt2 dump badging "$APK" | grep -E "^package|[Ss]dkVersion|uses-permission|native-code|debuggable"
zipalign -c -p 4 "$APK"
python3 tools/check_apk_16k.py "$APK"
sha256sum "$APK"
ls -lh "$APK"
echo "Debug export only. Android manifest and real-device checks remain mandatory."
