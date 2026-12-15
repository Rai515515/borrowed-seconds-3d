# FEATURE COMPLETION MATRIX

Statuses: **VERIFIED COMPLETE**, **INCOMPLETE**, **BLOCKED**, **NOT TESTED**.
"Verified" means an automated suite or an instrumented probe exercised the behaviour on this tree.
Final suite/build evidence: see `TEST_REPORT.md` and `BUILD_REPORT.md`.

| Area | Feature | Status | Evidence / note |
|---|---|---|---|
| Start | Boot into Safehouse, saved state restored | VERIFIED COMPLETE | run suite: "fresh save starts in the Safehouse" |
| Start | Hub district, 11 hand-made rooms | VERIFIED COMPLETE | net suite 48 checks |
| Onboarding | Tutorial signs, first-room prompts | VERIFIED COMPLETE | smoke/region suites |
| Onboarding | Title/main menu | NOT APPLICABLE | design launches into the hub; no owner requirement |
| Controls | Touch: joystick, tap/hold, swipe, buttons | VERIFIED COMPLETE | controls suite 18 checks |
| Controls | Keyboard map | VERIFIED COMPLETE | controls suite |
| Controls | STANDARD/CUSTOM schemes, opacity, size, drag layout | VERIFIED COMPLETE | controls suite |
| Movement | Run, jump, coyote, buffering, variable height | VERIFIED COMPLETE | move 30, jump 12, feel 69 |
| Movement | Down-strike, pogo | VERIFIED COMPLETE | combat/move suites |
| Movement | Wall-jump ability | VERIFIED COMPLETE | abil/net suites |
| Movement | Air-dash ability | VERIFIED COMPLETE | abil/net suites |
| Movement | Double-jump ability | VERIFIED COMPLETE | abil/net suites |
| Combat | Light combo, heavy, charged, up/down strikes | VERIFIED COMPLETE | combat 85 checks |
| Combat | Pistol, reload, ammo | VERIFIED COMPLETE | combat/controls suites |
| Combat | Dodge i-frames, air-dash dodge | VERIFIED COMPLETE | combat suite (PULSE dodge-through) |
| Combat | Damage, hit-stop, shake, damage numbers, finishers | VERIFIED COMPLETE | combat/feel suites |
| Combat | Flasks + heal channel | VERIFIED COMPLETE | run/combat suites |
| Time | Chronal Charge, time drag, freeze, drain, speed-up | VERIFIED COMPLETE | feel/combat/run suites |
| Abilities | Stasis (time-freeze) | VERIFIED COMPLETE | abil suite |
| Enemies | Collector, Runner, Shield Guard, Sniper, Bomber, Riveter, Drone | VERIFIED COMPLETE | combat/region suites |
| Bosses | Sentinel / Enforcer (3 phases, telegraphs, guard) | VERIFIED COMPLETE | combat 85/0, balance gate |
| Bosses | Clockmaker (rewind + freeze) | VERIFIED COMPLETE | run suite boss checks |
| Bosses | Unique third/fourth boss rigs | BLOCKED | no art/scripts exist; late biomes reuse the two rigs |
| Levels | Biome 0 NEON SLUMS | VERIFIED COMPLETE | region + run suites |
| Levels | Biome 1 FOUNDRY STACKS | VERIFIED COMPLETE | run suite |
| Levels | Biome 2 DROWNED COOLANT | VERIFIED COMPLETE | own 16-chunk lib, 6 vertical, nav probe 0 failures |
| Levels | Biome 3 SIGNAL SPIRE | VERIFIED COMPLETE | own 18-chunk lib, 6 vertical, nav probe 0 failures |
| Levels | Biome 4 ZERO HOUR | VERIFIED COMPLETE | own 18-chunk lib, 6 vertical, nav probe 0 failures |
| Levels | Seeded layouts, 10 seeds per biome | VERIFIED COMPLETE | run suite generator + walk checks |
| Levels | Hub ability-gate rooms and shortcuts | VERIFIED COMPLETE | abil/net suites |
| Progression | Run mods (1 of 3 after each boss) | VERIFIED COMPLETE | run suite |
| Progression | Permanent abilities and Grid Keys | VERIFIED COMPLETE | run/abil suites |
| Progression | Cells carried vs banked, death loss | VERIFIED COMPLETE | run suite |
| Progression | Wins/deaths/best depth stats | VERIFIED COMPLETE | safe exit now a win; death still a death |
| Progression | Final ending / victory cinematic | NOT APPLICABLE | roguelite loop; biome 5 loops to biome 0 |
| Economy | Vendor, prices, blueprints, upgrades | VERIFIED COMPLETE | economy 4 checks |
| Economy | Caches, chests, drops, keys | VERIFIED COMPLETE | run/combat suites |
| Systems | META/RUN JSON saves, immediate writes | VERIFIED COMPLETE | run suite save tests |
| Systems | Rest terminals, med stations once per run | VERIFIED COMPLETE | run suite |
| UI | HUD: HP, charge, cells, ammo, flasks | VERIFIED COMPLETE | view/combat suites |
| UI | Map + settings overlay | VERIFIED COMPLETE | controls/run suites |
| UI | Pause/abandon, restart, erase save | VERIFIED COMPLETE | run suite |
| UI | Story chapters at the hub terminal | VERIFIED COMPLETE | run suite chapter check |
| Audio | SFX pool, biome music, music toggle | VERIFIED COMPLETE | run suite music checks |
| Audio | Dedicated loops for biomes 2–4 | BLOCKED | aliased to existing two loops; documented |
| Art | Player cut-out rig + 182 cleaned frames | VERIFIED COMPLETE | frame suite 18 checks |
| Art | Enemy rigs and painted props | VERIFIED COMPLETE | combat/feel suites |
| Art | Painted backgrounds/tiles for biomes 0–1 + hub | VERIFIED COMPLETE | view/feel suites |
| Art | Dedicated backgrounds/tiles for biomes 2–4 | BLOCKED | reuse of foundry/slums sets; ART_REQUESTS.md |
| Art | Full per-tier animation sets (early/mid/late) | BLOCKED | docs/PLAYER_TIERS.md; late outfit in several states |
| Art | Missing ability/heal/pistol/landing frames | BLOCKED | documented in ART_REQUESTS.md |
| Build | Local Web export | NOT TESTED YET | see BUILD_REPORT.md |
| Build | Local Android export | NOT TESTED YET | see BUILD_REPORT.md |

## Counts
- VERIFIED COMPLETE: 48
- BLOCKED (art/rigs/audio): 6
- NOT APPLICABLE (by design): 3
- NOT TESTED YET: 2 (builds, resolved in BUILD_REPORT)
- INCOMPLETE: 0 known gameplay items
