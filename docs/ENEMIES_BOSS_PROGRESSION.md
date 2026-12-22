# BORROWED SECONDS 3D — Enemies, Collector boss, progression (Draft 2 spec)

Written 16 Dec by the Claude Duet channel after Rahul's Draft 1 play: "the enemies have the same movement and repetitive
patterns, no bosses … no attributes or powerups, no upgradations". All numbers are **starting values in data files**;
tune them with the bot, never hard-code them. Everything here fits the time-debt brief: you borrow Seconds to fight,
debt has a cost, Chips are what you earn.

Rule for every enemy attack: **readable telegraph first** (the `telegraph_glow` material ramps red/magenta during
`startup_s`, plus a sound cue), then the hit. No attack may land with less than 0.45 s of telegraph. Every enemy gets a
distinct silhouette, a distinct way to move, and a distinct answer from the player.

## 1. Enemy roster for Mission 1

| Enemy | Model (pack) | HP | Moves like | Attacks (telegraph s / dmg) | Player's answer |
|---|---|---|---|---|---|
| Clocker (brawler) | `clocker/bs3d_enemy_clocker.glb` | 100 | circles at 4–6 m, jogs in | Swipe 0.6 / 10; Lunge 0.9 / 16 | dodge late, punish recovery, launch |
| Clocker **Rusher** (variant) | same mesh, amber tint override, scale 0.92 | 80 | never circles; zig-zags straight in at 5.5 m/s | 3-hit flurry 0.5 / 6 ×3 (each hit has its own 0.25 s flash) | dodge through, it is open 1.0 s after |
| Clocker **Winder** (variant) | same mesh, cyan tint, scale 1.05 | 140 | keeps 6–8 m away | Spin-wind 1.2 → 360° spin, 2.2 m radius / 14, 1.5 s open after | jump or back off, then juggle |
| **Riot Bailiff** | `bailiff/bs3d_enemy_bailiff.glb` | 260, shield 75 | slow advance 1.8 m/s behind the shield | Shield bash 0.7 / 14 (pushes 5 m); **Slam** 1.0 → ground ring 3.5 m / 18, ring shown on the floor while charging | front hits are blocked (spark + "BLOCK" pop) and fill nothing. **Heavy, Launcher, Helm Breaker or a 3-shot Tick burst break the guard** → 2.5 s stagger, then he is launchable. Hits from behind skip the guard |
| **Pinger** (drone) | `pinger/bs3d_enemy_pinger.glb` (body + `rotor`, spin rotor 20 rad/s) | 50 | hovers 2.6 m up, strafes, keeps 8–12 m away, bobs ±0.15 m | Orb: lens charges 0.8 s, then a slow orb (7 m/s, homing 30°/s for 1 s) / 8; every 3rd volley is a 3-orb fan | Tick shoots it down (2 Ticks = knockdown to the ground, where it can be juggled for 2 s); orbs can be **slashed back** with a sword hit timed in the last 0.15 s (+style "RETURNED") |
| **The Collector** (boss) | `collector/bs3d_boss_collector.glb`, scale 1.3 | see §2 | | | |

Behaviour notes (`EnemyDirector` stays the referee):
- Attack tokens stay 2, but **ranged attacks use their own single token** so a Pinger can fire while two melee enemies wind up.
  Max 1 Bailiff Slam charging at a time.
- Every enemy type has its own `EnemyData.tres` + MoveData `.tres` files. Variants are data + tint override, not new scripts.
  Bailiff and Pinger get their own scripts (`enemies/bailiff/bailiff.gd`, `enemies/pinger/pinger.gd`) that reuse the Clocker's
  state names where possible (`idle, approach, windup, strike, recover, hitstun, airborne, knockdown, dead`) + `guard`, `stagger`.
- Animations (UAL1 + retargeted UAL2 on the same rig): Bailiff walk `U2_Walk_Formal_Loop` (or `Walk`), bash `U2_Melee_Hook`,
  slam `U2_OverhandThrow`, stagger `U2_Hit_Knockback`. Collector: idle `U2_Idle_Shield_Loop`-style or `Idle`,
  slashes `U2_Sword_Regular_A/B/C`, dash `U2_Sword_Dash_RM`, spin `U2_Spell_Simple_Shoot`/any 360 clip. Pick the closest
  existing clip and re-measure `hit_frame_s` so the visible hit lands when the telegraph ends.
