# DEVELOPMENT LOG

## 2026-12-08 → 2026-12-09 — Completion pass

### Discovery
- Verified the authoritative project: `/home/rahul/borrowed-seconds`, Godot 4.7.2, branch
  `movement/jump-unify`, HEAD `8417cba`, clean tree at start.
- Read PROJECT_STATUS, AGENT_HANDOFF, TASK_BOARD, TEST_REPORT, HANDOFF, MORNING, PASS7_PLAN,
  ABILITY_MAP, DECISIONS, ART_INVENTORY, docs/PLAYER_TIERS.
- Ran the 14-suite baseline: 12 green; combat and run failing.

### Defect 1 — run ends after choosing a mod
- Reproduced in isolation with `tools/run_end_probe.gd`.
- Root cause: hub door in `exit_hall` receives `body_entered` against the player's pre-teleport
  position (uplink and hub door share a wall).
- Fix: 350 ms arm delay in `BiomeExit._ready()`.
- Verified: probe and run suite both reach `exit_hall` with `run=true`.

### Defect 2 — careless boss bot survives
- Built `tools/balance_probe.gd` (Sentinel only, HP timeline).
- Found the test inherited an upgraded weapon from earlier cases; reset the baseline loadout in
  `start_arena()`.
- Tuned Sentinel HP/damage; restored recover timings after a PULSE dodge regression.
- Verified: combat suite 85/0; careless dies, careful wins untouched.

### Content — biomes 2–4
- Replaced the `pool` placeholders in `ChunkLib.BIOMES` with three own libraries.
- DROWNED COOLANT: 16 chunks (10 rooms + 6 vertical), currents/geysers/pressure hazards.
- SIGNAL SPIRE: 18 chunks, antenna/rooftop hazards, Sentinel boss.
- ZERO HOUR: 18 chunks, timed doors/collapsing plates/crushers, Clockmaker boss.
- Added `tools/biome_nav_probe.gd`; all three report 0 failed entrance→exit pairs and 10/10 valid
  layouts.
- Mapped backgrounds, tiles, ambience, breakable sets and music to the existing painted sets.

### Product cleanup
- Removed the prototype dialog and grey-box metadata.
- Safe hub exit now records a win instead of a death.

### Verification
- Combat suite 85/0 after the fixes.
- Full 14-suite regression and fresh builds: see `TEST_REPORT.md` and `BUILD_REPORT.md`.
