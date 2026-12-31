# Sprint S7: integrated release candidate

Branch `stabilisation/s7-integrated` (from S6-E `31d5b3f`, merged S6-A `a9a7f9e`). `main` and both source branches untouched.
Version 0.0.7 (code 3). **Debug release candidate. Not tested on a real phone or iPhone.**

## Verdict
Ready for hand testing on a phone. Not ready to call finished: APK is over the size target, and feel, frame rate and heat are unmeasured.

## What was integrated
| Commit | Content |
|---|---|
| bf41ad6 | S6-A technical art merged into S6-E (one conflict, docs/PROGRESS.md, both sides kept) |
| 6f1fb02 | Art polish V2 (see S7_ART_V2_RECONCILIATION.md) |
| c0de10f | 79 superseded pictures left out of the build; version bump |
| last | test dialogue auto-advance (3 sims), web build excludes, S7 profiler, reports |

## Tests
- `tools/run_tests.sh`: ALL TESTS PASSED (final run; camera occluded 0.3 %, arm pulled in 3.1 %, limit 12 %. S6 recorded 0.9 % / 0.5 %: the meter is known to vary).
- Bot campaign: 12/12 missions cleared (S7_PROGRESSION_AUDIT.md).
- Packed build (`--export-pack` + `--main-pack`): starts and quits, 0 errors.
- APK built twice: all 2,578 entries identical (signature files aside).

### With graphics (software renderer)
Real compressed textures: mask_release, camera_stability, camera_overhead, camera_walls, camera_manual, hud, boss_summon_bounds: pass.
A copy with uncompressed textures (same sizes; needed because compressed frames take seconds here): touch, towns, talk, story_films,
diagnostics, mission_aftermath, missions, missions_dialogue, acts, walk_in, camera_mission: pass.

### Failures seen, not hidden
| Run | Result | Cause |
|---|---|---|
| sim_missions, sim_touch on compressed textures | timed out, no errors | renderer too slow |
| sim_hub, sim_collector, sim_mission with graphics | FAIL (2 / 12 / 8) | conversation pauses the game and the script never taps; all pass once dialogue is auto-advanced. Assertions unchanged. |
| sim_boss_summon_bounds with graphics | passes, sometimes logs "resources still in use at exit" | intermittent; a verbose rerun was clean |
| Most other sims | not run with graphics | headless only |

## Performance
Software renderer on this machine. Memory and draw counts are usable; **frame times say nothing about a phone**
(compressed textures are decoded on the CPU here, so S6-A and S7 look about 10x slower than S5).

| | S5 | S6-E | S6-A | S7 | Target |
|---|---|---|---|---|---|
| APK (MB, decimal) | ~252 (241 MiB) | 251.7 | 167.5 | 210.5 | < 180: **missed** |
| Highest texture memory, this table (MB) | 461.1 | - | 106.2 | 116.3 | <= 180: met |

S7 against S6-A, same method: within +10 MB everywhere (hub +10.1, winders_row +9.1, low_tide +6.9, b12 +6.2). The only content change between them is art polish V2.
Cross-check with S6-A's own tool (`art_audit.tscn`, MODE=place), rerun here: m01 96.8 (S6-A) / 95.0 (S7), hub 95.8 / 105.9 MB.
The S6-A handoff recorded higher figures (m01 159.0, hub 118.1) than this rerun of its own commit; the cause was not determined.
Even taking the higher 159 and adding 10, the result stays under 180. A phone may pick other texture formats, so measure there.

Draw calls 55-202: above the 80 goal in most places, unchanged from S5/S6-A. No runtime errors in any profiled place.

