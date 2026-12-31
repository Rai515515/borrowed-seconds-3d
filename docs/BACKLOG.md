# Backlog
- Feel pass by hand (camera, combat, boss fairness); the bot only proves it can be beaten.
- Music and effects exist since 25 Dec but were never heard by a person.
- A held wind-up pose while charging Heavy.
- Laptop 1 % low fell to about 30 FPS with mixed enemies (was 55 with Clockers only): profile.
- Phone test and touch controls for the new actions (overclock, heal, pause).
- Controller buttons for overclock / heal / pause: check by hand.
- Leap B: Night Market hub + Mission 2 (waiting for Rahul).

## Draft 3 (18 Dec)
- H1 gate conflict (Rahul accepted the pool on 18 Dec; gate left open for H17/H18): twin `tools/fps_arena3.tscn` FPS_N=6 max draws stays 102/102/109 after the effects pool (was 101/103/110). Peak frames have no active sparks (sparks=0, marks<=2, orbs<=3). Base scene with 0 enemies: 89/82/47 draws (HUD = 17 of them; with HUD hidden 72/65/30; the 6 enemies add ~27 surfaces in Arena 3). The <=80 gate needs base-scene cuts (merge gates/zone surfaces, enemy 3-material meshes, HUD consolidation H2), not the effects pool. Need Rahul to pick: accept the pool with tests passing, or raise/change the gate.
- `combat/tick_fx.gd` still creates materials/meshes per shot (not in H1's list).
- `combat/floor_mark.gd` keeps one material per mark: GeometryInstance3D.transparency is ignored on Mobile/Compatibility, so alpha cannot be shared per instance.

## BATCH 2 (22 Dec)
- Rank screen: hide the in-game objective line + HP/Seconds bars behind the clear panel (U1 run-through nit; panel itself fits and is readable).
- Camera meter gate in `tools/run_tests.sh` is flaky: same build gives `arm_pulled_in` 2.8% to 19.8% (limit 12%). Seen on P1.5; not caused by that change. Re-run or reseed the camera bot.
- Touch: LOCK is never dimmed (the game exposes no 'a target is available' state).
- Art request: two low-poly hands (his on the bed, another holding it) for the Mission 1 memory; ui/memory/memory_m1_hands.gd is a capsule stand-in.

## Video review (23 Dec)
- The dark Debtor gets lost in crowded fights (Arenas 2 and 3): needs Rahul's eye on the phone before changing the look again.
- The time crate is still a plain orange box and pickups are plain shapes: waiting for Art Pack 5.

## Whole game in grey (23 Dec)
- Stand-ins waiting for art: relay, pod, cracked wall, time gate, cache, Gauntlets (boxes), Ito's wife and grandchild (citizens), Pawnbroker and tower (Art Pack 4b), memory hands, ending scenes (reuse the memory sets).
- Pawnbroker phase 3 uses the Midnight clock-face attack; moving floor pieces wait for order 6.3.
- The bot rarely dies to the Pawnbroker: judge his difficulty by hand.
- Not built: Debt "glitch zones" where enemies move faster (GDD), hub changes after each mission (order 7.6), Tick pistol model, real sound and music.
- SWITCH touch button sits above Dodge once the Gauntlets are owned: thumb test needed.

## After story / flow / pacing pass (23 Dec)
- Feel of the new movement (gap closing, roll into sprint, hop vs jump) needs Rahul's thumb. All numbers are constants at the top of `player/player.gd` and `player/states/dodge_state.gd`.
- `smooth_position` is only for hero and enemies; hub walkers and shots still move at 60 steps a second.

## Draft 4: the enlarged game (23 Dec)
- Waiting for Duet (Art Order Book 2, files `bs3d_art_c*`): 7 enemies, 3 bosses, town people, town and level pieces. Stand-ins are swapped automatically once `assets/models/<id>/bs3d_enemy|boss|npc_<id>.glb` exists.
- The limit for the best ending (30 borrowed seconds, `Campaign.GOOD_BORROWED`) comes from bots: careful 0.3, careless 40. A human may borrow far more: check after the first hand play.
- Vault pillars in The Drowned Bank can stand between camera and hero for a moment (they fade, but not fully).
- Hand test, phone test and speed on the phone for Missions 4 to 12 and both new towns.
- Real sounds and music: waiting for Rahul's style.
- Not used yet: `bs3d_prop_consumables.glb` (shop shelf), `B3_Rewind_Dash`, `B3_Boss_Intro`. Old texture files beside replaced models are unused; ask Rahul before deleting them.
- Clock tower model: gaps in the wall round the great clock, covered by `GreyLevel.clock_surround()`; asked Duet to close them.

- Use Duet's `app_icon_512.png` and `feature_1024x500.jpg` (batch 8, Drive) when the store page is made.
- Real sounds for the UI: stamp, tick, tempo up/down are placeholders made in code.
- Check on a phone: small HUD text, and frame rate while the screen edge effect is on (debt, borrowing).

## 28 Dec QA update (supersedes older stand-in notes where applicable)
- Debt glitch mechanic, Book 4 3D character/hands integration and batch 8 launcher/store art now included.
- Strict QA remains red: Bailiff headless teardown resource leaks (two attempts, stop until new evidence); missions dummy renderer null material (functional simulation passes); towns zero-distance plane errors (exit 0, strict fail).
- Actual device install, first three missions with sound/feel, 30 FPS largest fight, visual verification/portrait context remain required. No new UI theme or music needed.

- S6: closing the desktop window while sounds play can still report retained streams (CLOCK OUT is covered).

## S7 (31 Dec)
See "Backlog, in order" in docs/SPRINT_S7_REPORT.md.
