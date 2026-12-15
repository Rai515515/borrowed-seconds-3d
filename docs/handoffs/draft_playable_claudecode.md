You are the only programmer on BORROWED SECONDS 3D, a Godot 4.7 GDScript project at ~/borrowed-seconds-3d (Arch Linux laptop, Android touch-first game; Rahul's phone is NOT available right now). Work alone; ask only if blocked. Goal of this task: a **playable draft** — The Debtor (new hero model) fights waves of Clocker enemies through the 3 arenas of Mission 1 "First Loan" in the Night Market, with health bar, style meter and Tick pistol, playable with keyboard or gamepad on the laptop, plus a debug APK. Rahul (owner, not a coder) asked for this draft before he playtests anything.

=== RULES (non-negotiable) ===
- Read first: AGENTS.md, docs/GDD.md (Player verbs, Style meter, Enemies → Clocker, Region 1), docs/TECH_SPEC.md, docs/DECISIONS.md (D-PROVISIONAL-01 renderer Mobile + enemy cap 8, D-02, D-03), docs/HANDOFF.md, docs/PROGRESS.md (the M1a entry at the end).
- D-02 stands: Claude Code is the only coder. Do not use, suggest or hand work to any other AI.
- Never use Engine.time_scale (hit-stop and slow-mo are per entity; enemies read TimeDebt.world_scale). No root motion: gameplay drives movement. Typed GDScript, components, data in .tres.
- RAM is tight (~5.6 GB): headless commands where possible; never the editor + an export + a browser at once; don't run `--import` while another Godot is open on this project. Don't kill Godot processes you didn't start.
- No new autoloads, no renderer/physics change, no plugins (AGENTS rule 3). EnemyDirector, WaveSpawner and MissionController are plain nodes inside the level scene.
- Never delete files without asking: move replaced files to `_old/` folders instead. Never touch ~/borrowed-seconds (the 2D game) or its site. No paid assets, no downloads except what's described here.
- Same failure twice → stop, write docs/HANDOFF.md (error, what you tried, next idea) and tell Rahul.

=== STEP 0 — branch + decision ===
- `git checkout m1-combat && git checkout -b m1b-draft`.
- Append to docs/DECISIONS.md (dated 2026-12-15): "D-04 — Playable draft first (Rahul's call): M1b (Clocker, waves, Tick, style meter, health bar) is built together with an early art pass (The Debtor v2, Clocker, Night Market kit) and Mission 1 as a draft level, before the touch UI (M1c). Mission framework is a draft; M3 will harden it."

=== STEP 1 — unpack the art pack ===
- Rahul downloaded `bs3d_draft_assets.zip` (normally `~/Downloads/`; else `find ~ -name 'bs3d_draft_assets.zip' 2>/dev/null`). Unzip into a temp folder, read its README.md, then copy (don't move) each folder into `assets/models/`: `debtor/`, `chrono_blade/`, `clocker/`, `nightmarket_kit/`, `mission1/`, `test_arena/`. If an older file is already there (e.g. M0 debtor or blade), move the old one to `assets/models/_old/` first. Add every file to `assets/third_party/LICENSES.md` as "original, made for this project (Claude Duet 3D pipeline)". Copy `docs/handoffs/draft_playable_claudecode.md` from the zip into `docs/handoffs/` too.
- `godot --headless --path . --import` once (nothing else running on this project).
- Write a tiny headless script (tools/dump_tree.gd) that loads each .glb PackedScene and prints its node tree with node types. Check and paste into PROGRESS:
  - debtor: `Rig/Skeleton3D/bs3d_hero_debtor` skinned, Skeleton3D has 57 bones (53 UAL `DEF-*`/`root` + `coat.F.L`, `coat.F.R`, `coat.B.L`, `coat.B.R`).
  - clocker: `Rig/Skeleton3D/bs3d_enemy_clocker`, 53 bones.
  - mission1: `zone_start, zone_a1, zone_alley1, zone_a2, zone_alley2, zone_a3, zone_sky` meshes; `zone_*-colonly` → should import as StaticBody3D + CollisionShape3D (no mesh); `gate_01-col … gate_05-col` → MeshInstance3D + static body; empties `spawn_player`, `arena_01_zone…arena_03_zone`, `spawn_a1_01..07`, `spawn_a2_01..06`, `spawn_a3_01..08`, `mission_end`, `light_<colour>_<nn>` (9).
  - test_arena: all v1 names unchanged (`floor-col`, `wall_*-col`, `door_N/S/E/W-col`, `cover_*-col`, `platform-col`, `ramp-col`, markers) + `dressing` mesh + `dressing-colonly`.
  - If Godot 4.7 renames nodes (e.g. strips the suffix) or does NOT build collision from `-colonly`/`-col`, write a small loader helper that, after instancing, finds those meshes and calls `create_trimesh_collision()` (then hides/frees the `-colonly` mesh). Use names via `find_child(..., true, false)` with the name as imported.
- Coordinates: Blender (x, y, z) → Godot (x, z, −y). Mission 1 walks toward Godot −Z; the player starts near Godot (0, 0, 12).

=== STEP 2 — swap in The Debtor (player visual) ===
- In `player/visual/` make the visual scene instance `assets/models/debtor/bs3d_hero_debtor.glb` instead of the mannequin. It uses the identical UAL skeleton, so the existing UAL clips (from `assets/third_party/quaternius_ual/ual1.glb`, track paths `Rig/Skeleton3D:DEF-…`) must play unchanged: share them via an AnimationLibrary resource saved once from ual1.glb, attached to the visual's AnimationPlayer/AnimationTree. Keep the old mannequin visual scene in `_old/` (not deleted).
- Chrono blade: `BoneAttachment3D` on bone `DEF-hand.R` → instance `assets/models/chrono_blade/bs3d_weapon_chrono_blade.glb`, position `(-0.0088, 0.0611, 0.0004)`, rotation_degrees `(90, 0, 0)`. Check in a screenshot that it sits in the fist during Sword_Attack.
- Coat: add `player/visual/coat_follow.gd` — `class_name CoatFollow extends SkeletonModifier3D`, child of the Skeleton3D. In `_process_modification()`, for each pair (coat bone, thigh bone, k): `var d := skel.get_bone_pose_rotation(thigh) * skel.get_bone_rest(thigh).basis.get_rotation_quaternion().inverse()` then `skel.set_bone_pose_rotation(coat, Quaternion.IDENTITY.slerp(d, k) * skel.get_bone_rest(coat).basis.get_rotation_quaternion())`. Pairs: `coat.F.L`→`DEF-thigh.L` 0.9, `coat.B.L`→`DEF-thigh.L` 0.75, `coat.F.R`→`DEF-thigh.R` 0.9, `coat.B.R`→`DEF-thigh.R` 0.75 (export the k values). Screenshot a deep Sword_Attack lunge: the coat should swing with the legs, not cut through them.
- The hero has 3 materials; `telegraph_glow` is the chest clock — pulse it (emission ×3) during the Heavy charge. Optional, small.

=== STEP 3 — Clocker enemy (M1b scope) ===
- `enemies/clocker/clocker.tscn`: CharacterBody3D + node state machine: idle, approach, circle (no token), wind_up_swipe → swipe, wind_up_lunge → lunge, recover, hitstun, airborne (launch + juggle, gravity ×0.35 for 0.6 s after each air hit), knockdown, dead. Re-use the dummy's components (HealthComponent, HurtboxComponent, HitboxComponent, Knockback). Visual = `assets/models/clocker/bs3d_enemy_clocker.glb` with the shared UAL AnimationLibrary: Idle_Loop, Walk_Loop (circle), Jog_Fwd_Loop (approach), Sword_Attack (swipe; the claw is on the right hand; lunge = Sword_Attack played ×1.3 with a 4 m forward dash), Hit_Chest/Hit_Head (hitstun), Jump_Loop (airborne), Death01.
- Data: `data/enemies/clocker.tres` (EnemyData: hp 100, move speeds, swipe/lunge as MoveData with damage, telegraph_s 0.6 / 0.9, active, recovery, style points on hit taken by the player etc.). GDD values are starting values.
- Telegraph (pillar 4: readable enemies): give each instance its own copy of the `telegraph_glow` material (surface override) and during wind-up ramp `emission_energy_multiplier` 1 → 6 and tint toward bright red; add a short rising sound if a CC0 sound exists in the repo (else TODO). The hit must never land earlier than the telegraph time.
- EnemyDirector (node in the level): max 2 attack tokens at once; enemies without a token circle at 4–6 m and face the player. Everything enemy-side scales time by `TimeDebt.world_scale` (perfect dodge slow-mo must slow Clockers).
- Launches easily (low launch resistance) so the launcher → air string → Tick juggle feels good. Death: small chip burst (≤40 particles, cyan/magenta), then free.
- Navigation: NavigationRegion3D in the level, baked at load from the static colliders (`NavigationMesh.parsed_geometry_type = STATIC_COLLIDERS`, agent radius 0.4, height 1.8, max climb 0.3 so the Arena 2 stairs/deck work). If baking at runtime is slow, bake once and save the .res. Fallback if nav fails: steer straight at the player with a raycast side-step.

=== STEP 4 — Tick pistol + juice ===
- Tick: action `gun` (already mapped: pad Y; add keyboard K if missing). Hitscan toward the lock target (else camera forward), 5 damage, ~0.12 s fire interval, keeps airborne enemies floating (reset their juggle-gravity timer), tiny muzzle flash (emissive quad, 0.05 s). Plays Pistol_Shoot as an upper-body blend if easy; else no anim.
- Keep M1a juice (hit-stop per entity, shake on heavy, sparks, white flash).

=== STEP 5 — HUD: health bar + style meter ===
- Player health bar top-left (cells or bar), boss-style thin bar above an enemy only while it's the lock target.
- StyleMeter (autoload exists): ranks D, C, B, A, S, SS, SSS at 0/100/250/450/700/1000/1400 points; hit adds the move's style_points × variety multiplier (same move 3+ times in last 6 → ×0.3); getting hit drops 2 ranks; points decay per second, faster at high ranks. HUD on the right: big rank letter + small bar to the next rank. Keep it simple Control nodes, readable on a phone later.

=== STEP 6 — Mission 1 level (draft mission flow) ===
- `levels/missions/mission_01.tscn`: instance `assets/models/mission1/bs3d_level_mission1.glb`, add the player at `spawn_player`, camera rig, HUD, EnemyDirector, WaveSpawner, MissionController, NavigationRegion3D.
- Look (mobile-friendly, no real-time shadows): WorldEnvironment — background colour (0.02, 0.025, 0.05), ambient light colour (0.35, 0.40, 0.60) energy ~0.6, glow ON (intensity ~0.8, HDR threshold ~1.0) so the neon blooms, depth fog (colour (0.06, 0.05, 0.12), light density). One DirectionalLight3D "moon" colour (0.6, 0.7, 1.0) energy ~0.6, shadows OFF. At each `light_<colour>_<nn>` marker an OmniLight3D (cyan (0,0.85,1), magenta (1,0.15,0.7), amber (1,0.6,0.2), green (0.3,1,0.4)), range ~7 m, energy ~1.5, shadows OFF. Player/enemy blob shadow (a dark decal or quad) is enough. Tune so the level reads at night on a dim screen.
- Gates: all 5 are modelled CLOSED. At start open `gate_01` (tween up 3.8 m over 0.6 s; disable its collision when open). Arena rule (GDD): player enters `arena_0N_zone` → that arena's gates close (entry behind, exit ahead) → waves → exit gate opens. Gate pairs: Arena 1 = gate_01 (in) / gate_02 (out); Arena 2 = gate_03 / gate_04; Arena 3 = gate_05 / none. Open the next arena's entry gate when its alley is reached (or simply together with the previous exit).
- Trigger boxes: each `arena_0N_zone` empty's scale = half size → Area3D with BoxShape3D size = 2 × scale (use global transform).
- Waves (`data/waves/mission_01.tres`): Arena 1: 3, then 4 Clockers. Arena 2: 4, then 5. Arena 3: 5, 6, then 8. Never more than 8 alive (D-PROVISIONAL-01). Spawn at that arena's `spawn_aN_xx` markers, preferring markers farther than 6 m from the player, with a 0.5 s cyan warp-in flash. Next wave when the current one is dead.
- `mission_end` → Area3D; touching it after Arena 3 is clear shows a "MISSION CLEAR" panel: clear time, highest style rank, damage taken; keys R = restart, T = training arena.
- Death: 2 s, then respawn at the current arena's entry with full health; that arena's waves restart; gates stay locked.
- Set `mission_01.tscn` as the main scene. Keep `levels/test/arena_m1.tscn` (training) reachable with T or F2. In the training arena, replace its own greybox look with `assets/models/test_arena/bs3d_arena_test.glb` (same layout and node names as before + `dressing`) if that is a clean swap; keep the 3 training dummies. If arena_m1 was built in code and the swap is messy, leave it and note it.

=== STEP 7 — tests (must stay green) ===
- All existing tests pass unchanged (unit tests, arena_m1 smoke, the M1a sim).
- New: (a) mission_01 smoke: loads headless, 300 frames, zero errors; asserts the 7 zones, 5 gates, 3 arena zones, ≥21 enemy spawn markers and mission_end exist. (b) Mission sim (tests/sim/): teleport the player into arena_01_zone → assert gate_01 and gate_02 are closed and a wave spawned → kill every enemy through a debug damage call wave by wave → assert gate_02 opens. (c) Clocker: with 6 Clockers alive the EnemyDirector never gives out more than 2 tokens over 20 s of sim; a Clocker's damage frame comes ≥ its telegraph time after the wind-up starts. (d) StyleMeter variety rule (spamming one move stays ≤ B; varied moves reach S) if not already covered.
- `tools/run_tests.sh` must end with ALL TESTS PASSED. Paste the output into docs/PROGRESS.md.
- Laptop FPS sanity (windowed, nothing else heavy open): 20 s in Arena 3 with 8 Clockers; log avg FPS in PROGRESS (not a phone number).
- One screenshot per arena + one of the Debtor mid-swing (reuse the M1a screenshot helper) into docs/screens/.

=== STEP 8 — build + commit ===
- `tools/build_apk.sh` → debug APK (note: no touch controls yet — that's M1c — so on a phone it only shows the level and can't be played without a gamepad).
- Small commits with clear messages on `m1b-draft`. Don't merge to main. Don't push anywhere (no remote set up; Rahul hasn't decided on GitHub).

=== FINISH ===
Add to docs/PROGRESS.md and print to Rahul, in plain words (max 2 technical terms, each defined in a few words):
1. What runs now: the command to play on the laptop (`cd ~/borrowed-seconds-3d && godot --path .`) and a key/pad table (move, jump, attack, heavy, launcher, stinger, helm breaker, dodge, lock-on, Tick, camera, restart, training).
2. What's rough (honest list: anything faked, skipped, untested).
3. 3 things to try (10 minutes total) — e.g. clear Arena 1 using lock-on + launcher juggle + Tick; perfect-dodge a red-glowing Clocker; finish the mission and read the clear screen.
Then stop.
