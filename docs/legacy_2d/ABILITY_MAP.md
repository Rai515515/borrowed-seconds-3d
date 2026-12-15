# ABILITY MAP (Pass 7 Phase 3)

Four permanent abilities. Never lost on death. Stored in the save (`Game.save.abilities`). All numbers: `config/feel.gd`.
Mechanics only: nothing here copies another game's names, art, levels or text.

| Order | Ability | What it does | Found | Opens in the HUB | Opens in EXPEDITIONS |
|---|---|---|---|---|---|
| 1 | WALL-JUMP | Press into a wall in the air to slide; jump kicks you off it (not on "slick" walls) | Reward for the NEON SLUMS boss (touch its Grid Uplink) | Grip Shaft (480 px of bare walls) -> Roof Garden | The Neon Slums exit door to SIGNAL SPIRE |
| 2 | AIR-DASH | ROLL in mid-air = a fast sideways dash, once per jump (resets on landing, wall-kick, pogo) | Shrine in the ROOF GARDEN (needs 1) | Coolant Span (360 px gap under a low ceiling) -> Coolant Dock | The Foundry exit door to DROWNED COOLANT, Coolant Dock gate |
| 3 | STASIS (TIME-FREEZE) | FREEZE button: moving hazards, platforms, projectiles and Stasis Gates stop for 3 s (6 s cooldown) | Reward for the FOUNDRY STACKS boss | Stasis Hall (a solid Stasis Gate) -> Zero Hour Vault | The Signal Spire exit door to ZERO HOUR |
| 4 | DOUBLE-JUMP | Jump once more in mid-air | Shrine in the ZERO HOUR VAULT (needs 3) | High Walk (a 165 px slick wall) -> the Zero Hour gate, and a loop back to the Dock | The Foundry exit door to ZERO HOUR |

## Intended order
1. Start: Safehouse, Market Row, Clock Plaza, Foundry Yard. Expedition gates: NEON SLUMS (Run Door), FOUNDRY STACKS.
2. Slums boss -> WALL-JUMP. Grip Shaft opens -> Roof Garden (AIR-DASH shrine, SIGNAL SPIRE gate, lift shortcut).
3. AIR-DASH -> Coolant Span -> Coolant Dock (DROWNED COOLANT gate).
4. Foundry boss -> STASIS. Stasis Hall opens -> Zero Hour Vault (DOUBLE-JUMP shrine).
5. DOUBLE-JUMP -> High Walk -> the ZERO HOUR gate; the walk also loops back to the Dock.

## Reachability (tested in `tools/net_test.gd` + `tools/abil_test.gd`)
| Abilities owned | Hub rooms reachable | Expedition biomes reachable |
|---|---|---|
| none | Safehouse, Market, Span*, Plaza, Shaft*, Yard, Hall* (* = you can enter but not cross) | Slums, Foundry |
| + wall-jump | + Roof Garden | + Signal Spire |
| + air-dash | + Coolant Dock, High Walk (from the dock side) | + Drowned Coolant |
| + stasis | + Zero Hour Vault | + Zero Hour |
| + double-jump | everything (High Walk crossed, Zero Hour gate) | all five |
Each gate room is also played by a scripted bot: passable with its ability, NOT passable with none, any single other ability, or all three others.

## Hub shortcuts (permanent once switched on)
- ROOF LIFT: Roof Garden <-> Safehouse. Switch it on in the Roof Garden first.
- VAULT LIFT: Zero Hour Vault <-> Safehouse. Switch it on in the Vault first.

## Expedition exit doors (2-3 per biome, all to DIFFERENT places, one is always the hub)
| Biome | Doors |
|---|---|
| 1 Neon Slums | Foundry (open) / Signal Spire (needs wall-jump) / Hub |
| 2 Foundry Stacks | Drowned Coolant (needs air-dash) / Zero Hour (needs double-jump) / Hub |
| 3 Drowned Coolant | Signal Spire / Hub |
| 4 Signal Spire | Zero Hour (needs stasis) / Hub |
| 5 Zero Hour | Neon Slums (new loop) / Hub |
Biomes 3-5 are PLACEHOLDERS: they reuse the Foundry / Slums chunks until their own chunks and art exist (ART_REQUESTS.md).

## Death rules
Lost: run weapons, mods, items and unbanked ("carried") cells. Kept: abilities, hub shortcuts, banked cells, permanent upgrades.
Cells are banked at any hub REST TERMINAL (also full heal + sets your respawn). Walking out through a hub exit door keeps what you carry; dying does not.
