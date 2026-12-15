#!/usr/bin/env bash
# Headless debug APK export -> build/
set -e
cd "$(dirname "$0")/.."
mkdir -p build
godot --headless --import >/dev/null 2>&1 || true
godot --headless --export-debug Android build/borrowed-seconds-3d-debug.apk
ls -l build/borrowed-seconds-3d-debug.apk
