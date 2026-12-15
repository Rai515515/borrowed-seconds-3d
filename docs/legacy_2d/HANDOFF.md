# Borrowed Seconds: kill-test prototype handoff

One grey-box room for testing whether the touch controls, combat and time-stealing feel fun.
Godot 4.7.2 (latest stable), driven only through files and the terminal. No editor GUI needed.

## Commands (run inside ~/borrowed-seconds)

| Command | What it does |
|---|---|
| `./deploy.sh` | Rebuilds the APK, installs it on the USB-connected phone and launches it |
| `./deploy.sh --log` | Same, then streams the game's log from the phone |
| `./deploy.sh --build` | Builds the APK only (`build/borrowed-seconds-debug.apk`) |
| `./release.sh` | "New build": signed release APK, uploaded to Google Drive `BorrowedSeconds/builds/borrowed-seconds-<date>.apk`, prints the link |
| `./publish_web.sh` | Exports the single-threaded Web build and publishes it to https://rai515515.github.io/borrowed-seconds-web/ (public repo Rai515515/borrowed-seconds-web) |
| `./test.sh` | Headless tests: smoke (35) + region (40: chunk puzzles, Runner, boss, audio) + combat (79: Pass 2 combat/traps/loot) + run (86: generator 10 seeds x 2 biomes, pathfinding, saves, hub, loot, Foundry) |
| `./webtest.sh` / `./webtest.sh --live` | Real browser touch test of the Web build at iPhone size (13 checks); `--live` tests the GitHub Pages site |
| `./verify_live.sh` | Waits until the live site serves the new build, then runs the web touch test on it |
| `node tools/webshots.mjs build/web build/shots/x_` | Screenshots every room of the local web build (`?room=<id>&entry=<name>`, `?gallery=1` = pose gallery) |
| `XDG_CONFIG_HOME=$PWD/.toolchain/config godot --path .` | Play on the desktop (keyboard + mouse) |

Desktop keys: A/D move · Space jump · Shift dodge (+S = down) · J light · K heavy · L pistol ·
mouse press-and-drag on an enemy/platform = time drag · R reset · F3 debug overlay · F4 shake on/off.

## Status

| Item | Status | Evidence |
|---|---|---|
| Toolchain: Godot 4.7.2 + Android templates, JDK 17, SDK (platform-tools 37, build-tools 35, platform 35) | works | Already installed, so reused; `godot --version`, `java -version` |
| Project-only Godot settings + debug keystore | works | `.toolchain/` (git-ignored); APK verifies with apksigner v2/v3 |
| Project settings: 1600x900, canvas_items, expand, landscape | works | `project.godot`; APK manifest screenOrientation = userLandscape |
| Folders scenes/ scripts/ resources/ assets/placeholder/ assets/art/incoming/ | works | in git |
| Player state machine (Idle/Run/Jump/Fall/Dodge/Attack/Hitstun/Dead) | works | test: run 250 px/s, jump, dodge, hitstun, death |
| All tuning in .tres files | works | `resources/player_tuning.tres`, `touch_tuning.tres`, `time_tuning.tres` |
| Puppet body (separate parts on pivots, text animations) | works | `scenes/player.tscn`; 11 animations in `resources/player_anims.tres` |
| Floating joystick (left half) | works | test: vx = 250, stops on release; screenshot 04 |
| Right half: tap = 3-hit combo 12/14/20 | works | test saw damage exactly [12, 14, 20] |
| Hold 0.3 s = heavy 28 | works | test: 28 damage |
| Swipe left/right/down = dodge, swipe up = jump | works | test: swipe right gives Dodge with i-frames; swipe up jumps |
| Multi-touch (joystick + gestures at once) | works | test: swipe-up jump while the joystick is held (vx 250 during the jump) |
| Pistol button: auto-aim, 14 dmg, 12-round mag, 0.35 s between shots, 1.1 s reload | works | test: ammo 11 after one shot, auto-reload refills to 12 |
| Time drag: 25% slow-mo, target freezes, charge stolen | works | test: time_scale 0.25, platform +30, enemy +25 |
| Release on player = Accelerate (1.5x for 2 s, never stacks) | works | test: speed 375 px/s = 1.5 x 250 |
| Release on the dead lift = power it | works | test: lift rises and carries the player to the ledge |
| Release on empty space = cancel + refund | works | test: charge goes back exactly |
| Line from target to finger + marker 80 px above finger | works | screenshot 02 |
| Separate hitbox/hurtbox, each swing hits a target only once | works | `hitbox.gd` remembers who it already hit |
| Collector enemy (40 HP, patrol, notice, approach, flash wind-up, attack, recover, hit, death, drops) | works | test: dies at 40 dmg, drops 2 orbs (+20 charge) |
| Charge capped 0..100, no regen | works | clamped in `Game.add_charge` and checked by the test |
| HUD: HP and charge top-left, ammo top-right | works | screenshot 01 |
| Hit pause 0.05 s + toggleable shake | works | SHAKE button / F4 |
| Puzzle: freeze platform, then steal and spend on the lift | works | test walks the whole route to the goal flag |
| Death / RESET restores the room (no softlock) | works | test: pit death and the RESET button both reload the room |
| Debug overlay (state, velocity, charge, FPS) | works | DEBUG button / F3; screenshot 04 |
| Runs on desktop without errors | works | windowed run: 0 errors, 30/30 checks |
| Debug APK builds | works | `build/borrowed-seconds-debug.apk`, 28 MB, arm64 |
| Installs + launches on phone, 60 FPS | **pending** | needs the phone plugged in |

