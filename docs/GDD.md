# BORROWED SECONDS 3D — Game Design Document (v1, 2026-12-15)

## Pitch
Cyberpunk stylish-action game. You fight with borrowed time. Borrow seconds to slow the world and hit harder, then pay the debt back by fighting with style. Combat feel inspired by Devil May Cry. Boss design inspired by Hollow Knight (readable patterns, phases).

## Pillars
1. **Combat feels heavy and fast.** Hit-stop (tiny freeze on impact), camera shake, sparks, instant dodge-cancel.
2. **Style is rewarded.** Variety raises your rank; repeating one move or getting hit drops it.
3. **Time is money.** Seconds are your resource; debt makes the world fight back.
4. **Readable enemies.** Every attack has a visible telegraph (glow + sound) before it lands.
5. **Plays well on a phone.** Touch first, with an optional assist mode.

## Reference study (DMC → what we copy)
| DMC thing | Our version |
|---|---|
| Style meter D→SSS | Same 7 ranks, variety rule |
| Devil Trigger | **Overclock** (borrowed time, enemies slow) |
| Red orbs + shop | **Chips** + Pawn & Seconds shop |
| Launcher / air combos / Helm Breaker | Same verbs on the Chrono Blade |
| Guns keep enemies in the air | Pistol "Tick" |
| Enemies take turns attacking | **Attack tokens** (max 2 attackers at once) |
| Mission rank screen | Same: time, style, damage taken, debt |
| Bloody Palace | **Overtime** endless waves |
| Enemy Step | Stretch goal (M2) |
| DMC: Peak of Combat (official mobile game) | Proof DMC combat can work on touch — study its button layout |

## Core loop
Hub → pick mission → fight through 3–5 arenas → rank screen → earn Chips → shop → next mission. Overtime unlocks after Mission 1.

## Player verbs — weapon 1: Chrono Blade
(All timings are **starting values to tune in playtests**, not final.)
| Move | Touch input | Pad input | Effect |
|---|---|---|---|
| Ground string | Attack ×4 | X ×4 | 4 hits, last knocks back |
| Rush string | Attack ×2, pause 0.4 s, Attack | same | fast multi-hit |
| Heavy | Hold Attack 0.35 s | Hold X | guard break |
| Launcher | Swipe UP on Attack | Lock + back + X | launches enemy; hold = jump with it |
| Stinger | Swipe FORWARD on Attack | Lock + forward + X | dash thrust, closes gap |
| Air string | Attack ×3 in air | X ×3 | low gravity while hitting |
| Helm Breaker | Swipe DOWN on Attack in air | Lock + back + X in air | slam down |
| Tick (pistol) | Tap Gun | Y | small damage, keeps air juggle floating |
| Dodge | Dodge / swipe on joystick side | B | 0.25 s invulnerable, cancels any recovery |
| Perfect dodge | Dodge ≤ 0.15 s before a hit | same | **Second Saved**: 1 s world slow-mo + refunds 1 s debt |
| Jump | Jump | A | jump-cancel in air |
| Lock-on | Tap Lock (toggle) | RB | soft auto-target when off |
| Overclock | Hold Borrow | LT hold | see Time Debt |
| Heal | Hold Heal 1.0 s | D-pad down hold | spend 3 s of Seconds → 1 health cell; interrupted by hits (Hollow Knight "focus") |
| Weapon switch | Switch | LB | unlocks M3 (weapon 2: **Debt Gauntlets**, slow, heavy) |

Ability unlock (end of M3): **Rewind Dash**: dash through time-gates. Opens secret routes in earlier missions.

Touch extras: floating joystick on the left half; right-half drag orbits the camera; buttons can be resized; **Auto-Style assist** toggle (tap Attack repeatedly and the game varies moves for you, like DMC5's auto-assist), at a style penalty.

## Time Debt (the game's own hook)
- **Seconds bar:** max 10 s at start (upgradable). Earned by hitting enemies; higher style rank = more Seconds per hit.
- **Overclock** (hold Borrow): enemies run at 0.5× speed, player damage ×1.3, style gain ×1.5. Costs 1 Second per real second.
- **Borrowing:** if Seconds hit 0 you can keep Overclocking. The extra goes into **Debt** (cap 10 s).
- **Repaying:** earned Seconds pay Debt first. At rank S or higher, repayment is doubled.
- **The world bends with debt:**
  - Debt ≥ 5 s → **time-glitch zones** appear in the arena (enemies inside move 1.3× faster); neon flickers, background slows/rewinds.
  - Debt = 10 s → **The Collector** (elite) warps in.
  - Debt left at mission end → deducted from Chips, rank drops one letter.

## Style meter
Ranks D, C, B, A, S, SS, SSS. Starting thresholds 0 / 100 / 250 / 450 / 700 / 1000 / 1400 points.
- Each hit adds the move's style points × variety multiplier (the same move used 3+ times in your last 6 moves → ×0.3).
- Getting hit drops 2 ranks. Points decay each second, faster at higher ranks.
- Rank sets Seconds gain and end-of-mission Chips.

## Enemies — Region 1
| Enemy | Role | Attacks (telegraph) | Weakness | HP (start) |
|---|---|---|---|---|
| **Clocker** (thug drone) | melee grunt | swipe (0.6 s red glint), lunge (0.9 s) | launches easily | 100 |
| **Pinger** | flying ranged | slow orb (0.8 s charge) | juggle with Tick | 60 |
| **Riot Bailiff** | shield | shield slam AoE ring (1.0 s) | blocks light hits from the front; Heavy/Launcher breaks guard | 220 |
| **The Collector** (elite) | debt hunter | teleport slash combo (0.5 s flash) | perfect dodges; drops big Seconds | 600 |
All enemies: hitstun, launch, juggle (gravity ×0.35 for 0.6 s after each air hit), knockdown, death burst into Chips.

## Boss — The Pawnbroker (Hollow Knight-style)
25 m circular arena. 3 phases. Stagger meter: enough hits → stunned 3 s and juggle-able.
- P1: chain sweep (wide, jump it), coin barrage (dodge through).
- P2 (66% HP): + time-freeze zones (standing in one during Overclock drains double), summons 2 Clockers.
- P3 (33% HP): faster, combos chain, arena floor sections shift.
Start HP 3000.

## Region 1 — "Neon Pawn District"
| # | Mission | New thing | Arenas |
|---|---|---|---|
| Hub | Night Market | shop "Pawn & Seconds", mission board, Overtime gate | — |
| 1 | First Loan | tutorial; Clockers | 3 |
| 2 | Interest Rates | Pingers; vertical rooftop arenas | 4 |
| 3 | Repossession | Riot Bailiffs; unlock Debt Gauntlets + Rewind Dash | 4 |
| 4 | Foreclosure | mixed waves; scripted Collector; **dynamic arenas** (walls shift at debt thresholds, combat breaks walls into new paths, living background) | 5 |
| 5 | The Pawnbroker | boss | 1 |
| ∞ | Overtime | endless waves, 5 waves per floor, local best score | 1 |

Arena rule: doors lock → waves spawn → doors open. Each mission has one secret (needs Rewind Dash in replays).

## Mission rank
Score from: clear time, total style points, damage taken, debt left. Grades D→SSS. Chips paid by grade.

## Shop (Pawn & Seconds)
New moves (Rush string, Helm Breaker start locked), health cells, Seconds max +2, Overclock efficiency, Tick damage.

## Art direction (LAST — M5)
Cyberpunk night city, neon magenta/cyan, wet streets. Stylised low-poly, not realistic (cheap on phones, AI-friendly). Placeholders until then: Quaternius / Kenney CC0 models.
