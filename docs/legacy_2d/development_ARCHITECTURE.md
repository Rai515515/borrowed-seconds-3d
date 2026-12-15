# ARCHITECTURE

## Engine and project
- Godot **4.7.2.stable.arch_linux**, GL Compatibility renderer (mobile target).
- Main scene: `scenes/world.tscn` (`scripts/world.gd`, class World).
- Autoloads: `Game` (`scripts/game.gd`, meta/run state, save files, panels, time scale) and
  `Sfx` (`scripts/sfx.gd`, pooled one-shots + music with a lazy fade).

## Scene composition
- `scenes/world.tscn` = World root + Camera2D (`scripts/follow_camera.gd`) + HUD/Controls layer.
- A room is built at runtime into `World.holder`: `RoomArt` (background layers, painted tiles,
  solids), gameplay solids (`StaticBody2D` per rect), enemies, traps, props, exits, breakables.
- `scenes/player.tscn` is instantiated once and kept across rooms; `Game.player` points at it.
- Enemies are scripts deriving from `EnemyBase` (`collector`, `runner`, `shield_guard`, `sniper`,
  `bomber`, `riveter`, `drone`, plus bosses `sentinel`, `clockmaker`).
- Visual rigs: `EnemyArt`/`EnemyRig` cut-out sprites; the player uses `frame_body.gd` +
  `assets/art/player_frames/frames.json` (per-tier frame sets, early/mid/late).

## Content data
- `scripts/chunk_lib.gd` — registry. `BIOMES` = ordered list of `{id, title, lib|pool}`.
  Each lib script exposes `defs()` returning `id -> {title, style, size, tier, tags, solids,
  sockets, links, nav_solids, build}` plus build function names.
- `scripts/chunk_vert.gd` — generates the validated vertical-connector geometry (stairs, pit,
  four sockets) used by all libs.
- `scripts/run_gen.gd` — seeded layout generator: tier ordering, socket matching, treasure +
  health guarantees, `MIN_VERTICAL = 2`, and a full pathfinding check (`NavCheck`) per transition.
- `scripts/net.gd` / `net_gen.gd` — hub graph (11 rooms, ability gates) and expedition exits.
- Biome chunk libraries:
  - `chunks_slums.gd` (18), `chunks_foundry.gd` (18), `chunks_hub.gd`
  - `chunks_coolant.gd` (16), `chunks_spire.gd` (18), `chunks_zero.gd` (18)

## Run flow (World)
`begin_run` → `_load_layout` (RunGen) → `_enter_chunk` → `_enter_node`/`go` → sockets →
`_on_exit_socket` / `_on_exit` → boss chunk (`boss_arena`) → boss defeat spawns Grid Key +
`RunProps.Uplink` → `biome_complete` (mod choice) → `_next_biome` → `exit_hall` → `take_biome_exit`
→ next biome or `end_run(true, true)` + `go_hub()`.

`go()` rebuilds the holder, resets arena/interaction state, places the player at the entry socket,
sets camera limits/zoom, and re-arms exit doors.

## Combat
- `hitbox.gd` / `hurtbox.gd` for hit windows; `projectile.gd` for bolts/shells/pulses.
- `Game` drives hit-stop, time scale, camera shake and damage numbers; `Mods` applies run perks;
  `Abilities` holds permanent unlocks; `Loot` rolls weapons/drops; `Traps` contains 11 trap types.

## Persistence
- Two JSON saves under the user data dir (kept inside the project by `test.sh`):
  META (`Game.save`: cells, held, abilities, keys, bosses, explored, runs/wins/deaths, best
  depth, settings) and RUN (`Game.run`: active, seed, biome, idx, node, hp, charge, carried,
  mods, weapons, flasks, used). Writes are immediate on change.

## Presentation
- `RoomArt` picks a painted background by biome+style, adds parallax `BgLayer`, `NeonLayer`,
  rain (`exterior/arena/rooftop`), ambient embers/steam (foundry family) or wet glints (slums family),
  exit glow frames and code-drawn fallback art.
- New biomes reuse the existing painted sets: coolant/zero → foundry tiles + foundry/furnace
  backgrounds; spire → slums tiles + street/rooftop/interior backgrounds.

## Audio
- `Sfx.music("<biome>")` loads `assets/music/<biome>.ogg` lazily; `MUSIC_ALIAS` maps the new
  biomes onto the two existing loops (`coolant/zero → foundry`, `spire → slums`) until dedicated
  tracks exist.

## Tests
`./test.sh` runs 14 headless suites (smoke, region, combat, run, economy, view, feel, move,
forgive, abil, net, frame, jump, controls) and exits with the number of failed suites.
Dev-only probes live in `tools/` and are not part of the gate: `balance_probe.gd`,
`run_end_probe.gd`, `biome_nav_probe.gd`.
