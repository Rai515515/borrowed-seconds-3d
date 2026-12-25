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

## 2026-12-15 — M1b draft done (branch m1b-draft, from m1-combat): The Debtor v2, Clockers, Tick, style meter, HUD, Mission 1 "First Loan"
Handoff followed: `docs/handoffs/draft_playable_claudecode.md` (D-04). Not merged to main, nothing pushed.

**Art pack (Step 1).** `bs3d_draft_assets.zip` unzipped to `~/bs3d_pack`, folders copied into `assets/models/` (debtor, chrono_blade, clocker, nightmarket_kit, mission1, test_arena), all listed in `assets/third_party/LICENSES.md`. No older Debtor/blade existed in `assets/models`, so nothing went to `_old/`. Headless import clean. `tools/dump_tree.gd` output / bone check:
- `debtor`: `Rig/Skeleton3D/bs3d_hero_debtor` skinned, 57 bones = 53 UAL (`DEF-*`/`root`) + `coat.F.L, coat.F.R, coat.B.L, coat.B.R`; materials debtor_body, debtor_neon, telegraph_glow.
- `clocker`: `Rig/Skeleton3D/bs3d_enemy_clocker` skinned, 53 bones; materials clocker_body, clocker_neon, telegraph_glow.
- `mission1`: meshes zone_start, zone_a1, zone_alley1, zone_a2, zone_alley2, zone_a3, zone_sky; `zone_*-colonly` became plain `StaticBody3D` + `ConcavePolygonShape3D` nodes named `@StaticBody3D@NNNN` (no mesh, layer 1) — Godot 4.7 builds collision itself, no loader helper needed; `gate_01..05` = MeshInstance3D with a child StaticBody3D; empties `spawn_player` (0,0,12), `arena_01..03_zone` (scale = half size), `spawn_a1_01..07`, `spawn_a2_01..06`, `spawn_a3_01..08` (21), `mission_end` (0,0,-88), 9 `light_<colour>_<nn>`. Coordinates as the pack says (walk toward Godot -Z).
- `test_arena`: all v1 names present (`floor`, `wall_*`, `door_*`, `cover_*`, `platform`, `ramp`, `step_01`, markers) plus `dressing` and `dressing-colonly` (as a StaticBody3D).

**The Debtor (Step 2).** `PlayerVisual` now instances the Debtor; he has no AnimationPlayer, so the 46 UAL clips come from one shared `assets/models/ual_library.res` (made once by `tools/make_anim_library.gd`). Chrono Blade sits on a `BoneAttachment3D` (`DEF-hand.R`, pos/rot from the pack) — checked in `docs/screens/debtor_sword_lunge.png` (sword in the fist). `player/visual/coat_follow.gd` (`CoatFollow`, k = 0.9 / 0.75, exported) swings the coat with the legs in the lunge (no cutting through). Chest clock (`telegraph_glow`, per-instance copy) glows while Attack is held toward the Heavy. The old mannequin visual is kept at `player/visual/_old/player_visual_mannequin.tscn`; training dummies still use a mannequin (`enemies/dummy/dummy_visual.tscn`).

**Clocker (Step 3).** `enemies/clocker/` (node states: idle, approach, circle, windup, strike, recover, hitstun, airborne, knockdown, dead; swipe and lunge = the same windup/strike states fed `data/enemies/clocker_swipe.tres` / `clocker_lunge.tres`). `data/enemies/clocker.tres` (`EnemyData`): hp 100, swipe 10 dmg telegraph 0.6 s, lunge 16 dmg telegraph 0.9 s + 4 m dash, launch multiplier 1.2. Telegraph: per-instance `telegraph_glow` copy ramps emission x1 -> x6 and tints red, plus a soft red body pulse; the hit box only turns on after the telegraph time. Wind-up clip is played so the sword's visible hit lines up with the end of the telegraph (instead of the handoff's flat x1.3 — the 4 m dash is there). Everything uses `TimeDebt.world_scale`. `EnemyDirector` (plain node): max 2 tokens. Death: 36-particle cyan/magenta chip burst. Navigation: `NavigationRegion3D` baked at load from the static colliders (agent 0.4 / 1.8 / climb 0.3, ~25 ms), `NavigationAgent3D` per Clocker, wall side-step + spread-out as fallback. Sound: TODO (no CC0 sound in the repo).

