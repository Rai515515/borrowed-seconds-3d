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

## 2026-12-15 — M1a done (branch m1-combat): player + Chrono Blade + training dummy
**Evidence — `tools/run_tests.sh`:**
```
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_combat.tscn
SIM PASS
ALL TESTS PASSED
```
The sim (`tests/sim/sim_combat.gd`) checks: launcher (lock + back + attack, hold to follow) → air string x3 keeps the dummy airborne 2.07 s with exactly 4 hits; a dodge as the dummy's swing lands is a perfect dodge (no damage, world 0.5x for 1 s, back to 1.0); standing still gets hit.

**What runs now:** `cd ~/borrowed-seconds-3d && godot --path .` opens the test arena (30x30 m, cover boxes, you + 3 orange training dummies). Keys: WASD move, Space jump (once more in the air), J attack, Shift dodge, Q lock-on, arrow keys or mouse (click window to capture, Esc frees it) for the camera. Pad: X attack, A jump, B dodge, RB lock-on, right stick camera. Dummies swing every 3 s with a 0.6 s red glow. A help line is on screen; the bottom line shows your state/move/lock/HP.

**What's rough:**
- One punch/sword clip is stretched to fit every move, so hits look similar and timing of the swing vs. the visible hit is approximate.
- Rush string's last hit is one big hit, not a multi-hit flurry. Heavy = hold J 0.35 s (starts with a jab first). No guard to break yet.
- Launcher / stinger / helm breaker need lock-on (Q) first, then back (S) or forward (W) + J — on a pad that is RB, stick back/forward, X. Helm breaker in the air.
- Dead player auto-respawns after 3 s (menu comes in M1c). No sounds yet (no CC0 sound in the repo; TODO marked in combat/hit_spark.gd). No HUD/health bar.
- Everything is tuned by feel on paper; numbers are starting values. Phone untested.

**3 things for Rahul to try (10 min):**
1. Press Q to lock the nearest dummy, then tap J four times (4-hit string; the 4th knocks it back). Then J J, wait a beat, J (rush finisher). Hold J for the heavy.
2. Launch and juggle: Q, then hold S + tap J (launcher). Keep J held to jump up with it, let go, then tap J three times in the air. Try S + J while in the air for the helm breaker slam.
3. Dodge test: stand near a dummy, wait for the red glow, tap Shift just as it swings. Perfect timing flashes cyan and slows the world for 1 s; try late (you get hit) and early (you roll but get hit).