## Decisions

- **Renderer: Compatibility (OpenGL ES 3).** It is the lighter option for pure 2D on mid-range Android:
  faster start-up, no Vulkan driver problems on cheaper GPUs, and this game uses nothing that needs Mobile/Vulkan.
- **Charge economy** (in `time_tuning.tres`): enemy gives 25, platform gives 30, Accelerate costs 20,
  the lift costs 40, each orb gives 10. Charge starts at 0. A released target stays frozen for 3 s
  (platform 5 s) and can't be drained again for 6 s after that.
  A drop you can't afford counts as a cancel, so the charge is refunded.
- A time drag released within 0.15 s without moving counts as a normal tap, so tapping an enemy on the right half still attacks.
- A press on an enemy/platform (within 85 px) always starts a time drag first, even on the joystick side.
  If this causes accidental drags while moving, lower `time_target_radius` in `touch_tuning.tres`.
- Enemy attacks interrupt the player's heavy wind-up (found by the test, kept on purpose).
- Room geometry is a list of rectangles at the top of `scripts/room.gd`.
- No GUI: the placeholder PNGs and animations are generated by `tools/build_assets.gd`.

- **Release signing key** is `.toolchain/release.keystore` (password in `.toolchain/release.env`, both git-ignored).
  Keep it safe: future updates of the app must be signed with the same key. A phone that has the debug build
  installed must uninstall it before installing a release build (different signature).

## Swapping in real art (next step)

Drop PNGs named exactly like this into `assets/art/incoming/`:
`head, torso, upper_arm_f, lower_arm_f, upper_arm_b, lower_arm_b, upper_leg_f, lower_leg_f, upper_leg_b, lower_leg_b, sword`
(`_f` = front/near side, `_b` = back/far side). Draw each part standing upright, with the character facing right.

- **Joint position:** for head and torso, the joint is at the **bottom-centre** of the image (neck and hip).
  For every other part (limbs, sword), it is at the **top-centre** (shoulder, elbow, hip, knee, sword grip).
- Any resolution works. Each part is scaled to the placeholder's height.
- Then run `./deploy.sh`. Nothing else needs to change. Parts that have no PNG keep their coloured rectangle.

## Region 1 "Silent District" (built 2026-11-29 overnight, see DECISIONS.md)

