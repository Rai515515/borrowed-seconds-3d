# Night Market kit — Neon Pawn District (2026-12-15)
File: `bs3d_env_nightmarket_kit.glb` (+ `.blend`, `env_atlas.png`, lineup video). Build: `bs3d/scripts/build_nightmarket_kit.py`; pieces live in `bs3d/scripts/nm_kit.py` (the Mission 1 level and the dressed test arena are assembled from the same functions).

21 modular pieces, 3,824 triangles in total, all on a 4 m grid, ground at height 0, fronts face −Y (Godot +Z). Every piece with collision has a sibling `<name>-colonly` node (invisible box collision; Godot builds a static body on import).

| Piece | Tris | Size (m) |
|---|---|---|
| env_street_tile (wet asphalt) / env_sidewalk | 2 / 4 | 4×4 / 4×2 |
| env_shopfront_open (lit shop, counter, awning, neon word) | 738 | 4 × 7 tall |
| env_shopfront_shut (shutter down) | 102 | 4 × 7 |
| env_wall_plain (brick, pipes, back door, AC unit) | 202 | 4 × 7 |
| env_corner_pillar | 36 | 1 × 7.2 |
| prop_stall (market stall, striped roof, lanterns) | 224 | 3.4 × 1.6 × 2.6 |
| prop_lamp_post | 84 | 4.8 tall |
| prop_barrier (jersey barrier, low cover 0.85 m) | 30 | 2 long |
| prop_crate_stack | 120 | 1.9 × 1 × 1.7 |
| prop_vending_kiosk (full cover) | 52 | 1.2 × 0.9 × 2.2 |
| prop_dumpster / prop_trash_bags | 128 / 96 | |
| prop_sign_blade (vertical neon word, both faces) | 912 | 3 tall |
| prop_sign_board (flat neon word) / prop_sign_clock (11:55) | 480 / 98 | |
| env_stairs (smooth ramp collision) / env_platform (raised deck + rail) | 216 / 96 | |
| env_gate (shutter, code slides it) / env_gate_frame | 36 / 72 | 4 × 3.6 |
| env_tower (skyline block, lit windows) | 96 | backdrop |

Materials (3, shared by every kit piece and both levels): `env_base` (atlas), `env_neon` (same atlas, emissive), `env_wet` (same atlas, glossy roughness 0.12 for wet streets/puddles). One 1024² atlas: 8 big tiling-look cells (asphalt with puddles, paving tiles, brick, concrete, shutter, windows with lit panes, panels, wood) + flat neon colours.

Words on signs are an original 5×5 block font (RAMEN, NOODLE, TECH, BAR, PAWN, DEBT, LOANS, SECONDS, OPEN, MARKET, TRAINING, 24H). No real brands.

Rough spots: building facades are front-only (backs open); sign_blade is the heaviest prop (912 tris) because each letter pixel-run is a small box; no LODs.
