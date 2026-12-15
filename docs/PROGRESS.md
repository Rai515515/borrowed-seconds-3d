# PROGRESS ledger

## 2026-12-15 — Step 1: 2D project located
- 2D project: `/home/rahul/borrowed-seconds` (read-only). New project: `/home/rahul/borrowed-seconds-3d`.
- 21 design `.md` files copied (not moved) to `docs/legacy_2d/`.

## 2026-12-15 — Step 2: toolchain
- Godot `4.7.2.stable.arch_linux` (`godot --version`). Export templates present at `~/.local/share/godot/export_templates/4.7.2.stable/`.
- JDK 17 (`/home/rahul/dev/jdk17`, set in Godot editor settings). Android SDK `~/Android/Sdk` already had build-tools 36.1.0, platforms android-36, NDK 29.0.14206865, cmake 3.22.1, cmdline-tools/latest, platform-tools — matches Godot docs list. No pacman install was needed.
- Debug keystore: `~/.local/share/godot/keystores/debug.keystore`. adb: `~/Android/Sdk/platform-tools/adb`.
- Phone: waiting for Rahul to enable USB debugging (see below).

## 2026-12-15 — Steps 3–4: scaffold + docs
- Tree, autoload stubs, components, input map (keyboard + pad), Jolt, Mobile renderer, arm64 landscape debug preset, tools/*.sh, docs A–F written, git init.
- `tools/run_tests.sh` → `ALL TESTS PASSED`.

## 2026-12-15 — Step 5 (partial): kill-test build
- Quaternius UAL 1 + 2 (CC0) in `assets/third_party/`. `ual1.glb` = mannequin + 46 anims (used for all rigs).
- Laptop sanity (Vega 7, Mobile renderer, 10 s/step, another Godot running): n=4 avg 45, n=8 avg 47, n=12 avg 49, n=16 avg 48. Valid for "it runs", not phone numbers.
- `tools/build_apk.sh` → `build/borrowed-seconds-3d-debug.apk` (30.9 MB, signed).
- PHONE RUN: pending (no device attached yet).

## M0 status
Phone FPS test pending (no phone). Provisional renderer Mobile, enemy cap 8 — see D-PROVISIONAL-01.
