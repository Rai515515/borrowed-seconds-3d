# Pass 7 "Feel Rebuild" - plan, decisions and status

IP rule: copy HOW Dead Cells and Hollow Knight work (rules, timings, structure). Never their art, characters, names, level layouts, audio or text.
All tuning numbers live in `config/feel.gd` (one file, commented). Status table at the bottom.

## Owner decisions (design; built in the phase named)

### World = hub mix (Phase 3)
- **Hub (Hollow Knight side):** one fixed, hand-made central district, identical every run, explored across runs and persistent (what you
  unlock stays unlocked). Rest terminals, locked routes, shortcuts that open for good (one-way doors, lifts).
- **Expeditions (Dead Cells side):** leave through gates into biomes built fresh each run from hand-made chunks + a per-biome layout graph.
  Every room 2-4 doors, side branches, a loop, secrets; each biome ends with 2-3 exits to DIFFERENT next biomes or back to the hub.

### New abilities open new areas (Phase 3, see ABILITY_MAP.md once written)
Permanent, never lost on death. Four abilities, each at a fixed spot, each unlocking locked hub routes AND expedition branches/biomes:

| # | Ability | Found | Opens (hub) | Opens (expeditions) |
|---|---|---|---|---|
| 1 | Wall-jump | reward of the first biome boss (Neon Slums) | rooftop shafts above the Safehouse | upper branches in Neon Slums, a new biome entrance |
| 2 | Air-dash | hub secret, reached with wall-jump | coolant channel with wide gaps | the flooded biome |
| 3 | Time-freeze | Foundry boss reward | crusher hall (moving hazards) | Foundry lower branch, timed shortcuts |
| 4 | Double-jump | end of the third biome | high ledges, the last hub gate | the final biome |

### Healing (Phase 2)
Hollow Knight-style: hold HEAL, stand still ~1.0 s channelling, interrupted by damage, restores a fixed chunk. Fuel = a meter filled by hits landed.
Whether channelling costs time debt is NOT decided: config flag `Feel.HEAL_COSTS_TIME_DEBT`, default OFF.

## Phases
0. Lag kill-test (done, passed on iPhone: worst room 59.9 fps).
1. Movement (Dead Cells feel): ramps, variable jump, apex hang, coyote, buffer, corner correction, ledge mantle, roll i-frames + cancel, down-strike pogo.
2. Forgiveness + combat + healing.
3. The merge: hub + expeditions + abilities + death rules.
4. Dynamic environment. 5. Bosses. 6. Art requests.

## Phase 1 numbers: before -> after (Feel.* in config/feel.gd)
| Value | Before (Pass 6a) | After |
|---|---|---|
| Ground accel / decel / turn | 2400 / 2800 / 2800 (0.12 s ramp, 0.10 s stop) | 2000 / 1700 / 4200 (0.14 s ramp, 0.16 s slide, reversal 0.13 s) |
| Air accel / decel / turn | 1920 / 2240 / 2240 | 1500 / 700 / 2600 (keeps momentum) |
| Jump | fixed height 84 px | hold = ~93 px with apex hang, tap = ~39 px hop (JUMP_CUT 0.6) |
| Gravity at the jump apex | full | x0.55 below 130 px/s (0.4 s hang) |
| Coyote / buffer | 0.10 / 0.12 | unchanged |
| Head-corner correction | none | up to 12 px |
| Ledge mantle | none | ledges within 16 px of the feet |
| Roll: cooldown / i-frames | 0.40 / 0.26 | 0.35 / 0.28; cancels any recovery; buffered 0.15 s |
| Down-strike | none | 720 px/s fall, bounce -400, 14 dmg; bounces off enemies, projectiles |
| Standard ATTACK button | fired on RELEASE (waited for a possible hold) | fires on PRESS (about 90 ms less lag); HEAVY has its own button |
