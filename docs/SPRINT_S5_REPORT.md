# Borrowed Seconds 3D: Sprint S5 report (stabilisation and Android delivery)

Base `e9816b47fa5fa94950727e8fad4128d3616b595e` (branch dot/borrowed-seconds-3d-review-2026-12-28).
Branch `stabilisation/s1-s5`. Not merged. main untouched.

## Verdict
NOT COMPLETE against the release gate: one suite failure remains (headless-only engine error, cause narrowed, not fixed) and nothing has run on a physical device.

| Item | Status |
|---|---|
| Work preserved on a GitHub branch | VERIFIED |
| Camera separated from bot changes | VERIFIED |
| Camera regression tests fail without the fix | VERIFIED |
| sim_bailiff / sim_foes exit leaks | VERIFIED fixed (test-harness load order) |
| sim_missions "material is null" | FAILED (documented below) |
| ARM64 debug APK | VERIFIED built and signed |
| APK on phone or emulator | NOT TESTED |
| 80 draw calls | FAILED (not reached) |
| Frame-time gain | NOT SHOWN (software renderer: no change) |

## 1. Camera, four configurations (seeds 11,1,2,3,4; 5-seed means; FADE_IGNORE=2.2)
| Config | hidden % | pulled in % | deep zoom % | bad episodes | longest bad s (worst) | jumps/min |
|---|---|---|---|---|---|---|
| A old camera + old bot | 1.8 | 5.7 | 3.88 | 17.8 | 14.7 | 210.9 |
| B old camera + new bot | 0.84 | 0.70 | 0.0 | 13 | 2.73 | 234.9 |
| C new camera + old bot | 0.74 | 5.42 | 3.62 | 16.8 | 14.7 | 216.1 |
| D new camera + new bot | 0.68 | 0.72 | 0.04 | 13 | 2.73 | 236.8 |

Definitions: deep zoom = arm under 40 % of its length; jump = camera moves over 25 cm relative to Dex in one physics frame (includes normal dodge lag).

Read this honestly:
- The bot change alone (B) passes the 2 % / 12 % gate. The gate therefore cannot tell whether the camera fix is present.
- The camera fix alone (C against A) lowers hidden time (1.8 to 0.74 % mean; seed 11 4.1 to 1.2 %).
- The seed-11 pull-in failure (22.9 %) is removed by the bot change only, not by the camera.
- Visible instability is not improved: jumps/min are no lower in D than in A.
- The camera fix is guarded by sim_camera_overhead (rig) and sim_camera_mission (mission wiring); each fails when its fix is removed.

## 2. Engine errors
- sim_bailiff, sim_foes: a `Clocker` subclass compiled before `Clocker` left scripts, fonts and textures loaded at exit (15 resources). Both tests now preload the base script first. No assertion removed, nothing muted. Game code unchanged. Not reproduced in a small separate project, so it is not claimed as a confirmed engine defect.
- sim_missions: two `Parameter "material" is null` (dummy renderer, material_storage.cpp:264). Facts: disabling the per-frame `material_overlay` assignment in PlayerVisual gives 0; forcing the material to exist at setup, keeping it alive, and freeing meshes early did not help; a full run with the OpenGL renderer printed 0; a small separate project did not reproduce it. Related public engine reports: godotengine/godot #85817, PR #124283 (material destruction order). Not proven to be the same defect. Stopped under the two-failure rule.
  Next step: build a minimal repro from the mission-5 boss defeat, or test on the next Godot 4.7 patch.

## 3. Performance
Draw calls (tools/fps_arena3, 6 enemies): desktop layout 159 to 111-117, touch layout 242 to 114.
Profiler (tools/perf/frame_profile, arena 3, 1280x720), before (e9816b4) to after:

| | draws before | draws after | median ms before/after | p95 ms before/after | p99 ms before/after |
|---|---|---|---|---|---|
| desktop | 205 | 154 | 580 / 582 | 717 / 707 | 770 / 748 |
| touch | 267 | 135 | 563 / 592 | 647 / 670 | 684 / 709 |