| Place | Texture MB S5 / S6-A / S7 | Video MB S7 | Static MB S7 | Draws S5 / S6-A / S7 | Load ms S5 / S6-A / S7 | Errors S7 |
|---|---|---|---|---|---|---|
| hub | 298.4 / 106.2 / 116.3 | 144.1 | 130.5 | 119 / 119 / 119 | 1809 / 1032 / 1202 | 0 |
| m01 | 461.1 / 105.2 / 103.4 | 120.8 | 130.9 | 167 / 167 / 167 | 942 / 979 / 684 | 0 |
| m02 | 154.9 / 62.1 / 58.7 | 69.8 | 119.8 | 183 / 183 / 183 | 673 / 604 / 599 | 0 |
| m03 | 198.5 / 68.4 / 67.5 | 81.1 | 125.8 | 194 / 194 / 194 | 935 / 685 / 648 | 0 |
| m04 | 166.7 / 64.1 / 60.7 | 72.6 | 128.4 | 189 / 189 / 189 | 756 / 626 / 554 | 0 |
| m05 | 146.9 / 54.2 / 51.7 | 64.2 | 118.7 | 150 / 150 / 150 | 568 / 395 / 380 | 0 |
| m06 | 180.7 / 66.7 / 64.9 | 80.1 | 144.5 | 202 / 202 / 202 | 867 / 595 / 521 | 0 |
| m07 | 138.6 / 53.6 / 51.7 | 64.1 | 122.1 | 160 / 160 / 160 | 435 / 301 / 295 | 0 |
| m08 | 191.2 / 65.0 / 65.0 | 78.6 | 124.8 | 190 / 190 / 190 | 912 / 500 / 569 | 0 |
| m09 | 184.9 / 68.1 / 64.7 | 77.9 | 136.0 | 197 / 197 / 197 | 908 / 540 / 712 | 0 |
| m10 | 179.1 / 63.2 / 63.2 | 77.6 | 124.6 | 181 / 181 / 181 | 538 / 434 / 529 | 0 |
| m11 | 175.8 / 57.7 / 57.4 | 73.9 | 145.0 | 135 / 135 / 135 | 517 / 409 / 684 | 0 |
| m12 | 142.4 / 53.8 / 52.2 | 65.6 | 129.6 | 169 / 169 / 169 | 474 / 306 / 286 | 0 |
| low_tide | 190.3 / 61.5 / 68.4 | 85.1 | 147.1 | 55 / 55 / 55 | 1689 / 472 / 868 | 0 |
| winders_row | 207.0 / 63.6 / 72.7 | 90.2 | 143.2 | 62 / 62 / 62 | 1952 / 594 / 1090 | 0 |
| overtime | 89.5 / 42.3 / 41.9 | 51.1 | 119.4 | 108 / 108 / 108 | 465 / 193 / 398 | 0 |
| b01 | 429.8 / 92.7 / 95.7 | 113.5 | 129.7 | 96 / 96 / 96 | 954 / 669 / 947 | 0 |
| b04 | 152.3 / 53.4 / 56.4 | 70.0 | 127.3 | 94 / 94 / 94 | 571 / 677 / 467 | 0 |
| b05 | 161.4 / 51.1 / 54.8 | 69.0 | 117.9 | 99 / 99 / 99 | 489 / 319 / 250 | 0 |
| b12 | 152.8 / 45.3 / 51.5 | 68.2 | 128.8 | 102 / 98 / 98 | 689 / 443 / 382 | 0 |

