# Sprint S6-E: runtime correctness and release engineering (31 Dec 2026)

Branch `stabilisation/s6-engineering`, from `stabilisation/s1-s5` @ 5bec284. Not merged.

## Verification
| check | result |
|---|---|
| tools/run_tests.sh (headless) | ALL TESTS PASSED |
| sim_missions, OpenGL with a display | PASS, no error or material lines (320x180, software GPU) |
| new mask, aftermath, camera tests, camera overhead, OpenGL | PASS |
| ARM64 debug APK | built; v2+v3 signature verifies; 16 KB check passes; no permissions requested |
| APK on a phone | NOT TESTED |

## P0 Mission 5: the 17 graphical failures
| failures | cause | class |
|---|---|---|
| M5 sweep, slam, coins, three freeze circles (4) | a conversation paused the tree; the test only skips talks automatically when headless | test harness |
| M5 phase two/three, link damage, boss down, Frank beaten, console opens (12, two runs) | same | test harness |
| M4 saved (1) | same | test harness |

No attack, hit, phase or damage code differed. Reproduced headless with `TalkScene.fast = false` (same failure names). The unchanged
graphical run was not run to the end (too slow). `sim_missions_dialogue` now keeps real conversations in every run.

Two game defects found while doing it, both fixed (`sim_mission_aftermath`):
- the exit could be reached before the post-boss conversation started, skipping it;
- wave timers ran while the game was paused.

## P0 resources
| symptom | cause | class | status |
|---|---|---|---|
| "material is null" in sim_missions | the Regent's dropped mask kept his flash overlay and held its last reference | app defect | fixed, `sim_mask_release` |
| 4 resources / 8 objects at packed exit | title music and market ambience still playing at quit; a one-sound toy project leaks too; intermittent | engine behaviour at shutdown | fixed for CLOCK OUT: 5/8 plain quits leaked, 0/8 via the button (`tools/review/quit_probe.gd`) |

Still possible: closing the desktop window, and tests that quit while a sound plays (seen once in 3 graphical runs of
sim_mask_release, one WAV). Phones have no quit button. Why the engine errored rather than ignoring a freed material: not proven.

## P1 camera
The S5 jumps/min rise came mostly from the new test bot: with the same bot, old vs new camera differed by 2-5 per minute.
The metric also counts ordinary dodges. The real instability was the lock-on view whipping at up to 697 deg/s.
Change: `lock_yaw_max = 4.0` rad/s in camera_rig.gd (one line to revert or tune).

| 5-seed means (11,1,2,3,4) | before | after |
|---|---|---|
| whips/min (turn faster than 240 deg/s) | 134 | 0 |
| fastest turn, deg/s | 697 | 230 |
| wall pops/min (arm changes 35 cm in a frame) | 1.6 | 3.9 |
| hidden % | 0.68 | 0.58 |
| arm pulled in % | 0.7 | 0.0 |
| deep zoom % | 0.04 | 1.3 |
| jumps/min (old metric) | 237 | 258 |

Trade-off: more wall pops and some deep zoom. The bot's path changes with any camera change, so single runs vary widely
(the suite's one run: pulled in 3.1 %). Judge the feel on a phone. Regression: `sim_camera_stability` (turn speed, target behind,
target passing, dodge reversals). Overhead, mission wiring and wall tests unchanged and passing. Not separately tested: a
boss-only camera scenario.

## P1 Android
`tools/setup_android.sh` then `tools/build_apk.sh`. Godot 4.7.2 templates (SHA512 checked); Ubuntu's Android tools, not Google's.
Ubuntu's zipalign has no `-P`, so `tools/check_apk_16k.py` does the 16 KB check. Key: `~/.config/bs3d/debug.keystore`, never in git.
versionCode 2. The S5 APK used a throwaway key: uninstall it first (this removes its save).

## P1 diagnostics
docs/DIAGNOSTICS.md (extends the FPS counter, debug builds only, no new autoload). Art hand-over: docs/ASSET_CONTRACT.md.
No texture or model changed. Not checked: cost on a phone; values on a real GPU.

## Next
1. Play the APK on the phone, run tools/phone_perf.sh.
2. Feel the lock-on camera in a boss fight.
3. Texture memory (475 MB in S5) with the art workstream.
