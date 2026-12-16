# BORROWED SECONDS 3D — Playtest 1 (draft on branch m1b-draft, commit e68b622)
Date: 15 Dec 2026. Tester: Claude Duet (cloud). Rahul has not played it yet.

## How it was tested
- Godot 4.7-stable (Linux), Mobile renderer on software Vulkan (lavapipe, no GPU). Visuals match the laptop; **FPS here means nothing** (software rendering).
- `tools/run_tests.sh`: ALL TESTS PASSED (unchanged repo).
- A scripted player ("bot") played Mission 1 through the real input path (`PlayerInput.simulated`): lock-on, 4-hit strings, rush, heavy, stinger, launcher → air string → Tick, dodges timed off the red telegraph with human-like reaction error. 7 full runs, 3 skill levels (dodge reaction 50 / 75 / 95 %). Raw numbers: `bot_runs/*.json`.
- Input-timing probe: lock-on + S + J (launcher) and W + J (stinger) pressed with 0–200 ms between the two keys, from 3 facings.
- Videos: `01_arena1_fight_v1look.mp4` (56 s), `02_arena3_finale_mission_clear_v1look.mp4` (45 s, Arena 3 last wave + MISSION CLEAR), `03_arena1_new_look_v2.mp4` (32 s, after the art pass).

## Grades (draft 1 as it is in the repo)
| Area | Grade | Why (one line) |
|---|---|---|
| Combat feel | C− | Hit-stop, launch and juggle work (up to 14 air hits), but every move plays the same 2 stretched clips (jab, one sword swing), and the launcher only comes out with frame-perfect input. |
| Enemy behaviour | C+ | Token system, telegraph and circling work; but enemies are one type, flash pure white when hit, fly with arms spread (Jump clip), and Arena 3 is a difficulty wall. |
| Level / scenery | D+ | Layout reads, but flat-colour atlas, no texture detail, no wet street, blocks for props, nothing above eye level. |
| Visuals / lighting | D | Flat ambient, no reflections, no atmosphere; characters are small and dark on screen. |
| Camera | C− | High and far, steep look-down, no auto-recentre (in the brief), clips behind signs, lock-on swings hard. |
| UI / HUD | C | Health, rank, banners work; lock-on bar draws as a big red block; "0 pts" overlaps the bar; no objective line. |
| Purpose / structure | D− | Walk in → kill waves → walk on. No story, no objective, no reward, no reason to style. Plays like a wave game. |
| Performance risk | B− | Level 55.6k tris, ~21 draw calls; fine. (Art pass v2: 65k tris, more materials — see notes.) |
| Bugs / stability | D | No crashes or script errors, but two bugs block a real player (below). |
| **Overall vs GDD** | **D+** | Systems skeleton is solid and tested; it does not yet feel, look or play like the game in the brief. |

## Bugs (with repro)
1. **P0 — Arena 1 never starts when you walk in.** `MissionController._on_zone_entered` fires when the capsule *edge* enters the trigger box, then the "double-check by maths" rejects it because the player's *origin* is still ~0.3 m outside. `body_entered` never fires again, so no gates close and no enemies come. Repro: launch, walk straight forward into Arena 1. The sims pass only because they teleport to the zone centre. (Patched in my test copy to check every frame → arenas start.)
2. **P0 — Launcher and stinger depend on frame-perfect input.** `plan_attack()` compares the stick with the player's *current facing*, and the run state turns the body toward the stick. Probe (lock-on, then S then J):
   - S and J on the same frame, facing the enemy → launcher. 50 ms gap → jab. 100–200 ms → **stinger backwards, away from the enemy**.
   - Facing sideways or away → never the launcher at any timing.
   - In real fights the bot got the wrong move 29–85 times per run even with same-frame presses.
3. **P1 — Arena 3 is a wall.** Waves 5/6/8, 100 HP, no healing, death restarts the arena from wave 1. Bots: Arenas 1–2 cleared in 36–56 s and 42–182 s; Arena 3 cleared in only 2 of 7 runs (5:22 and 12:05, 4 and 11 deaths); the other 5 died 11–31 times in 15 min.
4. **P1 — Style meter almost never leaves D.** Even with full move variety, bots spent 53–80 % of the time in D and never reached A in any of 7 runs (best B). Decay + the −2-ranks-on-hit rule wipe it out.
5. **P2 — Barrier in the entrance line of Arena 1** (my level art, at Godot (0, 0, 1)): you walk into it straight through the gate. Fixed in the v2 level (moved aside).
6. **P2 — Lock-on enemy health bar** draws as a ~95 × 27 px red block (ProgressBar min height from theme). **"0 pts" label** sits under/over the rank bar.
7. **P2 — Hit flash** turns the whole enemy pure white for its duration; airborne/juggled Clockers play `Jump` (arms spread). Reads as amateur.
8. **P3 — Dodge vs lunge:** 18–36 % of dodges were followed by a hit within 0.6 s (lunge active 0.3 s vs 0.25 s i-frames, and a second attacker). Perfect dodges worked (54–127 per run).
9. **P3 — `PlayerInput` comment says it runs before the Player**, but it sets `process_priority`, not `process_physics_priority`, so simulated input lands one physics frame late (sims only).
10. **P3 — Clockers sometimes stand still** for 5 s+ in `circle` near props (2–3 times per long run).
11. **Unused content:** UAL2 (already in the repo) has sword strings, a sword dash, block, hook, knockback, ninja jump, slide, lay-to-idle and zombie scratch/walk — none are used. Its bones use other names (`pelvis`, `hand_r`), so it can't be played directly; I retargeted 23 clips to the game skeleton (`bs3d_anims_ual2.glb`, checked in Godot).

## Art pass v2 (done here, in the pack)
- **Level:** 8 tiling PBR textures (wet asphalt with puddles, paving, brick, concrete, shutters, metal panels, lit windows, sidewalk) on world-scale UVs; +9.5k tris of dressing (AC units, drain pipes, fire escapes, rooftop billboards with ads, water tanks, antennas, posters, wall grime, neon reflection streaks on the wet ground, alley cables); barrier moved. Same node names, collision and markers → no code changes needed for layout. 65,088 tris total.
- **Look recipe** (`look_v2.gd`): AgX tonemap, sky-fed ambient + reflections, glow, purple fog, 6 reflection probes, 8 extra neon lights, soft fill light on the player, rain sheet shader on the camera (no particles).
- **Clocker v2:** hooded cowl + horns, spiked spaulders, split cloth tabard that follows the thighs, chest clock that glows with the telegraph, bracers, longer claw. 2,592 tris (budget 5k). Same bones and material names.
- **Chrono Blade v2:** wider, longer, bigger glowing edge so it reads on a phone. Same origin/orientation.
- **Debtor:** unchanged model; the big upgrade for him is animation (retargeted sword clips) + camera + rim light.

## Couldn't verify here
Feel with real hands, sound (there is none), laptop FPS with the v2 art (draw calls went up: ~30 materials on the Arena 1 mesh), phone anything.