- Telegraph colours: Clockers red, Bailiff amber (glow + floor ring decal), Pinger red lens, Collector magenta→white.
- Rotor spin and hover bob are code, not animation.

### Encounters (Mission 1, replaces the plain waves)
| Where | Mix | Twist |
|---|---|---|
| Arena 1 "Break the shakedown" | wave 1: 3 Clockers · wave 2: 2 Clockers + 1 Rusher + 1 Pinger | teaches the Pinger: Mara line "Shoot the drone down with Tick (K)!" |
| Alley 1 | Courier chase (from SCOPE_PLAN) + 2 Pingers on the rooftops | |
| Arena 2 "Hold the court" (60 s) | keeps 3–4 alive from: Clocker, Rusher, Winder, 1 Bailiff at 20 s | Bailiff entry = Mara: "Shields don't care about combos — hit it HEAVY." |
| Alley 2 | 1 Bailiff in the narrow lane + 1 Pinger behind it | |
| Arena 3 | wave 1: 2 Clockers + Winder + Pinger · wave 2: Bailiff + 2 Rushers · then **the Collector** | |
Alive cap stays 8 (6 on the web twin). Spawns use the existing markers; flying spawns at marker + 2.6 m.

## 2. The Collector — Mission 1 boss (three phases)
Story: the Pawnbroker's debt collector. He collects *time*: his hits steal Seconds, and his mask is a clock that counts
down your debt. Arena 3 only. Boss bar top-centre: name "THE COLLECTOR", HP 1000, a stagger bar under it.

**Rules for the whole fight**
- Immune to launch until staggered. Stagger meter fills from hits (heavy ×2, Tick ×0.5, perfect dodge +8 %); full → 3 s stun, launchable, takes ×1.25 damage. Meter needed: 100 / 120 / 140 by phase.
- Each of his hits that lands also **steals 1 Second** (pops "-1s" in magenta). If you have 0 Seconds it adds 1 Debt.
- One attack at a time; 0.8–1.4 s gaps between attacks (shorter in later phases). Minions only in phase 2.
- Phase change at 66 % and 33 % HP: he plants the scythe, 1.5 s invulnerable roar, mask flashes, Mara line.

