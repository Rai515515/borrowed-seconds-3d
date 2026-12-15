# TASK BOARD (authoritative for this delivery)

Status legend: DONE = implemented + verified; IN PROGRESS; BLOCKED (external); NOT STARTED.

| ID | Task | Owner | Files | Status | Evidence |
|---|---|---|---|---|---|
| T-01 | Verify source project / engine / git | Exec | — | DONE | Godot 4.7.2, branch `movement/jump-unify`, HEAD `8417cba` |
| T-02 | Baseline full suite | QA | `test.sh` | DONE | 12/14 suites green, 2 defects |
| T-03 | Exit hall fires immediately (run ends after mod) | Gameplay | `scripts/gate_props.gd` | DONE | 350 ms door arm; `run_end_probe` + run suite |
| T-04 | Careless bot survives the Sentinel | Combat | `scripts/sentinel.gd`, `tools/combat_test.gd` | DONE | boss 200 HP, damage up, deterministic baseline loadout; combat 85/0 |
| T-05 | Pulse i-frame test regressed by recover tuning | Combat | `scripts/sentinel.gd` | DONE | recover timings restored; combat 85/0 |
| T-06 | DROWNED COOLANT own chunk library | World | `scripts/chunks_coolant.gd` | DONE | 16 chunks, 6 vertical, 0 nav failures |
| T-07 | SIGNAL SPIRE own chunk library | World | `scripts/chunks_spire.gd` | DONE | 18 chunks, 6 vertical, 0 nav failures |
| T-08 | ZERO HOUR own chunk library | World | `scripts/chunks_zero.gd` | DONE | 18 chunks, 6 vertical, 0 nav failures |
| T-09 | Register new libs, remove pools | World | `scripts/chunk_lib.gd` | DONE | biome probe layouts 10/10 |
| T-10 | Presentation mapping for new biomes | Art/UI | `room_art.gd`, `sfx.gd`, `world.gd`, `breakables.gd`, `time_platform.gd` | DONE | code-level reuse of existing painted sets |
| T-11 | Remove prototype dialog + metadata | Product | `world.gd`, `project.godot` | DONE | grep clean |
| T-12 | Safe exit counted as a death | Systems | `world.gd` | DONE | now `end_run(true, true)` (win + kept cells) |
| T-13 | Full final regression | QA | `test.sh` | IN PROGRESS | — |
| T-14 | Fresh local Web export | Build | `build/web` | NOT STARTED | — |
| T-15 | Local Android export | Build | `build/*.apk` | NOT STARTED | toolchain-dependent |
| T-16 | Delivery docs / matrix / handoff | Exec | `development/` | IN PROGRESS | — |
| T-17 | New painted art for biomes 2–4 | Art | `assets/art` | BLOCKED | no local generation; needs owner approval |
| T-18 | Complete per-tier animation sets | Art | `assets/art/player_frames` | BLOCKED | same; see docs/PLAYER_TIERS.md |

## Rules
- QA evidence must come from the real suite or an instrumented probe, not from code inspection.
- Do not mark BLOCKED items complete by reusing existing art without documenting it.
- Preserve owner-authored files and uncommitted work; never commit/push.
