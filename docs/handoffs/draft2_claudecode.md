# BORROWED SECONDS 3D — DRAFT 2 DIRECTIVE, revision 2 (Claude Code, one autonomous leap)

You are the only coder on BORROWED SECONDS 3D. Work in `~/borrowed-seconds-3d` (Godot 4.7, GDScript, **Mobile renderer**, Jolt).
Rahul is a medical student, not a coder. He plays the finished result once on his laptop (keyboard; no phone for now),
natively and in the browser twin. He will not test small steps. Take this whole leap end to end, prove every claim with
test output, numbers or screenshots, and report once at the end.

Draft 1 (branch `m1b-draft`) was played by Rahul in the browser twin and playtested in the cloud by the Claude Duet channel.
Rahul's verdict: good mechanics, but
1. the camera is **constantly blocked by background objects**;
2. enemies all move the same, repetitive patterns, **no bosses**;
3. locations look too simple;
4. **no attributes, power-ups or upgrades**;
5. the browser twin is **laggy and gets stuck** a lot.
This revision of the directive answers all five. The art, the camera fix, the specs and the measuring tools are in the pack.

## 0. Rules (read first, they win over anything below)
- Read `AGENTS.md`, `docs/GDD.md`, `docs/TECH_SPEC.md`, `docs/DECISIONS.md`, `docs/PROGRESS.md` (end) before coding.
- New branch `draft2` from `m1b-draft`. Commit at the end of each phase (`draft2: phase N - ...`). **Do not push, merge or
  touch GitHub** unless Rahul says so.
- `tools/run_tests.sh` must end with `ALL TESTS PASSED` after every phase. Paste the final output into `docs/PROGRESS.md`.
- Never use `Engine.time_scale` (use `TimeDebt.world_scale` + per-entity freeze). No paid assets/APIs. No secrets in git.
  No other AI tools — you are the only one.
- Don't delete files. Replaced assets move to `assets/models/_old_v1/<name>/`.
- No new autoloads, folder re-layouts, or physics changes. **The main project keeps the Mobile renderer — never change it.**
  The browser build lives only in the twin (Phase 9). Anything that truly needs an exception → proposal in `docs/DECISIONS.md`.
- Laptop RAM is ~5.6 GB: run tests headless; never keep the editor and a heavy run open together.
- Same failure twice → stop that item, write it in `docs/HANDOFF.md` (error, what you tried, next idea), move on.
- If your context runs low: commit, write `docs/HANDOFF.md` with the exact next step, and tell Rahul to start a new session
  with "continue draft2 from docs/HANDOFF.md". Don't stop silently.
- Never fake a result. If you could not check something (feel, sound, phone, browser), say so.
- Keep the look original (no copies of DMC5 characters, logos or levels).

