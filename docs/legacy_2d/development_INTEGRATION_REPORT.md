# INTEGRATION REPORT

## Shared interfaces touched
| Interface | Change | Consumers | Risk |
|---|---|---|---|
| `ChunkLib.BIOMES` | coolant/spire/zero now point at own `lib` instead of `pool` | RunGen, NetGen, world, HUD, tests | Low — same def contract |
| `World._art` ambience | foundry-family ambience also for coolant/zero | visual only | None |
| `RoomArt.bg_name` / `_load_tiles` | new biome → existing painted sets | visual only | None |
| `Sfx.music` | `MUSIC_ALIAS` for new biome names | world, tests | Low — requested name still recorded |
| `Breakables.place` | foundry prop set for coolant/zero | visual only | None |
| `TimePlatform` tiles | foundry platform set for biomes 1/2/4 | visual only | None |
| `World.take_biome_exit(-1)` | `end_run(true, true)` | HUD stats, save | Low — matches "walked out alive" |
| `BiomeExit` | 350 ms arming | all expedition exit halls | Low — see D-01 |
| `Sentinel` | HP/damage up | combat, economy, run tests | Medium — covered by balance gate |
| `tools/combat_test.start_arena` | baseline loadout reset | balance gate only | None |

## New modules
- `scripts/chunks_coolant.gd` (16 defs + builds)
- `scripts/chunks_spire.gd` (18 defs + builds)
- `scripts/chunks_zero.gd` (18 defs + builds)
- `tools/balance_probe.gd` (dev-only)
- `tools/run_end_probe.gd` (dev-only)
- `tools/biome_nav_probe.gd` (dev-only, optional `--biome=N`)

## Backward compatibility
- Chunk ids are namespaced (`c_`, `p_`, `z_`) and do not collide with Slums/Foundry/Hub ids.
- `pool` remains supported by `ChunkLib.biome_ids()` for any future placeholder, but no biome uses it.
- Saves are unchanged: no new save keys; `wins`/`deaths` semantics only differ for the safe-exit path.

## Dependency check
- No new third-party libraries, plugins or assets.
- New scripts are plain GDScript with existing global classes (`Traps`, `RunProps`, `ChunkVert`,
  `Sentinel`, `Clockmaker`, `DonorCell`, `TimeLift`, `Terminal`).
- Android/Web export presets unchanged.

## Integration verification
- `biome_nav_probe` for biomes 2–4: 0 failed socket pairs, 10/10 valid layouts.
- Full `./test.sh` after integration: see TEST_REPORT.md.