| Place | Frame ms p50 / p95 / p99, S5 | S6-A | S7 |
|---|---|---|---|
| hub | 585.4 / 600.0 / 600.0 | 4763.0 / 4824.7 / 4824.7 | 4706.1 / 5530.6 / 5530.6 |
| m01 | 939.0 / 1014.3 / 1014.3 | 7957.0 / 8155.9 / 8155.9 | 6007.4 / 9556.4 / 9556.4 |
| m02 | 283.3 / 285.2 / 285.2 | 2627.6 / 3210.4 / 3210.4 | 2814.9 / 2854.1 / 2854.1 |
| m03 | 314.2 / 314.8 / 314.8 | 2991.9 / 4061.1 / 4061.1 | 2564.7 / 2628.1 / 2628.1 |
| m04 | 282.0 / 285.8 / 285.8 | 1428.0 / 1895.9 / 1895.9 | 2334.9 / 2389.6 / 2389.6 |
| m05 | 391.9 / 408.2 / 408.2 | 2355.7 / 2375.9 / 2375.9 | 2943.9 / 2996.7 / 2996.7 |
| m06 | 570.5 / 584.0 / 584.0 | 5337.3 / 6104.0 / 6104.0 | 5133.4 / 5414.3 / 5414.3 |
| m07 | 282.5 / 350.7 / 350.7 | 1497.4 / 1515.0 / 1515.0 | 2555.8 / 2638.3 / 2638.3 |
| m08 | 341.2 / 373.1 / 373.1 | 2486.4 / 2508.4 / 2508.4 | 2383.3 / 3098.8 / 3098.8 |
| m09 | 392.1 / 396.4 / 396.4 | 3127.8 / 3445.3 / 3445.3 | 3960.2 / 4181.7 / 4181.7 |
| m10 | 373.8 / 383.5 / 383.5 | 1432.8 / 2126.8 / 2126.8 | 4424.5 / 5651.0 / 5651.0 |
| m11 | 416.5 / 455.3 / 455.3 | 2268.7 / 2629.0 / 2629.0 | 5532.1 / 8679.0 / 8679.0 |
| m12 | 403.1 / 408.0 / 408.0 | 2236.8 / 2384.8 / 2384.8 | 4852.2 / 6955.3 / 6955.3 |
| low_tide | 400.1 / 418.3 / 418.3 | 829.6 / 895.2 / 895.2 | 3182.1 / 3313.8 / 3313.8 |
| winders_row | 498.5 / 557.9 / 557.9 | 1367.8 / 1536.8 / 1536.8 | 4204.0 / 4509.7 / 4509.7 |
| overtime | 465.4 / 514.0 / 514.0 | 995.1 / 1149.6 / 1149.6 | 3686.8 / 4567.9 / 4567.9 |
| b01 | 463.8 / 472.7 / 472.7 | 1956.6 / 2369.5 / 2369.5 | 7092.4 / 7764.5 / 7764.5 |
| b04 | 241.0 / 244.0 / 244.0 | 655.4 / 811.9 / 811.9 | 1920.8 / 1925.0 / 1925.0 |
| b05 | 320.9 / 327.8 / 327.8 | 794.8 / 874.5 / 874.5 | 2024.4 / 2069.1 / 2069.1 |
| b12 | 516.7 / 669.1 / 669.1 | 1298.6 / 1816.5 / 1816.5 | 4891.1 / 5120.8 / 5120.8 |

## Camera and combat (from automated runs and pictures, not from play)
Defects
- Mission 1 alley: Dexter left the frame while the bot shot the runner near a wall (recording, about 22 s). Needs a hand check.
- Bot reported being stuck once there (bot pathing or a snag; unknown).
- Browser build: the hanging string lights on the title look like flat white squares.
Polish (subjective)
- Dexter is dark against dark floors; the ring carries visibility.
- Hit flash turns him solid white-grey (same in S5).

## Web preview
Built with the Compatibility renderer. In Chromium at 844x390 with touch emulation: loads, a tap starts a new game, the intro plays, 0 console errors,
JS heap about 260-270 MB (not total memory). Download about 217 MB unpacked: heavy for iPhone Safari. Saves live in the browser's own storage, separate from the app.
Not tested: Safari, iPhone, in-mission touch controls, portrait, save after reload.

## Backlog, in order
1. Phone playtest (S7_DEVICE_PLAYTEST.md): frame rate, heat, touch, sound.
2. Check the alley camera.
3. APK size: cap enemy/boss/NPC pictures at 512 px (untested; costs some sharpness) or accept 210 MB. Rahul decides.
4. Draw calls toward 80.
5. Web: lantern look; shrink the download before any iPhone attempt.
6. Make the remaining sims advance dialogue explicitly.