## 1. Inputs
Pack: `~/bs3d_for_duet/bs3d_draft2_pack.zip` (Rahul downloads it from the Duet channel). Unzip to `~/bs3d_pack2/`.
| Path in pack | What | Where it goes |
|---|---|---|
| `art/mission1/bs3d_level_mission1.glb` | Mission 1 level **v3**: tiling wet street/brick/concrete/metal, rooftop billboards, fire escapes, AC units, posters, ground neon reflections, **new: vertical blade signs, shop awnings, lantern strings, window ledges, sign textures merged into atlases (zone surfaces 45 → 19)**. Collision split: big walls/floors stay in `zone_*-colonly` bodies, **small props are separate `props_*` bodies** (the camera ignores them). Same node names, gates, markers as v1. 75k tris total, ~25–30k per view. | `assets/models/mission1/` |
| `art/debtor_v3/bs3d_hero_debtor.glb` | Debtor **v3**: half-cape on the left shoulder, scarf with tails, layered left pauldron, glowing time vials on the belt. Same 57-bone rig (53 UAL + 4 coat bones), same material names, same sword socket. 5,319 tris. | `assets/models/debtor/` |
| `art/clocker/bs3d_enemy_clocker.glb` | Clocker v2 (hood, spikes, tabard, chest clock that glows with the telegraph). 53-bone UAL rig, materials `clocker_body`, `clocker_neon`, `telegraph_glow`. 2,592 tris. | `assets/models/clocker/` |
| `art/bailiff/bs3d_enemy_bailiff.glb` | **Riot Bailiff**: riot helmet with glowing visor slit, tower shield on the LEFT forearm (rigid to the forearm bone), shock baton in the RIGHT hand (tip glows with the telegraph). UAL rig, `bailiff_body`, `bailiff_neon`, `telegraph_glow`. 2,318 tris. | `assets/models/bailiff/` |
| `art/pinger/bs3d_enemy_pinger.glb` | **Pinger** drone, unrigged: node `body` + child `rotor` (spin it around its local up axis in code). Big lens = `telegraph_glow`. 606 tris. Origin at its centre; hover it at 2.6 m. | `assets/models/pinger/` |
| `art/collector/bs3d_boss_collector.glb` | **The Collector** (boss): porcelain clock-face mask (`telegraph_glow`, flares before attacks), top hat, long split coat, brass spaulders, chest clock, chain sash, minute-hand scythe in the RIGHT hand (edge glows). UAL rig. Modelled at 1.8 m → **scale 1.3 in game**. 2,666 tris. | `assets/models/collector/` |
| `art/chrono_blade/bs3d_weapon_chrono_blade.glb` | Blade v2. Same origin/orientation, current BoneAttachment offset stays. | `assets/models/chrono_blade/` |
| `art/anims/bs3d_anims_ual2.glb` | 23 Quaternius UAL2 clips (CC0) retargeted to our UAL1 skeleton, in place, names start `U2_`. | `assets/models/anims/` |
| `reference/camera_v2/` | **Verified camera fix**: `camera_rig.gd` (full file) and `verified_fixes_v2.diff` (camera + MissionController hooks + gate layers + the two blocking-bug fixes + sim_mission bitmask fix). All repo tests pass with it in the cloud. | apply (Phase 2) |
| `reference/look_v2_recipe.gd` | Night look recipe (environment, 6 reflection probes, 8 lights, player fill light, rain sheets). | bake into scenes (Phase 4) |
| `docs/ENEMIES_BOSS_PROGRESSION.md` | **Spec**: 6 enemy types with numbers, encounter table, the 3-phase Collector fight, attributes, buyable moves, pickups, shop. | `docs/` — your design source |
| `docs/PLAYTEST_1.md`, `docs/SCOPE_PLAN.md`, `docs/PLAYTEST_2_NOTES.md` | Round 1 findings + purpose plan; Round 2 = Rahul's browser-twin notes and the cloud measurements behind this revision. | `docs/` |
| `tests_sim/sim_walk_in.*`, `tests_sim/sim_input_timing.*` | Sims that FAIL on draft 1 (bugs 1 and 2) and PASS with the fixes. | `tests/sim/` |
| `tools/playtest_bot/` | Bot that plays Mission 1 through real input + `run_bots.sh` (5 runs, table, JSON in `build/bot_runs/`). | `tools/playtest_bot/` |
| `tools/camera_check/occl.*` | **Camera blocking meter**: the bot plays 150 s; every frame a ray goes camera → player chest against the visible level. Prints `OCC FINAL occluded=% arm_pulled_in=%`. Env `OCC_T` (seconds), `FADE_IGNORE` (2.2 = ignore hits the near-fade makes see-through). | `tools/camera_check/` |
| `tools/perf/rstats.*` + `look_v2_recipe.gd` | Draw calls / objects / primitives at 4 fixed views, per renderer. | `tools/perf/` |
| `reference/art_build_scripts/` | Blender scripts that made all the art (for the record; you don't need Blender). | leave in pack |
| `screens/` | Before/after, model sheets, Mobile vs browser renderer. | `docs/screens/draft2_ref/` |
Add every new asset to `assets/third_party/LICENSES.md` (project-owned art from the Claude Duet pipeline; UAL2 clips CC0 Quaternius).

## Phase 1 — Install and prove the old problems (commit)
1. Branch, unzip, copy files as above (old art → `_old_v1/`). Headless import must be clean.
2. `tools/run_tests.sh` → the two new sims must FAIL as `PLAYTEST_1.md` says. Paste the FAIL blocks into PROGRESS.md.
3. Run the camera meter on the **old** camera + **new** level: `FADE_IGNORE=2.2 godot --headless --fixed-fps 60 tools/camera_check/occl.tscn`.
   Paste the line. (Cloud reference: Draft 1 level + camera = 6.1 % blocked, arm pulled in 22.4 %.)

## Phase 2 — Blocking bugs + a camera that never gets blocked (commit)
1. Apply `reference/camera_v2/verified_fixes_v2.diff` (or copy `camera_rig.gd` and hand-apply the rest). It contains:
   - **Arena never starts on walk-in** (`MissionController`): per-physics-frame trigger check while `state == between`; same for `mission_end`.
   - **Launcher/stinger need frame-perfect input** (`Player.move_dot_facing`): back/forward judged against the direction to the lock target.
   - **Camera v2** (`camera/camera_rig.gd`): distance 4.2, pivot 1.55, pitch 0.22, FOV 65 with `fov_kick()`, shoulder offset 0.35,
     follow 9/s + look-ahead 0.25 s, auto-recentre after 1.5 s, lock-on midpoint framing (35 % toward the player, distance
     4.2 + 0.3 × separation, **max 6.2**), juggle lift, crowd pull-out to 5.0 at ≥ 3 enemies within 8 m.
   - **The blocking fix, three parts:** (a) new physics layer `CAMERA_BLOCK = 32`; the SpringArm only collides with it.
     `CameraRig.setup_level_layers(level)` gives walls/floors `L_WORLD | CAMERA_BLOCK` and the small `props_*` bodies `L_WORLD` only,
     so the arm never pops in because of a crate, stall, barrier or sign. (b) `CameraRig.setup_level_fade(level)` turns on
     distance-fade dither (0.8–2.2 m) on level materials (not the ground ones), so anything that still comes between the camera
     and the Debtor dissolves instead of covering him. (c) Gates get `CAMERA_BLOCK` too.
   - `sim_mission` gate check uses a bitmask (`collision_layer & L_WORLD`) because gates now carry two bits.
2. Lock-on strafing (not in the diff): while locked and grounded in idle/run, the body faces the target and moves sideways/backwards
   (`Walk`/`Jog_Fwd` for now; lean if cheap). Q again = next target to the right (pad: flick right stick). Invert-Y and sensitivity exports. Esc frees the mouse.
3. HUD: lock-on enemy bar → thin 96 × 6 bar (StyleBox minimum sizes); move `pts` so it never overlaps the rank bar.
4. `PlayerInput`: `process_physics_priority = -100`.
5. Gates: `tools/run_tests.sh` ALL PASSED incl. `sim_walk_in` + `sim_input_timing`; camera meter on the new camera:
   **occluded ≤ 2.0 % and arm pulled in ≤ 12 %** over 150 s (cloud result with this pack: 1.0 % / 9.1 %). Add the meter as a
   step in `tools/run_tests.sh` that fails above the gate. Evidence: 3 screenshots (free run, lock-on next to a wall, juggle).

## Phase 3 — Animation: stop stretching one clip for everything (commit)
1. Second shared AnimationLibrary from `bs3d_anims_ual2.glb` (like `tools/make_anim_library.gd` does for ual1); `PlayerVisual.play()` accepts `U2_` names.
2. Map moves (change `animation` in `data/moves/*.tres`, keep the timings):
| Move | Clip |
|---|---|
| ground_1 / 2 / 3 | `U2_Sword_Regular_A` / `B` / `C` |
| ground_4 | `U2_Melee_Hook` |
| rush_3 | `U2_Sword_Regular_Combo` (fast) |
| heavy | `U2_Sword_Regular_C` slowed, wind-up held while charging |
| stinger | `U2_Sword_Dash_RM` |
| launcher | `U2_Sword_Regular_C` from its upward swing; follow-up jump `U2_NinjaJump_Start` |
| air_1 / 2 / 3 | `U2_Sword_Regular_A` / `B` / `C` |
| helm_breaker | `U2_OverhandThrow` |
| jump / fall / land | `U2_NinjaJump_Start` / `U2_NinjaJump_Idle_Loop` / `U2_NinjaJump_Land` |
| dodge | `Roll`; air dodge `U2_Slide_Start` |
| heavy hitstun | `U2_Hit_Knockback` |
Use the `_Rec` clips for string recovery so he doesn't snap to idle.
3. Clocker: swipe `U2_Zombie_Scratch`, lunge `U2_Sword_Dash_RM`, walk `U2_Zombie_Walk_Fwd_Loop`, idle `U2_Zombie_Idle_Loop`, juggled
   `U2_Hit_Knockback` held mid-clip, get-up `U2_LayToIdle`. Re-measure `hit_frame_s` so the hit lands when the telegraph ends (`sim_clocker` passes).
4. Debtor v3: the cape and scarf follow the spine bones. Check run/attack clips for the cape cutting into the legs; if it does, give
   the cape a lag like `CoatFollow` (data, not new bones). Screenshot.
5. Hit feel: tinted 0.06 s enemy hit flash (no full white body); small knock-back lean; additive cyan slash trail (0.12 s) on
   every swing; bigger sparks on heavy/launcher/helm breaker. Particles ≤ 200 alive.
6. Screenshots: one per move into `docs/screens/draft2/anim_*.png`.

## Phase 4 — Night look + performance (commit)
1. Bake `reference/look_v2_recipe.gd` into `mission_01.tscn` as real resources/nodes (Environment, Sky, ReflectionProbes, OmniLights,
   player fill light in `player.tscn`, rain sheets under the camera). ≤ 8 lights per zone mesh. No runtime recipe script.
2. Character rim light: materials of Debtor, Clocker, Bailiff and Collector get `rim_enabled`, rim 0.35, tint 0.5.
3. **Zone streaming** (helps phone and browser): `MissionController` shows only the current zone and its neighbours
   (start ↔ a1 ↔ alley1 ↔ a2 ↔ alley2 ↔ a3) by toggling the `zone_*` MeshInstances and the lights/probes that belong to each zone;
   collision stays on. Cloud measurement (browser renderer, Arena 1 view): draw calls 213 (v2 level) → 121 (v3 atlases) →
   **67 with zone streaming**; primitives 70k → 29k.
4. Laptop numbers: run `tools/fps_arena3.tscn` windowed 20 s with 8 enemies (re-run with mixed types after Phase 5).
   Report avg FPS, 1 %-low, draw calls, primitives. Gate: avg ≥ 50, draw calls ≤ 120. If it fails: one rain sheet, halve the
   probes, then report which materials to merge. Don't hack the art.
5. Screenshots at the 5 `before_after_*` viewpoints into `docs/screens/draft2/`.

## Phase 5 — Enemy variety (commit per enemy)
Build exactly what `docs/ENEMIES_BOSS_PROGRESSION.md` §1 says. Summary:
- **Clocker variants as data**: Rusher (3-hit flurry, zig-zag charge, 70 HP, amber tint) and Winder (keeps distance, 1.2 s
  spin-wind 360° attack, 130 HP, cyan tint). New `EnemyData`/`MoveData` `.tres` + tint override; same script with a `behaviour` enum.
- **Riot Bailiff** (`enemies/bailiff/`): shield guard from the front (blocked hits spark + "BLOCK"), guard broken by Heavy / Launcher /
  Helm Breaker / a 3-shot Tick burst → 2.5 s stagger, then launchable; shield bash (pushes 5 m); Slam with a floor ring decal during
  its 1.0 s telegraph. Hits from behind skip the guard.
- **Pinger** (`enemies/pinger/`): flies at 2.6 m (no NavMesh needed: steer in the air, avoid walls with rays), keeps 8–12 m,
  rotor spins, lens charges 0.8 s, homing orb (8 dmg), every 3rd volley a 3-orb fan; 2 Ticks knock it down for a 2 s juggle;
  orbs slashed in their last 0.15 s fly back ("RETURNED" + style).
- `EnemyDirector`: melee tokens stay 2, ranged attacks get 1 separate token, max 1 Slam charging at a time.
- Telegraphs ≥ 0.45 s everywhere, each with a placeholder sound cue and the `telegraph_glow` ramp (+ floor decal for area attacks).
- Encounters: replace the plain waves with the table in §1 (Arena 1 teaches the Pinger, Arena 2 the Bailiff, Arena 3 mixes).
  Alive cap 8.
- Sims: `sim_bailiff` (front hit blocked, heavy breaks the guard, back hit damages, slam ring hurts only inside 3.5 m) and
  `sim_pinger` (orb fires after the 0.8 s charge, Tick knockdown, slash-return). Screenshot each enemy mid-telegraph.

## Phase 6 — Purpose: story mission + the Collector boss (commit per sub-step)
Follow `docs/SCOPE_PLAN.md` ("Mission 1 rewritten as a story mission") with the encounter table from the spec. All story text
lives in ONE data file `data/story/mission_01_story.tres` (speaker, line, beat id), marked PROVISIONAL — Rahul decides the story later.
1. **Mara voice lines**: subtitle box bottom-centre, typewriter 40 chars/s, auto-advance, never pauses combat.
2. **Objective line** under the HP bar, updates live, flashes on change.
3. **Arena 1 — Break the shakedown**: NPC at the noodle stall (UAL mannequin, cower idle), thanks you on clear.
4. **Alley 1 — Chase the Courier**: fleeing drone (Clocker v2, 0.8 scale, cyan tint, no attacks, 6.5 m/s); 6 Tick tags before
   Arena 2's far side → +150 Chips; otherwise it escapes (no fail).
5. **Arena 2 — Hold the court**: 60 s timer bar; the spawner keeps 3–4 alive from the §1 mix; timer end → enemies warp out → gates open.
6. **Arena 3 — The Collector, a real boss**: real model, 900 HP, boss bar + stagger bar, **three phases** exactly as spec §2:
   Phase 1 Reap / Hook / Tally · Phase 2 adds Blink Cut + summons · Phase 3 faster + the Midnight clock-wedge attack + Overdue.
   His hits steal Seconds. Phase changes: 1.5 s invulnerable roar + Mara line. Stagger meter → 3 s stun, launchable.
   Defeat: 0.5 s world freeze, mask cracks, 300 Chips, the Collector's Key opens the pawn shop door (mission end).
   Boss checkpoint: dying restarts the boss fight, not the arena. `sim_collector`: phases change at 66/33 %, Blink Cut appears
   behind the player, Midnight leaves safe wedges, stagger → launchable, death ends the mission.

## Phase 7 — Time debt, power-ups, upgrades and the shop (commit per sub-step)
1. **Time Debt v1** (brief §Time debt; `TimeDebt` autoload exists): Seconds bar (max = Reserve attribute, starts full); hits earn
   Seconds (more at higher rank); hold **E** / pad RT = Overclock (enemies 0.5× via `world_scale`, player dmg ×1.3, style ×1.5,
   1 Second/s); at 0 Seconds it keeps going into Debt (cap = Credit Line attribute, shown red); earned Seconds repay Debt first;
   Debt ≥ 5 → purple flicker; Debt at cap → the Collector notices (Arena 3: he arrives early; elsewhere: 2 extra enemies).
   Perfect dodge refunds 1 s of Debt ("SECOND SAVED"). **Heal**: hold **F** 1 s, 3 Seconds → +25 HP; a hit interrupts it.
   `tests/unit/test_time_debt.gd` + `sim_time_debt`.
2. **Pickups and power-ups** (spec §3 table): health shard, Second orb, Rush Hour (from one breakable time-capsule crate per arena),
   Golden Minute (Bailiff kill), Grace Period (Collector phase change). Magnet 3 m, 8 s life, active icon + timer ring under the HP bar.
3. **Attributes**: Vitality, Reserve, Edge, Tick Mag, Credit Line — 3 levels each, prices from the spec, saved with `Save`.
4. **Buyable moves**: Rewind Step (air dodge), Second Hand (spin slash), Round Trip (stinger follow-up), Collect Call (Tick tether),
   Overtime (Overclock finisher). Each is MoveData + a state/branch gated by a Save flag; the pause screen move list shows locked ones
   greyed with their price. Unit-test the gating.
5. **Rank screen** after the pawn shop door: clear time, best style, damage taken, debt left → D..S (formula in data), Chips
   (kills + Courier + Collector + rank bonus − debt interest 10 % per Debt second), total saved.
6. **Shop "Pawn & Seconds"**: from the rank screen ("Visit the pawn shop") and the title/training menu. Tabs Attributes / Moves /
   Consumables (Spare Battery, Patch Kit, Cold Coffee). Keyboard + pad. A fresh save starts at 0 Chips.
7. Debug: F9 in debug builds gives +1000 Chips so Rahul can try the shop at once. Not in release exports.

## Phase 8 — Difficulty gate with the bot (commit)
Playtest 1 bot evidence: Arena 3 cleared in only 2/7 runs; style sat in D 53–80 % of the time.
1. Checkpoint per wave (death restarts the current wave); boss checkpoint as in Phase 6.
2. Style: decay 3/6/10/14/18/24/30 per rank, air hits ×1.5, perfect dodge +40, launcher→air string→helm breaker chain +60,
   guard break +50, orb returned +40. `test_style_meter` updated, not deleted.
3. Teach the bot the new fights: Tick at Pingers, Heavy into a Bailiff's guard, stand in safe wedges during Midnight (read the decal),
   chase the Courier, wait out the hold timer. Then `run_bots.sh`. Targets: all 3 `mid` runs clear Mission 1 incl. the Collector
   with ≤ 4 deaths each; `casual` clears it; `good` reaches rank A or better; a B-rank clear pays 700–900 Chips.
   Tune data only. Paste the table into PROGRESS.md.

## Phase 9 — Rebuild the browser twin from Draft 2 (separate folder, separate branch)
The twin is `~/borrowed-seconds-3d-web` (branch `web-twin`, Compatibility renderer, Web export preset, local commit `fa45db1`).
Rahul found it laggy and getting stuck. Cloud measurements are in `docs/PLAYTEST_2_NOTES.md`. The main project never changes renderer.
1. Write `tools/web/make_web_twin.sh` in the MAIN repo (committed there). Each run: copy the `draft2` working tree into
   `~/borrowed-seconds-3d-web` (rsync, excluding `.git/`, `.godot/`, `build/`), commit it there on a new branch `web-twin-draft2`
   (keep the old `web-twin` branch), then apply the twin-only settings below. It must be safe to re-run.
2. Twin-only settings (only in the twin's `project.godot`, plus a `WebQuality` node in the main scene — not an autoload — that does
   nothing unless `OS.has_feature("web")` or the renderer is Compatibility):
   - `rendering/renderer/rendering_method = "gl_compatibility"` (and `.mobile` the same).
   - 3D resolution scale 0.7 (bilinear), MSAA off, screen-space AA off, `max_lights_per_object` 4.
   - Shadows off on every OmniLight/SpotLight; no reflection probes; glow on with the cheapest settings, or off if it costs > 2 ms.
   - Lights: `distance_fade_enabled` at 22 m, plus Phase 4's zone streaming (biggest win: 213 → 67 draw calls in the cloud test).
   - Particles × 0.5, one rain sheet, slash trails kept (cheap), spark caps halved.
   - Enemy alive cap 6; Pinger orb cap 6.
   - `physics/common/max_physics_steps_per_frame = 4` and physics interpolation on, so slow frames don't snowball into stutter.
   - **Shader warm-up**: during the loading screen spawn one of every enemy, pickup, effect and the boss off-camera for 3 frames,
     then free them, so the first fight doesn't freeze while shaders compile (a likely cause of "getting stuck").
   - Web export: threads off (no special server headers needed), texture formats for desktop browsers.
3. "Getting stuck": fix the causes, then prove it. Known causes: the arena-never-starts bug (fixed in Phase 2), the Arena 1 barrier
   (moved in the new level), shader-compile hitches (warm-up above), and Clockers standing still (the bot saw it: an enemy that
   can't reach its spot for 2 s picks a new one). Add an **F3 overlay** in both builds: FPS, frame time, draw calls, alive enemies.
4. Check: run the twin natively with the Compatibility renderer on the laptop (`godot --path ~/borrowed-seconds-3d-web
   --rendering-method gl_compatibility`) and `tools/perf/rstats.tscn` there. Gate: draw calls ≤ 80 at all 4 views, avg ≥ 45 FPS in
   Arena 1 with 6 enemies. Export the web build to `~/borrowed-seconds-3d-web/build/web/` and serve it as before
   (`python3 -m http.server 8060` in that folder). If you can open a browser, record FPS from the F3 overlay; if you can't, say so.
   Commit in the twin repo only (not pushed).

## Phase 10 — Evidence and report (commit)
- `tools/run_tests.sh` full output; camera meter line; bot table; laptop FPS (native + twin); screenshot list; a 60–90 s
  Movie Maker clip of Arena 1 → Courier → Arena 2 and a 30–60 s clip of the Collector fight (`build/clips/*.avi`, mp4 ≤ 50 MB if
  ffmpeg exists — use the bot to drive them).
- Update `docs/PROGRESS.md`, `docs/DECISIONS.md` (D-06 art v3 + night look, D-07 story text provisional, D-08 checkpoints,
  D-09 enemy roster + Collector, D-10 progression/shop, D-11 web twin settings), `docs/BACKLOG.md`.
- Bundle for the Duet channel: `~/bs3d_for_duet/bs3d_draft2_result/` with PROGRESS.md, screenshots, bot JSONs, camera meter
  output, rstats output (native + twin) and `git log --oneline -20`.

## Final report to Rahul (plain words, this exact shape, ≤ 35 lines)
```
DRAFT 2 — done / partly done
What runs now: (4–6 bullets, each one thing he can see or do)
Proof: tests (pass/fail), camera blocked % (old → new), bot table (clear / deaths / rank / Chips per run),
       laptop FPS native and twin (avg, 1%-low, draw calls)
Couldn't check: (feel, sound, phone, browser, anything else)
Rough spots: (max 5)
Play it (15–20 min):
  Native: godot --path ~/borrowed-seconds-3d
  Browser: cd ~/borrowed-seconds-3d-web/build/web && python3 -m http.server 8060   then open http://127.0.0.1:8060
 1. Arena 1: shoot the drone down with K, lock on (Q), S+J launcher, J J J in the air. Does the camera ever hide you?
 2. Alley: chase the Courier. Arena 2: break the Bailiff's shield with a heavy; try Overclock (hold E) and heal (hold F).
 3. Beat the Collector (3 phases). Read the rank screen, visit the pawn shop, buy something (F9 = +1000 test Chips).
 Tell me: camera, enemies, boss, browser speed — what still feels wrong?
Next: Leap B (Night Market hub + Mission 2) — waiting for his go.
```
