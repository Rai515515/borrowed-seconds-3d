# Technical spec

## Language & style
- GDScript with static types everywhere. Small scripts, one job each.
- **Composition:** reusable components (HitboxComponent, HurtboxComponent, HealthComponent, TelegraphComponent, KnockbackComponent).
- **State machines:** node-based states for player and enemies.
- **Data-driven:** moves, enemies, waves, shop items are `.tres` Resources in `data/`. Content agents edit data, not code.

## Combat
- `MoveData` resource: id, animation, damage, startup_s, active_s, recovery_s, cancel_from_s, cancels_into[], hitstop_s, knockback (Vector3), launch_height, style_points, input_pattern.
- Input buffer 0.15 s. Dodge may cancel any move after its active window. Jump-cancel in the air.
- Hitboxes are Area3D, enabled only during the active window. One hit per target per swing (hit registry cleared each move).
- **Hit-stop:** per-entity freeze (pause AnimationTree + hold velocity) for `hitstop_s`. **Never use `Engine.time_scale`** for hit-stop or Overclock.
- **Overclock / slow-mo:** every enemy and projectile reads `TimeDebt.world_scale` (a local time multiplier) in its own `_physics_process`. The player stays at 1.0.
- Juggle: airborne enemy gravity ×0.35 for 0.6 s after each air hit.
- **Attack tokens:** an EnemyDirector hands out max 2 attack tokens; enemies without a token circle at mid range.

## Camera
SpringArm3D third person with collision. Lock-on frames the player-target midpoint. Touch: right-half drag orbits, auto-recentre after 1.5 s idle. Shake on heavy hits (small, short).

## Animation
One humanoid skeleton for all humanoids. Quaternius UAL clips retargeted to it. AnimationTree: locomotion blend space + one-shot nodes for attacks. Gameplay drives movement (no root motion) so controls stay responsive.

## Performance budget (confirm numbers in Phase 0)
- Target 30 fps locked on Rahul's phone.
- Enemies on screen ≤ the Phase 0 enemy cap.
- ≤ ~100k visible triangles, ≤ ~120 draw calls, textures ≤ 1024², particles ≤ 200 alive.
- No real-time shadows except a player/enemy blob shadow. Levels use baked lighting (LightmapGI). Props via MultiMesh.
- Renderer: whichever passed Phase 0 (see DECISIONS.md).

## Testing
- `tools/run_tests.sh` must pass before any commit is called done.
- Unit tests (plain GDScript runner) for TimeDebt maths, StyleMeter maths, MoveData cancel rules.
- Smoke test: every scene loads and runs 120 frames headless with zero errors.

## Git
- One branch per milestone (`m1-combat`, …). Small commits with clear messages.
- Merge to `main` only after the gate passes.
- **Never touch or deploy the 2D project or its live site.**

## Android
Export preset arm64-v8a, landscape. Debug APK for tests. `tools/phone_perf.sh` for FPS checks on the phone.