**Tick + style + HUD (Steps 4–5).** Tick = hold `K` / pad Y, 5 damage, 0.12 s apart, hitscan at the lock target (else the enemy nearest the camera's centre, else straight ahead), muzzle flash + tracer, keeps airborne enemies floating (resets the juggle timer) and never staggers grounded ones. No Pistol_Shoot animation (skipped). `StyleMeter` autoload: ranks D..SSS at 0/100/250/450/700/1000/1400, variety x0.3 when the same move is 3+ times in the last 6, hit = -2 ranks, decay/s by rank 8/14/22/30/38/46/56. HUD (`ui/hud/`): health bar top-left, rank letter + progress bar right, thin bar over the lock target, banners, wave line, clear panel.

**Mission 1 (Step 6).** `levels/missions/mission_01.tscn` (main scene): glb level under a NavigationRegion3D, player at `spawn_player`, camera rig, HUD, EnemyDirector, WaveSpawner, MissionController, night look (background (0.02,0.025,0.05), ambient (0.35,0.40,0.60) x0.6, glow 0.8 / threshold 1.0, depth fog, "moon" light, no real-time shadows), 9 shadowless OmniLights at the `light_*` markers, blob shadows under characters. Gates close/open as the handoff says (gate_01 opens at start; exit gate also opens the next entry gate). Waves in `data/waves/mission_01.tres`: A1 3,4 / A2 4,5 / A3 5,6,8, never more than 8 alive, spawn markers > 6 m from the player preferred, 0.5 s cyan warp-in. `mission_end` after Arena 3 shows MISSION CLEAR (time, highest rank, damage taken; R restart, T training). Death: 2 s, respawn at the arena entry with full health, that arena's waves restart, gates stay locked. F2 = training arena from anywhere (and F2 back from training).

**Tests (Step 7) — `tools/run_tests.sh` output:**
```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
ALL TESTS PASSED
```
The M1a tests (unit + `sim_combat`) are unchanged and still pass. New: `sim_mission_smoke` (7 zones, 5 gates, 3 arena zones, 21 spawn markers, mission_end, collision built, navmesh + paths incl. up onto the Arena 2 deck, 300 frames), `sim_mission` (each arena: zone entered -> its gates solid -> wave spawned (far from player) -> debug-kill wave by wave -> exit gate opens; wave sizes 3,4,4,5,5,6,8; peak alive 8; mission end panel; death restart), `sim_clocker` (6 Clockers for 20 s: max 2 tokens, 26 strikes, none earlier than its telegraph; Tick keeps a launched Clocker up 2.33 s vs 1.68 s without; wind-up takes 2x as long at world_scale 0.5), `test_style_meter` (spam one move stays <= B, varied moves reach S, hit = -2 ranks, decay). `run_tests.sh` now also fails on any `SCRIPT ERROR` in a sim log.

**Laptop FPS (not a phone number):** `tools/fps_arena3.tscn`, windowed, Mobile renderer, Vega 7, 20 s in Arena 3 with 8 Clockers fighting a standing player: avg 60.0 FPS (vsync cap), worst frame 16.7 ms. Phone still untested.

**Screenshots:** `docs/screens/` — `start_street.png`, `arena1.png`, `arena2.png`, `arena3.png`, `debtor_swing_in_game.png`, `debtor_sword_lunge.png` (blade + coat), `clocker_telegraph.png`.

**APK (Step 8):** `tools/build_apk.sh` -> `build/borrowed-seconds-3d-debug.apk`, 37.4 MB, package `org.borrowedseconds.threed`, minSdk 24. No touch controls yet (M1c), so on a phone it only shows the level and needs a gamepad. Not installed anywhere (no phone).

**How to play on the laptop:** `cd ~/borrowed-seconds-3d && godot --path .` — WASD move, Space jump (again in the air), J attack (tap x4 string; J J pause J rush finisher; hold J = heavy), Q lock-on, Lock + S + J launcher (hold J to follow, then J J J), Lock + W + J stinger, in the air Lock + S + J helm breaker, K (hold) Tick, Shift dodge, arrows / mouse (click) camera, F2 training arena. Pad: X attack, Y Tick, A jump, B dodge, RB lock, right stick camera.

**What's rough / faked / untested:**
- Nobody has played it with a keyboard or pad yet (only scripted sims + screenshots). Feel and every number (Clocker speed/damage, style gain/decay, Tick damage) are first guesses.
- Phone untested; no touch controls (M1c); renderer/enemy cap still provisional.
- No sounds at all (telegraph, hits, Tick: TODO markers). No Pistol_Shoot animation. All moves still stretch one punch/sword clip.
- Clocker uses Sword_Attack for both attacks; the lunge has no own animation; hit/knockdown clips are the Quaternius ones.
- Training arena was NOT swapped to the dressed `bs3d_arena_test.glb`: that layout puts a platform and ramp at the origin where the M1a sim stands, so it is not a clean swap. It keeps its grey boxes (now with the HUD and F2 back to the mission). The dressed arena is imported and ready for a later swap.
- Mission framework is a draft (D-04): no pause, no per-arena checkpoint beyond the entry, no rank screen beyond the clear panel.
- `MissionController` finds its siblings by name because node-typed exports written in the .tscn came through empty in 4.7 (worth a look later).
- One run-in: for the first physics step a freshly moved body can still sit at its old spot, so the arena trigger ignores the first 3 frames and double-checks by maths.

**3 things for Rahul to try (10 min):**
1. Clear Arena 1: Q to lock a Clocker, tap J x4, then try the juggle: hold S + tap J (launcher), keep J held to jump with it, let go, J J J, and hold K to keep it floating with Tick. Watch the style letter climb on the right.
2. Dodge a red-glowing Clocker: wait until it glows bright red (0.6 s warning), tap Shift as the claw swings. A perfect dodge flashes cyan and slows the whole world for 1 s.
3. Finish the mission: clear the 3 arenas (the shutters lock behind you and open when the last wave is down), walk to the pawn shop door and read the MISSION CLEAR screen (R restarts, T goes to the training arena).

## Draft 2 — phase 1-2 - new art installed, blocking bugs fixed, camera v2

Phase 1: pack = bs3d_draft2_pack(1).zip (revision 2). Old glbs in assets/models/_old_v1/. On draft-1 code sim_walk_in and sim_input_timing FAILED as PLAYTEST_1 says. Camera meter: draft-1 camera on the new level (walk-in fix only, otherwise the bot never gets a fight) = occluded 4.4 %, arm pulled in 5.8 %.
Phase 2: verified_fixes_v2 applied (walk-in, launcher/stinger vs lock target, camera v2). Added lock-on strafing, Q = next target (hold Q = let go; pad right-stick flick), thin lock bar, pts label moved. After my changes the meter read 12.2 % arm pulled in, so lock max distance is 5.6 (spec 6.2), crowd 4.7, shoulder 0.3: occluded 1.5 %, pulled in 11.7 %. Screens: docs/screens/draft2/cam_*.png. Rough: with his back against a market stall the awning can still cover part of the view.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.5% arm_pulled_in=11.7% frames=8971
ALL TESTS PASSED
```

## Draft 2 — phase 3 - UAL2 sword animations, hit flash, lean, slash trail

Second shared library assets/models/ual2_library.res (23 U2_ clips). MoveData now has anim_hit_s / anim_speed / anim_rec so the visible hit lands when startup ends (tools/measure_hits.gd). Clocker uses zombie scratch / sword dash / zombie walk, juggled pose, lay-to-idle. Tinted 0.06 s enemy flash, knock-back lean, cyan slash trail, bigger sparks on heavy/launcher (cap 200). Screens: docs/screens/draft2/anim_*.png. Not done: no held wind-up pose while charging Heavy (the heavy just starts raised).

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.5% arm_pulled_in=11.7% frames=8971
ALL TESTS PASSED
```

## Draft 2 — phase 4 - night look baked, rim light, zone streaming

Night look baked into mission_01.tscn (tools/bake_look.gd, one-off): sky, AgX, glow, fog, 6 reflection probes, 8 neon lights, rain sheets on the camera; fill light on the player; rim light on character materials. MissionController hides zones (mesh + lights + probes) other than yours and its neighbours. Laptop (Vega 7, windowed, Mobile), tools/fps_arena3 20 s, 8 Clockers: avg 60.0 FPS, 1 % low 55.4, worst 19.5 ms, max draw calls 33, max primitives 62.6k. Screens: docs/screens/draft2/view_*.png.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.5% arm_pulled_in=11.7% frames=8971
ALL TESTS PASSED
```

## Draft 2 — phase 5 - Rusher, Winder, Riot Bailiff, Pinger

Rusher / Winder are Clocker data variants (behaviour enum, tint, scale). Bailiff and Pinger extend Clocker (same state names, so director, spawner, lock-on and bot work for all). Director: 2 melee tokens + 1 ranged + 1 slam. Floor rings for area attacks, PLACEHOLDER beep sounds synthesised in code (combat/sfx.gd). Waves are now lists of enemy types (data/waves/mission_01.tres): 3,4 / 4,3 / 4,3. New sims sim_bailiff, sim_pinger. Screens: docs/screens/draft2/enemy_*.png.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.4% arm_pulled_in=7.8% frames=7503
ALL TESTS PASSED
```

## Draft 2 — phase 6 - story mission and the Collector

Story text in data/story/mission_01_story.tres (PROVISIONAL - Rahul decides the story). Subtitles (typewriter, never pauses), objective line, Ito at the noodle stall, Courier chase (6 Tick tags), 2 rooftop Pingers, Arena 2 is a 60 s hold with a Bailiff at 20 s, Bailiff + Pinger in alley 2, then the Collector: 900 HP, 3 phases, stagger bar, Blink Cut, Midnight wedges, boss checkpoint. Sims: sim_collector new, sim_mission updated for the hold and the boss. Screens: boss_*.png, story_*.png.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.0% arm_pulled_in=7.1% frames=8846
ALL TESTS PASSED
```

## Draft 2 — phase 7 - time debt, pickups, pawn shop

Seconds/Overclock/Debt (TimeDebt), heal, pickups and timed power-ups, breakable time capsule, 5 attributes + 5 moves + 3 consumables, Pawn & Seconds shop, pause screen with move list, rank and Chips payout, save to user://save.json (headless runs never write it), F9 = +1000 test Chips in debug builds. New: test_time_debt (rewritten), test_shop, sim_economy. Screens eco_*.png. Choice made: the training arena opens the shop with B.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.1% arm_pulled_in=7.3% frames=8721
ALL TESTS PASSED
```

## Draft 2 — phase 8 - difficulty gate

Checkpoint per wave. Style: decay 3/6/10/14/18/24/30, air x1.5, perfect dodge +40, chain +60, guard break +50. FIXED: Heavy (hold J) never triggered, in Draft 1 too. FIXED: a vanished lock-on target is now cleared safely. FIXED: camera tilts up to see over crates/stalls (meter had hit 3.7 % at one Arena 3 crate stack, now 0.2 %). Bot taught Tick, Heavy, safe wedges, Courier, heal.

| bot | clear | deaths | rank | Chips |
|---|---|---|---|---|
| mid 7 | yes | 4 | B | 738 |
| mid 31 | yes | 2 | A | 796 |
| mid 53 | yes | 1 | B | 704 |
| good 11 | yes | 0 | S | 920 |
| casual 5 | yes | 4 | B | 762 |

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.2% arm_pulled_in=5.5% frames=8971
ALL TESTS PASSED
```

## Draft 2 — phase 9 - web twin tooling, F3 overlay

tools/web/make_web_twin.sh rebuilds the browser twin from draft2; levels/missions/web_quality.gd is only attached in the twin. F3 overlay (FPS, frame time, draw calls, enemies) in both. Laptop native (Vega 7, Mobile, windowed): Arena 3 8 mixed enemies avg 57.0 FPS, 1% low 30.0, max draws 46; Arena 1 6 mixed avg 57.0, 1% low 31.7, max draws 36.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.2% arm_pulled_in=5.5% frames=8971
ALL TESTS PASSED
```

## Draft 2 — phase 9 - spark cleanup fix, twin measured

Twin (Compatibility, 0.7 scale) on the laptop, windowed: Arena 1 with 6 mixed enemies avg 57.3 FPS, 1% low 25-28, max draws 98 in combat; rstats 4 views 70/31/22/68 draw calls (gate <=80), FPS gate >=45 met. Glow costs nothing measurable, kept on.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.2% arm_pulled_in=5.5% frames=8971
ALL TESTS PASSED
```

## Draft 2 — phase 10 - evidence and docs

Licences, DECISIONS D-06..D-12, BACKLOG. Clips (bot-driven) in build/clips: arena1_courier_arena2.mp4 (88 s), collector.mp4 (55 s; its retry respawns at the mission start because the clip jumps straight to the boss, not a game path). Browser twin checked in headless Brave on the laptop GPU: boots, walks, enemies fight, 60 FPS (requestAnimationFrame 59.4), no script errors. Tried aiming the camera lift at the knees: meter got worse (2.6 %), reverted. KNOWN: standing right behind the tall crate stack in Arena 3 can still hide most of the hero. NOT checked: feel, sound, phone, a visible browser window, playing by hand.

```
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.2% arm_pulled_in=5.5% frames=8971
ALL TESTS PASSED
```

## BATCH 3 C1 (cloud, Godot 4.7.2 Linux)
```
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.9% arm_pulled_in=1.3% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=1.9%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
```

## BATCH 3 C2
`tools/run_tests.sh` -> ALL TESTS PASSED (16 sims incl. sim_debtor; OCC occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: P2.2-P2.5: Borrow and Heal touch buttons, dimming, screenshots
`tools/run_tests.sh` -> ALL TESTS PASSED (16 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: P3.1-P3.2: phone speed log and phone_perf.sh
`tools/run_tests.sh` -> ALL TESTS PASSED (16 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: P4.1-P4.4: stress loop, 20 bot runs, awkward-moment sim
`tools/run_tests.sh` -> ALL TESTS PASSED (17 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: P6.1: story text moved into data/story
`tools/run_tests.sh` -> ALL TESTS PASSED (17 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: P6.2 P6.3: memory scene player and Mission 1 memory test scene
`tools/run_tests.sh` -> ALL TESTS PASSED (18 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: P6.4: draft Mission 1 lines for Mara and Ito
`tools/run_tests.sh` -> ALL TESTS PASSED (18 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: C4: missions with 1-5 arenas
`tools/run_tests.sh` -> ALL TESTS PASSED (19 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## BATCH 3: P7.1 P7.3: bot and draw-call check, batch report
`tools/run_tests.sh` -> ALL TESTS PASSED (19 sims; OCC FINAL occluded=0.9% arm_pulled_in=1.3%).

## 2026-12-23 — Video review fixes V1, V3, V4 (draft3-cloud)
```
== load levels/hub/hub.tscn
== load levels/missions/mission_01.tscn
== load levels/test/arena_m1.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_mara_state.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_save.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_arenas.tscn
SIM PASS
== sim tests/sim/sim_awkward.tscn
SIM PASS
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_camera_walls.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_debtor.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_memory.tscn
SIM PASS memory
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=0.9% arm_pulled_in=1.3% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=1.9%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
```

## Draft 4: the enlarged game (23-24 Dec, branch `draft3-cloud`)
What runs now: 4 acts, 12 missions, 3 towns, 6 stores, 9 side jobs, 7 new enemies + gold elites, 3 new bosses, title screen, credits, 3 new endings. Stand-in bodies for the new enemies, bosses and town people until Duet delivers.

Bots on one save, all 12 missions:
| Bot | Cleared | Falls | Borrowed in total |
|---|---|---|---|
| Middle skill | 11 of 12. The Paper Trail run got stuck behind a sliding bookcase: real bug, fixed | 0-2 a mission | 0.3 s |
| Careless (after the fix) | 12 of 12 | 0-3 a mission | 40.4 s |

Not tested: by hand, on a phone.

`tools/run_tests.sh`:
```
== load levels/hub/hub.tscn
== load levels/missions/job.tscn
== load levels/missions/mission_01.tscn
== load levels/missions/mission_02.tscn
== load levels/missions/mission_03.tscn
== load levels/missions/mission_04.tscn
== load levels/missions/mission_05.tscn
== load levels/missions/mission_06.tscn
== load levels/missions/mission_07.tscn
== load levels/missions/mission_08.tscn
== load levels/missions/mission_09.tscn
== load levels/missions/mission_10.tscn
== load levels/missions/mission_11.tscn
== load levels/missions/mission_12.tscn
== load levels/overtime/overtime.tscn
== load levels/test/arena_m1.tscn
== load levels/towns/low_tide.tscn
== load levels/towns/winders_row.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_mara_state.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_save.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_abuse.tscn
SIM PASS
== sim tests/sim/sim_acts.tscn
SIM PASS
== sim tests/sim/sim_arenas.tscn
SIM PASS
== sim tests/sim/sim_awkward.tscn
SIM PASS
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_camera_walls.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_debtor.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_fluid.tscn
SIM PASS
== sim tests/sim/sim_foes.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_memory.tscn
SIM PASS memory
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_missions.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_towns.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.2% arm_pulled_in=2.4% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=2.0%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
```

### 24 Dec: Duet's Batches 4 to 7 are in
27 of 27 files pass the art checker. Now real models: Ito, Wen, Nilo, four citizens, the clerk, Mara's hologram, the Pawnbroker (hammer, chain, own moves), Debt Gauntlets with own punches, Tick pistol, Chrono Blade v2, relays, cells, breakable walls, time gates, chip boxes, the clock tower, memories 2 and 3, the BREAK ending, the market changing after each mission. Left out on purpose: `mara_real` (hospital patient) and the hospital room, both belong to the old story.

Bot, middle skill, one save, this build: 12 of 12 missions, 2 falls, 15.1 s borrowed, about 50 minutes of missions (the old 5-mission game: about 20). Final boss 2600 -> 3200 HP because the player arrives stronger: 10 test fights on the finished save, all won, 0 to 5 falls.

`tools/run_tests.sh`:
```
== load levels/hub/hub.tscn
== load levels/missions/job.tscn
== load levels/missions/mission_01.tscn
== load levels/missions/mission_02.tscn
== load levels/missions/mission_03.tscn
== load levels/missions/mission_04.tscn
== load levels/missions/mission_05.tscn
== load levels/missions/mission_06.tscn
== load levels/missions/mission_07.tscn
== load levels/missions/mission_08.tscn
== load levels/missions/mission_09.tscn
== load levels/missions/mission_10.tscn
== load levels/missions/mission_11.tscn
== load levels/missions/mission_12.tscn
== load levels/overtime/overtime.tscn
== load levels/test/arena_m1.tscn
== load levels/towns/low_tide.tscn
== load levels/towns/winders_row.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_mara_state.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_save.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_abuse.tscn
SIM PASS
== sim tests/sim/sim_acts.tscn
SIM PASS
== sim tests/sim/sim_arenas.tscn
SIM PASS
== sim tests/sim/sim_awkward.tscn
SIM PASS
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_camera_walls.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_debtor.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_fluid.tscn
SIM PASS
== sim tests/sim/sim_foes.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_memory.tscn
SIM PASS memory
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_missions.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_towns.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.2% arm_pulled_in=2.4% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=2.0%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
EXIT 0
```

### 24 Dec: own typeface and UI
Checked: 16 screens photographed in keyboard and phone layout. Not checked: on a real phone.

`tools/run_tests.sh`:
```
== load levels/hub/hub.tscn
== load levels/missions/job.tscn
== load levels/missions/mission_01.tscn
== load levels/missions/mission_02.tscn
== load levels/missions/mission_03.tscn
== load levels/missions/mission_04.tscn
== load levels/missions/mission_05.tscn
== load levels/missions/mission_06.tscn
== load levels/missions/mission_07.tscn
== load levels/missions/mission_08.tscn
== load levels/missions/mission_09.tscn
== load levels/missions/mission_10.tscn
== load levels/missions/mission_11.tscn
== load levels/missions/mission_12.tscn
== load levels/overtime/overtime.tscn
== load levels/test/arena_m1.tscn
== load levels/towns/low_tide.tscn
== load levels/towns/winders_row.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_mara_state.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_save.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_abuse.tscn
SIM PASS
== sim tests/sim/sim_acts.tscn
SIM PASS
== sim tests/sim/sim_arenas.tscn
SIM PASS
== sim tests/sim/sim_awkward.tscn
SIM PASS
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_camera_walls.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_debtor.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_fluid.tscn
SIM PASS
== sim tests/sim/sim_foes.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_memory.tscn
SIM PASS memory
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_missions.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_towns.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.2% arm_pulled_in=2.4% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=2.0%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
EXIT 0
```

### 24 Dec: own ratings, UI effects, faces, job pictures
Checked: 18 screens in keyboard and phone layout, 20 s film, stress loop of 10 rounds PASS. Not checked: on a real phone.

`tools/run_tests.sh`:
```
== load levels/hub/hub.tscn
== load levels/missions/job.tscn
== load levels/missions/mission_01.tscn
== load levels/missions/mission_02.tscn
== load levels/missions/mission_03.tscn
== load levels/missions/mission_04.tscn
== load levels/missions/mission_05.tscn
== load levels/missions/mission_06.tscn
== load levels/missions/mission_07.tscn
== load levels/missions/mission_08.tscn
== load levels/missions/mission_09.tscn
== load levels/missions/mission_10.tscn
== load levels/missions/mission_11.tscn
== load levels/missions/mission_12.tscn
== load levels/overtime/overtime.tscn
== load levels/test/arena_m1.tscn
== load levels/towns/low_tide.tscn
== load levels/towns/winders_row.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_mara_state.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_save.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_abuse.tscn
SIM PASS
== sim tests/sim/sim_acts.tscn
SIM PASS
== sim tests/sim/sim_arenas.tscn
SIM PASS
== sim tests/sim/sim_awkward.tscn
SIM PASS
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_camera_walls.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_debtor.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_fluid.tscn
SIM PASS
== sim tests/sim/sim_foes.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_memory.tscn
SIM PASS memory
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_missions.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_towns.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.2% arm_pulled_in=2.4% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=2.0%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
EXIT 0
```

## Draft 5: Rahul's script, Duet's Order Book 2, music (25 Dec, branch `draft3-cloud`)
What runs now: the new story from prologue to epilogue, conversations with cutting cameras, the masked Regent and the unmasking, one ending plus an earned extra scene, every person and enemy with Duet's own model, every mission and town built from Duet's kits, 13 music loops and 20 sounds with volume sliders.

Bot on one save, middle skill, seed 7: 12 of 12 missions cleared, 0-1 falls a mission, nothing borrowed. Run before the last two commits (talk poses, Harpooner arm); missions 6 and 11 were run again alone afterwards.
The Regent fell in 117 s with 0 falls: may be too easy for a last boss. Decide after a person plays it.

Not tested: by hand, on a phone. The music and sounds were measured, never listened to.

`tools/run_tests.sh`:
```
== load levels/hub/hub.tscn
== load levels/missions/job.tscn
== load levels/missions/mission_01.tscn
== load levels/missions/mission_02.tscn
== load levels/missions/mission_03.tscn
== load levels/missions/mission_04.tscn
== load levels/missions/mission_05.tscn
== load levels/missions/mission_06.tscn
== load levels/missions/mission_07.tscn
== load levels/missions/mission_08.tscn
== load levels/missions/mission_09.tscn
== load levels/missions/mission_10.tscn
== load levels/missions/mission_11.tscn
== load levels/missions/mission_12.tscn
== load levels/overtime/overtime.tscn
== load levels/test/arena_m1.tscn
== load levels/towns/low_tide.tscn
== load levels/towns/winders_row.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_mara_state.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_save.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_story.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_abuse.tscn
SIM PASS
== sim tests/sim/sim_acts.tscn
SIM PASS
== sim tests/sim/sim_arenas.tscn
SIM PASS
== sim tests/sim/sim_awkward.tscn
SIM PASS
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_camera_walls.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_debtor.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_fluid.tscn
SIM PASS
== sim tests/sim/sim_foes.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_memory.tscn
SIM PASS memory
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_missions.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_talk.tscn
SIM PASS talk
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_towns.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.2% arm_pulled_in=2.4% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=2.0%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
```

## Real sounds, smooth edges, cutscene check (25 Dec, evening, branch `draft3-cloud`)
What runs now: 58 kinds of sound with several takes each, heard from where they happen; footsteps that fit the floor; 12 places with their own background (rain, sea, engine, machines, great clock); sounds in conversations and films; 4x edge smoothing. The UI look was not touched.
Found by looking at 15 conversations: rain inside the Tower in the last fight's picture tool (now also switched off when the boss starts), a flat purple moving wall in Mission 4 (now steel panels with lit seams), two lines that were said twice (rewritten).
Not tested: by ear, by hand, on a phone. Edge smoothing costs speed: watch it on the phone.

`tools/run_tests.sh`:
```
== load levels/hub/hub.tscn
== load levels/missions/job.tscn
== load levels/missions/mission_01.tscn
== load levels/missions/mission_02.tscn
== load levels/missions/mission_03.tscn
== load levels/missions/mission_04.tscn
== load levels/missions/mission_05.tscn
== load levels/missions/mission_06.tscn
== load levels/missions/mission_07.tscn
== load levels/missions/mission_08.tscn
== load levels/missions/mission_09.tscn
== load levels/missions/mission_10.tscn
== load levels/missions/mission_11.tscn
== load levels/missions/mission_12.tscn
== load levels/overtime/overtime.tscn
== load levels/test/arena_m1.tscn
== load levels/towns/low_tide.tscn
== load levels/towns/winders_row.tscn
== load tests/perf/perf_arena.tscn
== unit tests/unit/test_hit_registry.gd
== unit tests/unit/test_input_buffer.gd
== unit tests/unit/test_mara_state.gd
== unit tests/unit/test_move_data.gd
== unit tests/unit/test_save.gd
== unit tests/unit/test_shop.gd
== unit tests/unit/test_story.gd
== unit tests/unit/test_style_meter.gd
== unit tests/unit/test_time_debt.gd
== sim tests/sim/sim_abuse.tscn
SIM PASS
== sim tests/sim/sim_acts.tscn
SIM PASS
== sim tests/sim/sim_arenas.tscn
SIM PASS
== sim tests/sim/sim_awkward.tscn
SIM PASS
== sim tests/sim/sim_bailiff.tscn
SIM PASS
== sim tests/sim/sim_camera_walls.tscn
SIM PASS
== sim tests/sim/sim_clocker.tscn
SIM PASS
== sim tests/sim/sim_collector.tscn
SIM PASS
== sim tests/sim/sim_combat.tscn
SIM PASS
== sim tests/sim/sim_debtor.tscn
SIM PASS
== sim tests/sim/sim_economy.tscn
SIM PASS
== sim tests/sim/sim_floor.tscn
SIM PASS
== sim tests/sim/sim_fluid.tscn
SIM PASS
== sim tests/sim/sim_foes.tscn
SIM PASS
== sim tests/sim/sim_hub.tscn
SIM PASS
== sim tests/sim/sim_hud.tscn
SIM PASS
== sim tests/sim/sim_input_timing.tscn
SIM PASS
== sim tests/sim/sim_memory.tscn
SIM PASS memory
== sim tests/sim/sim_mission.tscn
SIM PASS
== sim tests/sim/sim_mission_smoke.tscn
SIM PASS
== sim tests/sim/sim_missions.tscn
SIM PASS
== sim tests/sim/sim_pinger.tscn
SIM PASS
== sim tests/sim/sim_rank_fit.tscn
SIM PASS
== sim tests/sim/sim_sounds.tscn
SIM PASS
== sim tests/sim/sim_talk.tscn
SIM PASS talk
== sim tests/sim/sim_touch.tscn
SIM PASS
== sim tests/sim/sim_towns.tscn
SIM PASS
== sim tests/sim/sim_walk_in.tscn
SIM PASS
== camera meter
  OCC FINAL occluded=1.2% arm_pulled_in=2.4% frames=8971
== camscan hub
  SCAN hub views=5496 blocked=0.9%
  SCAN exitst views=504 blocked=1.0%
== camscan mission 1
  SCAN start views=360 blocked=1.9%
  SCAN a1 views=4056 blocked=2.1%
  SCAN alley1 views=552 blocked=2.5%
  SCAN a2 views=2864 blocked=2.0%
  SCAN alley2 views=552 blocked=1.3%
  SCAN a3 views=5568 blocked=0.7%
ALL TESTS PASSED
```