Frame times are from a CPU software renderer. They say nothing about phone speed; they show no measurable change there.

Profile findings (after):
- HUD is the largest draw-call source: about 155/136 with it, 37/53 without.
- Level meshes are the largest frame cost in the desktop run (median 542 to 231 ms when hidden). The touch run did not repeat this as strongly (517 to 459), so treat ablation timings as noisy.
- No shadow-casting lights (19 lights). No particle nodes present at sample time.
- 33 visible materials, 9 transparent meshes.
- Game logic without rendering: median 2.1 ms, p95 2.8, p99 4.8 per frame; physics about 0.5 ms.
- Mission 1 cold load about 1.1 s on this machine.
- Memory: 133 MB static, **475 MB texture**, 493 MB video total. Texture memory is the biggest phone risk (and most of the 241 MB APK). Not changed: it needs an art-quality decision.

## 4. Android
APK `BorrowedSeconds3D-debug.apk`, 241 MB, sha256 `26a357c2f728c05be7c4631b2fd3aef7c055cdd9cd2f774b7cb2976489f42c26`.
Package org.borrowedseconds.threed, 0.0.1 (1), minSdk 24, targetSdk 36, arm64-v8a, landscape, no permissions.
Built from game code identical to this branch head (later commits touch only tests/tools/docs, which are excluded).
Templates: official 4.7.2-stable, SHA512 matched. SDK tools (apksigner, zipalign, adb, aapt) are **Ubuntu packages, not Google's** (dl.google.com refused). Signed with a throwaway debug key.
tools/build_apk.sh ends with exit 2 here only because this zipalign has no `-P` flag; `zipalign -c -p 4` passed and libraries have 16 KB load alignment.

| Check | Automated (headless/desktop) | Emulator | Phone |
|---|---|---|---|
| Launch from packed files | yes (desktop, --touch, 400 frames) | no | NOT TESTED |
| Landscape, immersive | manifest only | no | NOT TESTED |
| Touch, camera drag, combat buttons | sim tests only | no | NOT TESTED |
| HUD scaling | screenshots only | no | NOT TESTED |
| Save/load, missions | sim tests | no | NOT TESTED |
| Pause/resume, app switching | NOT TESTED on Android lifecycle | no | NOT TESTED |

The desktop boot also printed 4 resources in use and 8 leaked objects at exit.

## 5. Phone test (about 10 minutes)
1. Copy the APK to the phone, open it, allow "install unknown apps" for that file app.
2. Launch. Note: does it start, is it landscape, how long to the menu.
3. New game, Mission 1: move, drag camera, attack, dodge, time powers. Note any button that is hard to hit or off screen.
4. Finish one arena, then press Home, wait 30 s, return. Note: resumes or restarts, sound back.
5. Pause menu: pause, resume, quit to menu.
6. Swipe the app away, reopen: is progress kept?
7. Play 10 minutes: note stutter, heat, crashes.
Send: phone model, Android version, a screen recording, and what failed.

## 6. For ChatGPT's review
- Branch `stabilisation/s1-s5`, compare against `e9816b4`.
- Read this file and docs/SPRINT_S1-S4_REPORT.md.
- Full patch: `git format-patch e9816b4..HEAD --stdout`.
- Camera: tools/camera_check/occl.gd (BOT_SEED), tests/sim/sim_camera_overhead.*, sim_camera_mission.*.
- Ask it to challenge: the gate's blindness to the camera fix; the load-order leak explanation; the remaining null-material error.

## Regression run (final)
tools/run_tests.sh: 73 PASS lines, camera meter 0.9 % / 0.5 %, camscan passed. Only failure: sim_missions (the two errors above; its assertions pass).

## Extra check: mission test with real graphics
The same test run with the OpenGL renderer fails 17 checks (mostly Mission 5 boss moves) on both the old base `e9816b4` and this branch, with identical failure lines. So these are not from this sprint; they pass headless. Cause not investigated: could be the test or the game, and should be checked on the phone (Mission 5 boss). Neither run printed the null-material error.
