# DECISIONS (engineering, this delivery)

Chronological. Owner-authored product decisions remain in the top-level `DECISIONS.md`; this file
only records engineering choices made autonomously during completion work.

## D-01 — Exit-hall door arming (`scripts/gate_props.gd`)
**Problem:** after choosing a mod, `_next_biome()` teleports the player into `exit_hall`. The hub
door sits on the same wall as the Grid Uplink. Godot reported `body_entered` for the hub door
against the player's *pre-teleport* physics position, so the run ended instantly (`room=safehouse`,
`run=false`).
**Decision:** `BiomeExit` ignores bodies for 350 ms after `_ready()` (`_arm_until`).
**Why:** the event is a same-frame teleport artifact, not a real overlap. 350 ms covers two physics
ticks plus room construction without being noticeable to a player. Rejected alternatives: keying on
`to == -1` (would break the legitimate hub door) and `set_deferred` only (timing still racy).
**Verified:** `tools/run_end_probe.gd` now reports `room=exit_hall run=true`; run suite green.

## D-02 — Boss balance gate must use the baseline loadout (`tools/combat_test.gd`)
**Problem:** combat suite reported the careless bot winning with the boss at 0 HP. The Player node
survives the whole suite, so earlier tests left an upgraded weapon equipped. The gate was measuring
carried-over gear, not the boss.
**Decision:** `start_arena()` resets melee/ranged to `blade`/`pistol` tier 1, refills ammo and
re-applies the weapon look after `Game.wipe_save()`.
**Why:** the gate is "can a careless player facetank the *baseline* Sentinel?".
**Verified:** careless dies at ~14 s with the boss near half HP; careful wins untouched.

## D-03 — Boss tuning (`scripts/sentinel.gd`)
**Decision:** `MAX_HP 150 → 200`; bash/pulse 26 → 38, slam 20 → 28, wave/shell 14/14 → 18/20.
Recover timings left at the original 1.0/0.85 s.
**Why:** the careless bot must actually die; the careful bot must still win comfortably. An earlier
attempt to shorten recover windows regressed the PULSE dodge-through check (a leftover shell hit the
player before the dodge), so recover was restored and pressure came from HP/damage instead.
**Verified:** combat suite 85/0, both balance checks green.

## D-04 — New biome chunk libraries instead of pooling
**Decision:** implement `chunks_coolant.gd`, `chunks_spire.gd`, `chunks_zero.gd`, remove the
`pool` fallback from `ChunkLib.BIOMES`.
**Design constraints honoured:**
- 12+ chunks per biome, 6 vertical connectors each (the established minimum).
- Every vertical chunk passes every entrance→exit pair in `NavCheck`.
- Geometry patterns are copied from the validated Slums/Foundry rooms; room titles, hazards,
  enemy mixes, signs and boss arenas are biome-specific.
- Bosses are the two existing rigs (Sentinel in the Spire, Clockmaker in Coolant/Zero) because no
  other boss art/scripts exist. This is recorded as a limitation, not hidden.
**Why:** the biomes were designed (names, order, ability gates, exit graph) but had no content.
Pooling made three of five biomes literal duplicates of other biomes.

## D-05 — Presentation reuse for new biomes
**Decision:** map coolant/zero to the Foundry tile + background + ambience family and spire to the
Slums family; add `Sfx.MUSIC_ALIAS` so coolant/zero play the Foundry loop and spire the Slums loop.
**Why:** no dedicated art/audio exists locally, and silent music or blank backgrounds would be a
regression. Reuse is explicit and documented; it is not presented as new art.

## D-06 — Safe exit counts as a completed run
**Problem:** walking out through the hub door called `end_run(false, true)`, so the HUD counted a
successful return as a death and `wins` could never rise.
**Decision:** `take_biome_exit(-1)` calls `end_run(true, true)`.
**Why:** the run is completed alive; carried cells are kept and a win is recorded. Abandon via the
pause menu still counts as a loss (unchanged).

## D-07 — No new main menu / title screen
**Observation:** launch goes straight into the Safehouse; the design docs describe this as intended
and no owner document requests a title screen.
**Decision:** do not invent one. Polish the existing in-game MAP/settings surface instead.

## D-08 — Prototype copy removed
`project.godot` description and the "PROTOTYPE 0.1 COMPLETE" dialog are removed; the shipped product
must not identify itself as a grey-box prototype.