Main scene `scenes/world.tscn` (`scripts/world.gd`): apartment -> corridor -> hub (Chrono Anchor + Mara) -> shaft
(lift/donor cells, Accelerate module, temporal gate, cracked wall -> secret storeroom with +25 charge cap) -> arena
(Sentinel, 100 HP, 2 phases). Shutter in the corridor = shortcut to the apartment. Save: localStorage on the web,
user:// elsewhere; MAP button has ERASE SAVE. Enemies: Collector 40, Runner 30, Sentinel 100.
Art: ChatGPT-painted (assets/art/*, sources in assets/art/incoming/, not exported). Audio: CC0, see CREDITS.md.
Art capture tools: `tools/stitch.sh`, `tools/matte.sh`, `tools/process_player_art.sh`.

## Pass 2 (2026-11-29)

Camera 1.92x + look-ahead (`resources/camera_tuning.tres`, `follow_camera.gd`), phone-size HUD + MAP settings menu,
snappier combat + hit feedback (`fx.gd`), shared `enemy_base.gd` (attack slots, elites, telegraphs), new enemies
`shield_guard.gd sniper.gd bomber.gd` + `explosion.gd`, Sentinel phase 3 pulse, traps `trap.gd` + `traps.gd`
(freeze / speed up / drain), gauntlet rooms `works` + `furnace` (Anchor before the boss), loot `loot.gd`
(cells, weapon/vigor drops, rapier/cleaver/glaive). Tests: `tools/combat_test.gd`. Web debug: `?loot=1`.

## Next

Phone test (Android `./deploy.sh`, iPhone via the web URL); balance pass from real play; spend cells (shop/upgrades);
theme art for the new enemies/traps/loot; Region 2.

## Files

`scripts/game.gd` (global charge/time/shake/reset) · `player.gd` · `puppet.gd` · `controls.gd` (all input + time drag) ·
`collector.gd` · `time_platform.gd` · `time_lift.gd` · `charge_pickup.gd` · `hitbox.gd`/`hurtbox.gd` · `hud.gd` · `room.gd` ·
`tools/smoke_test.gd` (automated test) · `tools/build_assets.gd` (placeholders + animations).
Region: `world.gd` · `room_art.gd` · `runner.gd` · `sentinel.gd` · `projectile.gd` · `enemy_art.gd` · `sfx.gd` ·
props `chrono_anchor.gd terminal.gd donor_cell.gd barrier.gd floor_plate.gd upgrade_pickup.gd breakable_wall.gd shutter_switch.gd` ·
`tools/region_test.gd` · `tools/webtest.mjs`.

## Pass 3: roguelite (2026-11-29)

Run system: `chunk_lib.gd` (registry), `chunks_hub.gd` (Safehouse), `chunks_slums.gd` (19), `chunks_foundry.gd` (14),
`run_gen.gd` (seeded generator + rules), `nav_check.gd` (pathfinding check), `run_props.gd` (med station, chest, key
door, vendor, rack, run door, uplink, grid key), `mods.gd`, `story.gd`. World = `world.gd` (`go(id, entry, exit)`,
`begin_run(seed)`). Saves: META `Game.save` + RUN `Game.run` (localStorage keys `borrowed_seconds_meta_v2` / `_run_v2`).
New enemies `riveter.gd drone.gd clockmaker.gd`; foundry traps in `traps.gd` (Conveyor, Steam, Crane).
Music `assets/music/`, `Sfx.music()`. Web debug: `?room=<chunk>&entry=<socket>`, `?seed=<n>`.
Adding a chunk: add a def (size, solids, sockets, tier, tags, links) + `b_<id>` builder; `./test.sh` checks it.
Run one suite: `godot --headless --path . -- --tool=res://tools/run_test.gd` (with XDG vars from test.sh).

## Pass 4 (2026-11-30): art + variety
- **Art pipeline:** ChatGPT sheets (transparent PNG, downloaded originals in `assets/art/incoming/pass4/`) ->
  `tools/cut_sheet.py` (alpha blobs, read row by row) -> `tools/build_rigs.py` (enemies -> `assets/art/rigs/<name>/`
  + rig.json; joints measured from the flat joint-cap discs) / `tools/build_player.py` (player parts + moves the
  joints in `scenes/player.tscn`). `tools/rig_preview.py` renders a pose offline. In-game: `scripts/enemy_rig.gd`
  (draw + pose from wind-up/lean/speed), `EnemyBase.rig_name`, rim light `resources/rim.gdshader`.
- **Debug URLs:** `?gallery=1` player poses, `?gallery=2` enemy rigs, `?room=<id>&px=<x>`, `?room=safehouse&panel=shop|rack`.
- **Vertical chunks:** `scripts/chunk_vert.gd` (ChunkVert.make), 6 per biome at the end of each chunk library;
  `RunGen.MIN_VERTICAL` = 2. Ordinary chunks get spawn-only up/down entrances in `ChunkLib._load`.
- **Economy:** `tools/economy_test.gd` (suite "economy"); prices in `RunProps.PRICES` + `Loot.BLUEPRINTS`.
- **Audio:** `tools/normalize_audio.sh` (EBU R128, -16 LUFS, looped measurement for short effects); mix in `Sfx.VOLUMES`.
- **Web:** Foundry-only art in `foundry.pck` (export preset "FoundryPack"), fetched by `Game._load_foundry_pack`.

## Pass 5 (2026-12-01): closer camera + alive
- **Camera:** `follow_camera.gd` (zoom 2.2, move look-ahead, banded vertical follow, teleport snap, per-room zoom via
  chunk def `"zoom"`; `FollowCamera.view_rect` = the camera maths for tests). Off-screen enemy arrows: `Hud._draw_threats`.
- **Alive layer (visual only):** enemies `EnemyBase.alive_xf` / `rig_draw` (squash, lean, tilt, white flash material,
  death burst via `EnemyRig.draw(pre, burst)`); player `Player._update_look` / `_death_burst`. Per-enemy wind-ups at
  the end of `EnemyRig.pose`. Flash = `flash` uniform in `resources/rim.gdshader`.
- **Juice:** `Game.hit_stop / hit_stop_for / shake_damage / set_reduce_shake` (META save `reduce_shake`); `Fx` pool
  (`Fx.impact`, `Fx.muzzle`, `Fx.sparks`, max 40 nodes) and `Fx.Trail` (slash trail, player `_process`).
- **Backgrounds:** `RoomArt.BgLayer` (far + near band parallax), `GlowLayer` (glows.json from `tools/find_glows.py`),
  `AmbientFx` (embers / steam / glints), `ExitGlow`. Trap pre-fire glow: `Trap.warn_k` + `Trap.Telegraph`.
- **Tests:** suites `view` (`tools/view_test.gd`) and `feel` (`tools/feel_test.gd`); perf `node tools/perf.mjs build/web`
  (real GPU headless, CPU 4x). `?gallery=3` = alive pose sheet.
