#!/usr/bin/env bash
# One-time Android toolchain setup on Ubuntu 24.04, then tools/build_apk.sh. Safe to run again.
# Uses Ubuntu's Android tools (not Google's SDK) and Godot's official export templates, checksum-verified.
set -euo pipefail
VER=4.7.2
TEMPLATES="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VER.stable"
SDK="${ANDROID_SDK_SHIM:-$HOME/.local/share/bs3d-android-sdk}"
SETTINGS="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.7.tres"
KEYSTORE="${BS3D_KEYSTORE:-$HOME/.config/bs3d/debug.keystore}"

need=()
for p in zipalign:zipalign apksigner:apksigner aapt:aapt2 adb:adb openjdk-17-jdk-headless:keytool unzip:unzip curl:curl; do
  command -v "${p#*:}" >/dev/null || need+=("${p%:*}")
done
if ((${#need[@]})); then
  SUDO=""; [ "$(id -u)" = 0 ] || SUDO=sudo
  $SUDO apt-get update && $SUDO apt-get install -y "${need[@]}"
fi

if [ ! -f "$TEMPLATES/android_debug.apk" ]; then
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  base="https://github.com/godotengine/godot/releases/download/$VER-stable"
  tpz="Godot_v$VER-stable_export_templates.tpz"
  curl -fL -o "$tmp/$tpz" "$base/$tpz"            # about 1.2 GB
  curl -fL -o "$tmp/sums" "$base/SHA512-SUMS.txt"
  (cd "$tmp" && grep " $tpz\$" sums | sha512sum -c -)
  mkdir -p "$TEMPLATES"
  unzip -oj "$tmp/$tpz" templates/android_debug.apk templates/android_release.apk templates/version.txt -d "$TEMPLATES"
fi

# Godot wants the folder layout of Google's SDK.
mkdir -p "$SDK/platform-tools" "$SDK/build-tools/34.0.0"
ln -sf "$(command -v adb)" "$SDK/platform-tools/adb"
ln -sf "$(command -v apksigner)" "$SDK/build-tools/34.0.0/apksigner"
ln -sf "$(command -v zipalign)" "$SDK/build-tools/34.0.0/zipalign"

# The signing identity lives outside the repository. Keep a copy: a new key means uninstalling the game first.
if [ ! -f "$KEYSTORE" ]; then
  mkdir -p "$(dirname "$KEYSTORE")"
  keytool -genkeypair -v -keystore "$KEYSTORE" -storepass android -keypass android -alias androiddebugkey \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
  chmod 600 "$KEYSTORE"
  echo "NEW signing key made at $KEYSTORE. Back it up somewhere private."
fi

JAVA_HOME_DIR="$(dirname "$(dirname "$(readlink -f "$(command -v keytool)")")")"
if [ ! -f "$SETTINGS" ]; then
  mkdir -p "$(dirname "$SETTINGS")"
  printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$SETTINGS"
fi
for kv in "android_sdk_path=$SDK" "java_sdk_path=$JAVA_HOME_DIR"; do
  key="export/android/${kv%%=*}"; val="${kv#*=}"
  sed -i "\#^$key = #d" "$SETTINGS"
  printf '%s = "%s"\n' "$key" "$val" >> "$SETTINGS"
done
echo "Android toolchain ready. Keystore: $KEYSTORE"
