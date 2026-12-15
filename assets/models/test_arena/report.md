# Test arena v2 — dressed (2026-12-15)
File: `bs3d_arena_test.glb` (+ `.blend`, `env_atlas.png`, turntable MP4). Build: `bs3d/scripts/build_test_arena.py [--render-still|--turntable]`. v1 greybox kept in `v1/`.

| Item | v1 | v2 |
|---|---|---|
| Triangles | 536 | 19,410 (greybox 536 + dressing 18,874, of which the skyline towers are ~4k) |
| Materials | 5 grid materials | same 5 grid materials (recoloured to a dark night yard) + 3 kit materials (`env_base`, `env_neon`, `env_wet`) |

**Unchanged (code can rely on them):** every v1 node name and position — `floor-col`, `wall_*-col`, `door_N/S/E/W-col` (slide/lock), `cover_*-col`, `platform-col`, `ramp-col`, `step_01-col`, door frames, and markers `spawn_player`, `spawn_enemy_01..04`, `door_*_marker`. Same 30 × 30 m layout, 1 m grid lines still on the floor.

**Added nodes:**
- `dressing` — one merged mesh: shopfront/brick facades 7–8.5 m tall on all 4 walls (lit shops, awnings, neon words RAMEN, NOODLE, TECH, BAR), corner pillars, brick lintels over the doors, TRAINING / SECONDS boards, a neon clock, 2 market stalls, 2 vending kiosks, dumpster, trash bags, crate stacks, 2 jersey barriers near the player spawn, 4 lamp posts, 3 overhead cables with lanterns, 3 blade signs, puddles, and a ring of 18 lit skyline towers outside the walls.
- `dressing-colonly` — collision for the props only (walls already have collision).
- `light_cyan_01`, `light_magenta_02`, `light_amber_03` — spots for optional OmniLight3D (no shadows).

Rough spots: facades are front-only (their backs are open; never seen from inside). No baked lighting; it relies on emissive neon + a few lights in Godot.
