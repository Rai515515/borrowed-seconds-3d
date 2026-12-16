# BORROWED SECONDS 3D — Purpose and scope plan (15 Dec 2026)
Built from Rahul's brief (owner decisions stay as they are: Android-first, DMC missions + Overtime, time debt, Region 1).

## Why draft 1 feels like a zombie-wave game
| Missing | What fixes it (from the brief) |
|---|---|
| A reason to fight | Story: you are the Debtor, living on borrowed seconds; the Pawnbroker owns the district and his Collector hunts you. Mara (rogue AI voice) guides you. |
| Goals other than "kill all" | Each arena gets its own objective: break a shakedown, chase a courier, hold a position while a door is hacked, beat an elite. |
| Stakes | Time debt: Seconds are your resource; borrowing too much makes the world fight back and calls the Collector. |
| Reward | Rank screen (time, style, damage, debt) → Chips → Pawn & Seconds shop → upgrades. |
| Variety | New enemy roles (Pinger, Bailiff, Collector), new weapon, Rewind Dash secrets, dynamic arenas. |
| A place | Night Market hub between missions: shop, mission board, Overtime gate. |

## Mission 1 "First Loan", rewritten as a story mission (Leap A)
| Beat | Place | Objective | New system it teaches |
|---|---|---|---|
| Intro | Start street | Wake with 10 borrowed Seconds; Mara: "Your clock is running, Debtor." | Seconds bar, movement |
| 1 | Market Square | **Break the shakedown**: Clockers rough up Ito's noodle stall; clear them; Ito tells you a Courier has your ledger chip | lock-on, strings, perfect dodge |
| 2 | Alley 1 | **Chase the Courier** (fleeing drone, no attack). Tag it with Tick 6 times before it escapes → bonus Chips | Tick, sprint |
| 3 | Back Court | **Hold the court** 60 s while Mara cracks the shutter; waves keep coming until the timer ends | Overclock (borrow time), heal |
| 4 | Alley 2 | Breather, a secret (Chip cache on the deck side) | exploration |
| 5 | Pawn Plaza | **The Collector arrives** after wave 2 (or the moment your debt hits 10): elite with a boss bar, teleport slash | everything; debt pressure |
| End | Pawn shop door | Rank screen → Chips banked → "Night Market unlocked" card | rank, Chips |

All story text lives in one data file so Rahul can change it without code.

## Staged leaps (one Claude Code prompt each, one ~20 min play each)
| Leap | Contents | Rahul plays |
|---|---|---|
| **A — Draft 2 (now)** | Blocking bugs, sword animations, camera overhaul, hit feel, art pass v2 + night look, Mission 1 as a story mission (objectives, Courier, hold-the-court timer, Collector elite), Time Debt v1 (Seconds, Overclock, debt, heal), rank screen + Chips, bot playtest as a test | Mission 1 start to finish on the laptop |
| B — Hub | Night Market hub, Pawn & Seconds shop (upgrades: HP, Seconds max, new moves), mission board, save/load, Overtime v1 (endless waves, best score), pause + settings (control remap) | hub → shop → Mission 1 replay → Overtime |
| C — Roster | Pinger (flying, ranged), Riot Bailiff (shield), full Collector, debt glitch zones; Mission 2 "Interest Rates" (rooftops, vertical) | Mission 2 |
| D — Region | Missions 3–4, Debt Gauntlets weapon, Rewind Dash + time-gate secrets, dynamic arenas (walls shift at debt thresholds, breakable walls → new paths) | Missions 3–4 |
| E — Boss + sound | The Pawnbroker (3 phases), all CC0 sound + music, art polish | boss |
| F — Phone | Touch controls (floating stick, swipe moves, assist mode), phone FPS gate, release-candidate APK | on the phone, once it's back |

Art runs alongside: each leap gets an art pack from the Duet channel (next: Night Market hub kit, Courier drone, Collector elite model, Debtor v3 face/hair).
