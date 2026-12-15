# BORROWED SECONDS — PROJECT BRIEF

## Product
A single-player, touch-first (also keyboard) 2D action roguelite in a neon-watercolour cyberpunk
setting. The player is a "Borrower" who steals time from the Grid, fights through five expedition
biomes, earns permanent abilities and hub shortcuts, and banks stolen cells between runs.

## Identity (locked)
- Art direction: NEON WATERCOLOR CYBERPUNK, signature neon magenta `#ff2fb4`.
- The existing project is the source of truth. This brief does not redesign it.
- Tone: rain-soaked slums, flooded coolant works, antenna spires, the Grid's cold core.
- Names, characters and text are original; no copied game content.

## Core loop
1. Start in the Safehouse (hub district, 11 hand-made rooms).
2. Enter an expedition through a Run Door. Each biome is a seeded sequence of hand-made chunks
   (start → 6–10 rooms → boss).
3. Fight, steal time, break scenery, loot cells/weapons/mods, find Grid Keys and caches.
4. Beat the biome boss, touch the Grid Uplink, choose 1 of 3 run mods.
5. In the exit hall choose the next biome (some doors need an ability) or return to the hub.
6. Walking back alive keeps carried cells (bank them at a rest terminal). Dying loses them.
7. Permanent: abilities, Grid Keys, hub shortcuts, banked cells, upgrades, boss records, story chapters.

## Abilities (permanent, in unlock order)
1. WALL-JUMP — Slums boss reward.
2. AIR-DASH — Roof Garden shrine (needs 1).
3. STASIS / TIME-FREEZE — Foundry boss reward.
4. DOUBLE-JUMP — Zero Hour Vault shrine (needs 3).

See `ABILITY_MAP.md` for the exact gate rooms and the tested reachability matrix.

## Biomes
| # | Biome | Boss | Notes |
|---|---|---|---|
| 0 | NEON SLUMS | THE ENFORCER (Sentinel) | tutorial + first ability |
| 1 | FOUNDRY STACKS | THE CLOCKMAKER | freeze it mid-rewind |
| 2 | DROWNED COOLANT | THE CLOCKMAKER | currents, geysers, flooded works |
| 3 | SIGNAL SPIRE | THE ENFORCER | antenna farms, turrets, snipers |
| 4 | ZERO HOUR | THE CLOCKMAKER | timed doors, collapsing plates, the core |

Biomes 2–4 previously reused other biomes' chunks. They now have their own chunk libraries
(`scripts/chunks_coolant.gd`, `chunks_spire.gd`, `chunks_zero.gd`), each with 16–18 rooms.
They still share the two existing painted tile/background sets because no new environment art
exists locally (see RISK_REGISTER.md / ART_REQUESTS.md).

## Controls
Touch (STANDARD scheme): left joystick moves; tap right side = light attack; hold = heavy;
swipe sideways = dodge/roll; swipe up = jump; buttons for JUMP / ATTACK / HEAVY / ROLL / GUN /
FREEZE / FLASK. MAP button opens the map + settings (controls scheme, opacity, size, layout edit,
reduce camera/shake, damage numbers, music, debug, restart, erase save, abandon run).

Keyboard: A/D or arrows move, Space/W/Up jump, J light, K heavy, L pistol, E freeze, F flask,
Shift dodge, S+J down-strike, M map, F3 debug, F4 shake, R reset room.

## Definition of done used for this delivery
Implemented + integrated + automated tests green + locally runnable build + documented limitations.
Art that requires new generation is reported as BLOCKED, never substituted or faked.