| Phase | HP | Moves (telegraph s / dmg) | Idea |
|---|---|---|---|
| 1 "Notice" | 100–66 % | **Reap** wide horizontal scythe sweep, 3.2 m arc, 0.7 / 16 · **Hook** short dash + upward slash, 0.6 / 14 (launches the player if he's grounded) · **Tally** 3 thrown clock-hands (straight lines, 0.8 / 8 each) | learn his reach, punish the 1.1 s recovery after Reap |
| 2 "Foreclosure" | 66–33 % | Phase 1 moves + **Blink Cut**: vanishes (magenta smoke 0.5 s), reappears behind the player, 0.5 / 22 — the old teleport-slash · **Calls in the debt**: every 25 s summons 2 Clockers (or 1 Bailiff once) | crowd + boss; Pingers off |
| 3 "Final Demand" | 33–0 % | faster (gaps 0.6–0.9 s) + **Midnight**: jumps to arena centre, 1.6 s charge, the floor shows 12 clock-sector wedges, 4 of them light up in turn (0.35 s each) and blast (20 each) — stand in a dark wedge · **Overdue** (below 15 %): every hit he lands also adds 1 Debt | the test: read the wedges, then finish him |

Defeat: slow 0.5 s world_scale freeze (via `TimeDebt.world_scale`, never `Engine.time_scale`), mask cracks, drops a big
Chip burst (300) and the **Collector's Key** (story item, opens the pawn shop door = mission end).
Checkpoint: dying in the boss fight restarts the boss fight from phase 1 with full HP and 5 Seconds, not the arena.

Telegraphs: every move flashes the mask + scythe edge (`telegraph_glow`) and has a floor decal where it hits (arc for Reap,
line for Tally, circle behind the player for Blink Cut, wedges for Midnight). The decal appears at telegraph start.

## 3. Progression — attributes, power-ups, upgrades

### Currency and save
- **Chips** (existing GameState/Save): kills (Clocker 10, Rusher 8, Winder 14, Bailiff 30, Pinger 12), Courier bonus 150,
  Collector 300, rank bonus (D 0, C 50, B 100, A 200, S 350). Debt left at mission end takes **10 % per Debt second** off
  the mission's Chips ("interest").
- Everything bought is saved (Save autoload) and shown on the pause screen.

### Attributes (stat upgrades, 3 levels each, bought in the shop)
| Attribute | Lv1 / Lv2 / Lv3 | Price (Chips) |
|---|---|---|
| Vitality — max HP | 100 → 125 / 150 / 200 | 200 / 400 / 700 |
| Reserve — max Seconds | 10 → 12 / 14 / 16 | 250 / 450 / 750 |
| Edge — sword damage | +10 % / +20 % / +30 % | 250 / 500 / 800 |
| Tick Mag — Tick shots before reload pause, Tick damage | 6 → 8 / 10 / 12, +10 % each | 150 / 300 / 500 |
| Credit Line — Debt cap before the Collector notices | 10 → 12 / 14 / 16 | 200 / 400 / 600 |

### Buyable moves (each one data + a state, unlocked by a Save flag; the move list on pause shows locked ones greyed)
| Move | Input | What it does | Price |
|---|---|---|---|
| **Rewind Step** | dodge in the air | air dodge, 4 m, i-frames 0.2 s, once per jump | 300 |
| **Second Hand** | hold J 0.6 s after a ground string | 360° spin slash, 2.5 m radius, pushes back, costs 1 Second | 400 |
| **Round Trip** | J during stinger recovery | stinger follow-up: back-flip slash that launches | 450 |
| **Collect Call** | hold K on a locked target 0.5 s | Tick tether pulls a light enemy (Clocker/Pinger) to you, or you to a heavy one (Bailiff/Collector) | 500 |
| **Overtime** | E + J while Overclocking | finisher: 1.2 s cinematic flurry on the lock target, 60 dmg, costs 4 Seconds | 700 |

### Arena pickups and power-ups (drops and breakables, 8 s life, magnet within 3 m)
| Pickup | Source | Effect |
|---|---|---|
| Health shard (green) | 20 % of kills | +12 HP |
| Second orb (cyan) | 25 % of kills, every Pinger | +1 Second (repays Debt first) |
| **Rush Hour** (amber hourglass) | 1 time-capsule crate per arena (breakable, 3 hits) | 12 s: attack speed ×1.25, style decay halved |
| **Golden Minute** (gold coin) | Bailiff kill | 20 s: Chips ×2 |
| **Grace Period** (white clock) | Collector phase change, once | 6 s: no Second drain during Overclock |
Pickups show a small icon + timer ring under the HP bar while active. No pickup lasts past an arena clear.

### Shop — "Pawn & Seconds"
- Where: after the rank screen ("Visit the pawn shop") and from the title/training menu. Hub comes later (Leap B).
- Screen: three tabs (Attributes / Moves / Consumables), each item: name, one-line effect, price, owned level. Keyboard + pad.
- Consumables (carry 1 each into the next run): Spare Battery (Tick refill once, 80), Patch Kit (heal 40 HP once, 120),
  Cold Coffee (start the mission with Overclock full for 5 s, 100).
- Starting Chips on a fresh save: 0. One clean Mission 1 at rank B ≈ 700–900 Chips → roughly 2 purchases per run.
  The bot gate in the prompt checks this number.

## 4. What the player should feel after Draft 2
- Arena 1 teaches Tick on the Pinger; Arena 2 teaches the guard-break on the Bailiff; Arena 3 mixes them; the Collector tests
  all of it with patterns you can learn.
- Every run pays Chips; every shop visit makes the Debtor visibly stronger or adds a move.
