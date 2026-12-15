# RISK REGISTER

| ID | Risk | Likelihood | Impact | Mitigation / status |
|---|---|---|---|---|
| R-01 | New biome chunks have unreachable exits | Low | High | `biome_nav_probe` + run-suite 10-seed walk; all pairs pass |
| R-02 | Boss tuning makes the careful-bot gate flaky | Medium | Medium | Seeded RNG + baseline loadout; careless/careful margins checked (careless dies ~14 s, careful wins untouched) |
| R-03 | Biome 2–4 look like reused art | Certain | Medium | Documented; reuse of existing painted sets is explicit. New art BLOCKED |
| R-04 | Biome 2–4 music is a reused loop | Certain | Low | `MUSIC_ALIAS`, documented |
| R-05 | Two later biomes reuse existing bosses | Certain | Medium | Only two boss rigs exist; documented. Boss order is still distinct (Spire = Enforcer, Coolant/Zero = Clockmaker) |
| R-06 | Web export is heavy / threading | Medium | Medium | Existing single-threaded presets; verify local serve boot |
| R-07 | Android export toolchain (JDK/SDK/keystore) missing | Medium | Medium | Attempt debug first; release only if key exists. Report exact blocker |
| R-08 | Test suite timing flakes under load | Medium | Low | Physics fixed at 60; balance seeds; rerun a failing suite once before treating as regression |
| R-09 | New `.uid` files / imports pollute the tree | Low | Low | Godot-generated, expected; do not delete |
| R-10 | Owner's uncommitted work overwritten | Low | High | No commits, no resets; only targeted edits; `git status` reviewed |
| R-11 | Per-tier animation gaps (known) | Certain | Medium | Documented in docs/PLAYER_TIERS.md; BLOCKED on generation |
| R-12 | Art generation needs paid connectors | Certain | High | Not used without owner approval; recorded as blocker |

## Explicit non-risks
- Save compatibility: no new keys.
- Hub graph: unchanged.
- Input schemes: unchanged.
