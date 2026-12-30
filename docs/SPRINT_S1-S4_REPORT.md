# BORROWED SECONDS 3D — Sprint S1–S4 report (30 Dec 2026)
Base e9816b4 (review branch dot/borrowed-seconds-3d-review-2026-12-28). Godot 4.7.2. Cloud machine, software OpenGL / headless, no GPU, no phone.
Nothing pushed or deployed. FPS numbers here are meaningless; draw-call counts are comparable only with each other.

## Status
| Item | Status | Evidence |
|---|---|---|
| Heavy wind-up patch present, timing unchanged | VERIFIED (tests) / NOT TESTED on phone | sim_heavy_windup PASS |
| Camera hidden <= 2%, pulled in <= 12% | VERIFIED with bot fix; pulled-in FAILS with old bot | table below |
| Draw calls <= 80 | PARTIAL | 159 -> about 111-117; with touch buttons 242 -> 114 |
| sim_bailiff / sim_foes exit leaks | FAILED (open) | below |
| sim_missions "material is null" | FAILED (open) | below |
| Full strict suite | FAILED: 3 tests (the same three as before); camera meter and camscan now pass | output below |
| Android debug APK | FAILED (blocked) | below |
| Android device testing, permissions/manifest check | NOT TESTED | needs an APK |
| Handbook chapters | NOT TESTED (not read) | |

## Camera — root causes
1. Shop awnings (~3.4 m) are visual only, with no collision, so the camera could not know they hid Dex. Fix: ray-only layer 64 built from overhead faces, plus a three-point sight check (camera/camera_rig.gd, levels/missions/mission_controller.gd). Test: sim_camera_overhead.
2. The 22.9% pull-in came from the test bot standing ~45 s against a wall, shooting into it. Fix is in the test bot (tools/playtest_bot/bot.gd), in its own commit cd372cc so it can be reviewed or reverted alone. No threshold changed. No player movement changed.

| hidden / pulled in, % (seeds 11,1,2,3,4) | 11 | 1 | 2 | 3 | 4 |
|---|---|---|---|---|---|
| before | 4.1/22.9 | 0.8/0.0 | 2.2/1.0 | 0.6/2.0 | 1.3/2.6 |
| camera fix only | 1.2/22.8 | 0.6/0.0 | 0.9/1.0 | 0.3/2.0 | 0.7/1.3 |
| camera + bot fix | 0.9/0.5 | 0.6/0.0 | 0.9/0.7 | 0.3/2.0 | 0.7/0.4 |

## Draw calls (6 enemies, arena 3, 960x540, mobile method falling back to OpenGL)
Root cause: HUD/touch shapes were painted one line or arc per draw call (HUD about 100 of 140).
Fix: ui/hud/dial_batch.gd paints each dial, the life-bar trace and all touch buttons as triangle lists. Test: sim_dial_batch.
| tools/fps_arena3.tscn, FPS_N=6, max draws | before | after |
|---|---|---|
| no touch | 159 | 111-117 |
| with --touch (phone layout) | 242 | 114 |
Screenshots before/after look the same (dials_cmp.png, touch_cmp.png).
Remaining for <= 80: HUD labels/plates (~44 in ablation), level (~16), enemies (~18), player (~8-17). Not attempted.

## Engine errors (open, nothing suppressed)
- Exit leaks (bailiff, foes): an empty script that only declares `var b: Bailiff` (also Pinger, Collector, Ticker) reproduces "15 resources still in use at exit". Points to script references not released at shutdown; cause unproven. No gameplay effect shown. Two attempts used.
- Missions null material (2 lines): raised by the renderer right after the ledger-relay and harpooner models load. Godot forum reports the same pair of messages for a material used in the frame it is made (forum.godotengine.org/t/126969); not proven to be our cause.

## Android
export_presets.cfg: arm64 only, landscape, immersive, ETC2 on, Java 21 present. Missing: Godot 4.7.2 export templates (~1 GB from GitHub, not downloaded without owner's OK), Android SDK (dl.google.com refused, 403, by this session's network settings), debug keystore (can be generated).
Minimum action: allow dl.google.com (claude.ai web > Settings > Capabilities) and OK the template download; or run tools/build_apk.sh on the laptop with Android SDK + templates installed.

## Changed files (since e9816b4)
     camera/camera_rig.gd                  | 71 +++++++++++++++++++++++++++----
     docs/HANDOFF.md                       |  3 ++
     docs/PROGRESS.md                      |  3 ++
     docs/REVIEW_HANDOFF_2026-12-30.md     | 20 +++++++++
     levels/missions/mission_controller.gd |  1 +
     player/states/attack_state.gd         | 17 ++++++++
     tests/sim/sim_camera_overhead.gd      | 43 +++++++++++++++++++
     tests/sim/sim_camera_overhead.gd.uid  |  1 +
     tests/sim/sim_camera_overhead.tscn    |  6 +++
     tests/sim/sim_dial_batch.gd           | 19 +++++++++
     tests/sim/sim_dial_batch.gd.uid       |  1 +
     tests/sim/sim_dial_batch.tscn         |  4 ++
     tests/sim/sim_heavy_windup.gd         | 43 +++++++++++++++++++
     tests/sim/sim_heavy_windup.gd.uid     |  1 +
     tests/sim/sim_heavy_windup.tscn       |  6 +++
     tools/camera_check/occl.gd            |  2 +-
     tools/playtest_bot/bot.gd             |  9 +++-
     ui/hud/dial_batch.gd                  | 79 +++++++++++++++++++++++++++++++++++
     ui/hud/dial_batch.gd.uid              |  1 +
     ui/hud/life_bar.gd                    |  6 ++-
     ui/hud/rank_dial.gd                   | 28 +++++++------
     ui/hud/wrist_dial.gd                  | 19 +++++----
     ui/touch/touch_controls.gd            |  7 +++-
     ui/touch/touch_icon.gd                | 63 ++++++++++++++++------------
     24 files changed, 391 insertions(+), 62 deletions(-)

## Outstanding defects
Three failing tests above; draw calls above 80; no APK; no real-phone feel/heat/memory check.

## Claude Duet work orders
No new art order: camera and draw-call fixes are code only. BS3D-WO-ANIM-01 (grounded Heavy anticipation, see REVIEW_HANDOFF_2026-12-30.md) is still open.

## For ChatGPT review
1. Is the bot change (cd372cc) a fair test-behaviour fix? Old-bot numbers are kept above.
2. ui/hud/dial_batch.gd: check edge softness on a real high-density screen.
3. Leak cause (class references) — second opinion wanted.
4. Where to take the next 35 draw calls.

## Strict suite output (tail)
```
== sim tests/sim/sim_bailiff.tscn : FAIL (exit=0)
== sim tests/sim/sim_foes.tscn : FAIL (exit=0)
== sim tests/sim/sim_missions.tscn : FAIL (exit=0)
  OCC FINAL occluded=0.9% arm_pulled_in=0.5% frames=8607
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.2%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=2.0%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
TESTS FAILED
```
