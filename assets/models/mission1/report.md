# Mission 1 "First Loan" — playable level (2026-12-15)
File: `bs3d_level_mission1.glb` (+ `.blend`, `env_atlas.png`, fly-through video, `mission1_layout_map.png`, 3 preview stills). Build: `bs3d/scripts/build_mission1.py [--stills|--flythrough|--map]`.

Built only from the Night Market kit. 55,596 triangles for the whole level including the skyline (so under ~60k even if everything were on screen; normally one arena + skyline is visible, 15–20k). 3 materials in total (`env_base`, `env_neon`, `env_wet`).

## Layout (walk direction = Blender +Y = Godot −Z)
| Part | Blender area (m) | What's there |
|---|---|---|
| Start street | x −4..4, y −14..−6 | `spawn_player` (0, −12), lamp, OPEN sign |
| `gate_01` → **Arena 1 Market Square** | 24 × 24, y −6..18 | 6 market stalls, 2 vending kiosks, 3 barriers, 2 crate stacks, 4 lamps, 3 lantern cables, blade signs, paved centre, MARKET / SECONDS arches |
| `gate_02` → Alley 1 | 8 × 12 | dumpster, trash, crates, 2 lamps, BAR / DEBT blade signs, cables |
| `gate_03` → **Arena 2 Back Court** | 24 × 20, y 30..50 | raised 1.5 m deck along the east side with stairs, crate stacks (one on the deck), vending pair, dumpster, barriers |
| `gate_04` → Alley 2 | 8 × 12 | lamps, cables, puddle |
| `gate_05` → **Arena 3 Pawn Plaza** | 28 × 28, y 62..90 | the Pawn & Seconds shop wall with the big neon clock, PAWN / SECONDS / 24H boards, 7 barriers, 3 stalls, vending pair, 6 lamps; `mission_end` at its door |

Buildings are 7.5–11.5 m tall facades (lit shops, shutters, brick walls, windows); a ring of lit towers sits outside as the skyline.

## Nodes for code
- `zone_start`, `zone_a1`, `zone_alley1`, `zone_a2`, `zone_alley2`, `zone_a3`, `zone_sky` — merged visual meshes (3 materials each → ~21 draw calls for the whole level).
- `zone_*-colonly` — merged static collision per zone (floors, walls, props, stairs ramp). The skyline has none.
- `gate_01-col` … `gate_05-col` — separate gate shutters, modelled **closed**, 4 m wide × 3.6 m. Slide them up ~3.8 m to open.
- `arena_01_zone`, `arena_02_zone`, `arena_03_zone` — empties drawn as cubes; their **scale = half size** of the trigger box (enter it → lock that arena's gates).
- Enemy spawns: `spawn_a1_01..07`, `spawn_a2_01..06` (two of them on the deck at 1.5 m), `spawn_a3_01..08`.
- `mission_end` — in front of the pawn shop.
- `light_<colour>_<nn>` (9) — optional OmniLight3D spots (no shadows).

Godot coordinates: Blender (x, y, z) → Godot (x, z, −y). Player starts at Godot (0, 0, 12) facing −Z.

Rough spots: no baked lighting (looks rely on emissive neon + a few lights + glow); no navmesh in the file (Godot bakes it); facades are front-only; cables and lanterns are static.
