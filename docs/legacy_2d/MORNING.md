# BORROWED SECONDS: Pass 7 / Phase 2 report (combat + forgiveness + healing, 2026-12-02)

- Hurtboxes: player 25x70 (~70% of the sprite), enemies 120% of their body. No contact damage (tested: standing inside enemies does nothing). Every enemy wind-up/aim/fuse >= 0.4 s (audited by test), recovery windows kept.
- Spotted by an enemy = it stops, flashes and sounds an alert for 0.45 s before chasing (collector, bomber, guard, riveter). Ground enemies push apart (no stacking).
- Hit: 1.0 s invincibility with flicker + knockback; half of every hit becomes pale "ghost" HP on the bar, won back by landing hits (5 / 9 heavy) within 4 s. Hit-stop 50 ms light, 60-80 ms heavy.
- HEAL (hold, ~1.0 s, interrupted by damage, +35 HP): new HEAL button in BOTH schemes (H key on desktop); fuel = meter filled by landed hits (10 light / 18 heavy, cost 60, ring on the button). Config flag Feel.HEAL_COSTS_TIME_DEBT = false.
- Tests: forgive suite 35, combat 79 (one guard test now waits for the alert pause), all 9 suites green; touch 26/26; bench headless 4x: 50-60 fps (alley first-room warm-up, Hoist Well known intermittent dip).

# BORROWED SECONDS: Pass 7 / Phase 1 report (movement, 2026-12-02)

Phase 0 passed on the iPhone (worst room 59.9 fps). Numbers before/after: PASS7_PLAN.md; every value: config/feel.gd.
- Ground/air ramps, snappy reversal, variable jump (hold ~93 px, tap ~39 px), apex hang, coyote 0.10, buffer 0.12, head-corner slide (12 px), ledge mantle (16 px), roll 0.28 s i-frames + cancels any recovery + 0.15 s buffer, down-strike pogo (enemies + projectiles), Standard ATTACK now fires on PRESS.
- Tests: move suite 24, feel 69 (2 checks updated for the new design), all 8 suites green; touch 26/26; bench: no regression (headless 4x: market/neon/conveyor/hoist 60 fps; alley + f_press first-room load hitch as in Phase 0).
- Input-lag spikes > 50 ms are now logged with context (overlay line + window.bsSpikes). Likely cause of your 108 ms: hit-stop freezes input for 50-80 ms.

# BORROWED SECONDS: Pass 7 / Phase 0 report (lag kill-test, 2026-12-02)

STOPPED at the Phase 0 gate on purpose: the gate is "steady >=55 fps on the iPhone" and only your phone can measure that.
Tools + fixes are live; please run the 3-step iPhone check below and send me the screenshots. Phase 1 starts after that.

| Step | Result | Commit |
|---|---|---|
| Debug overlay (MAP -> DEBUG or ?debug=1): fps, frame ms/worst/p99, CPU ms, draw calls, nodes, enemies, canvas pixels, input lag | works on iPhone Safari (drawn by the game) | see git log |
| Input-latency probe: touch -> first visible reaction -> end of that frame, plus browser queue delay | desktop 1x: 16 ms in-game (1 frame) + 13 ms browser | |
| Self-running benchmark (?bench=1): visits 6 busiest rooms, prints a table, PASS/FAIL vs 55 fps | works (headless 4x CPU: 46-60 fps, one startup hitch) | |
| Fix: canvas density cap 1.5 (iPhone reports 3.0 = 2532x1170 canvas) | software-GL fill-rate proxy at DPR 3: uncapped 8.4 fps -> 1.5: 26 fps -> 1.0: 44 fps. Touch test 26/26 still passes | |

Findings: no SubViewports, no screen-texture shaders, renderer is gl_compatibility, textures VRAM-compressed. The one big lever was canvas pixel count; CPU is 9-13 ms/frame at 4x throttle (tight, Phase 0 follow-up if the phone still dips).
All tuning numbers for this pass live in config/feel.gd (cap: Feel.WEB_MAX_DPR, mirrored in web/head_include.html MAX_DPR; tools/sync_head.py now copies the page head into export_presets.cfg automatically).

## Test on iPhone (Safari)
1. Open https://rai515515.github.io/borrowed-seconds-web/?bench=1 , do not touch for ~1 minute, screenshot the table.
2. Open ...web/?debug=1 , play 1 minute in the Foundry, screenshot the overlay while fighting (note fps + "input lag").
3. If it feels better/worse, open ...web/?maxdpr=1 and ...web/?maxdpr=3 to compare (1 = sharpness traded for speed, 3 = old behaviour).

---

# BORROWED SECONDS: Pass 6a report (bigger view, control choice, cinematic camera, destructible rooms, 2026-12-01)

Live: https://rai515515.github.io/borrowed-seconds-web/ (each step published; live touch test passed every time). Decisions: DECISIONS.md "Pass 6a".

| Step | What changed | Commit |
|---|---|---|
| 1 Zoom | 2.2 -> 2.75: Borrower ~1/3.9 of screen height; look-ahead 120 px. All 599 visibility checks pass, no new room overrides. | dbc9c88 |
| 2 Controls | First launch: pick STANDARD (joystick + ATTACK/HEAVY/JUMP/ROLL/GUN/FLASK buttons) or CUSTOM (gestures), with 3 s previews. MAP -> CONTROLS: switch, OPACITY, SIZE, EDIT LAYOUT (drag), RESET. Custom fixes: no tap/swipe dead zone, slow swipes count, joystick flick up = jump. | 73f0997 |
| 3 Cinematic | Kill punch-in (+10%, 0.3 s), slow-mo finisher (0.4 s at 30%) on last enemy / elites / bosses, <= 3 deg roll on heavy hits; skipped while another enemy winds up. MAP -> REDUCE CAMERA turns it off; REDUCE SHAKE halves the roll. | 331e170 |
| 4 Destruction | Crates, pipes, neon signs, glass, wall panels break (attacks + explosions); 3 weak floor tiles in 2 Foundry rooms; rubble stays for the run. | 8aceb85 |

- Tests: 7 suites green (view 9 checks incl. "break everything in every room, all exits still reachable"; feel 68). Touch test 26 checks (both schemes).
- Perf (real GPU, 4x CPU, iPhone size): 57.7-60.1 fps; an occasional single-run dip (Hoist Well 49.7) did not repeat in 3 reruns (59.8-60).
- Download: +25 KB first download, +3 KB Foundry pack (no new art files).
- Known: breakables are code-drawn (no painted art); only 3 floor tiles (few wide raised platforms); layout editor resizes all buttons together.

## Test on iPhone
1. First launch: try STANDARD. Are the buttons easy to hit without looking? Any misfires between JUMP / ATTACK / ROLL?
2. Then MAP -> CONTROLS -> CUSTOM: do quick flicks dodge reliably now, and does flicking the joystick up jump?
3. MAP -> CONTROLS -> EDIT LAYOUT: drag a button somewhere comfy; try SIZE and OPACITY.
4. Kill the last enemy in a room: does the slow-mo finisher feel good or annoying? (MAP -> REDUCE CAMERA turns it off.)
5. Smash crates / signs / glass; in the Foundry Catwalks, break the cracked floor. Does anything ever block your way?

---

# BORROWED SECONDS: Pass 5 report (closer camera + everything feels alive, 2026-12-01)

Live: https://rai515515.github.io/borrowed-seconds-web/ (published after every step; after each one the live site served
the new files and passed the touch test **17/17**, including "the Foundry art pack downloads and loads").
Every decision I made without you is in DECISIONS.md under "Pass 5". Nothing in the gameplay (hitboxes, damage,
speeds, level layouts) changed; everything new is visual, and a test checks that the collision shapes are identical.

## What changed

| Step | What you'll see | Commit |
|---|---|---|
| 1 Camera (kill test first) | **Closer camera** (zoom 1.92 -> 2.2): the Borrower went from ~1/5.7 to **~1/5 of the screen height**. The view leads further in the direction you run. When you jump, the view only follows once you're well above or below where you stood, so ordinary jumps don't bob it. **Red arrows on the screen edge** point at enemies that are close but off screen. Ceiling traps (crushers, falling debris) now have a yellow/black **hazard strip on the floor** where they land. | 8100bea |
| 2 Characters alive | You and all 9 enemies **breathe** when idle, **lean** into runs, **stretch** on jumps and **squash** on landings. **Every enemy telegraphs its attack with its own wind-up pose.** Hits flash the body **white** for a frame or two and **tilt** it back. **Deaths break apart**: the body parts fly off, spin and fade. | d115ac1 |
| 3 Combat juice | **Hit-stop** (40-80 ms on heavy hits, 25 ms on light ones), **screen shake scaled to damage**, a white **impact star + sparks** on every hit, **slash trails** on sword swings (cyan; orange for heavy), **muzzle flashes** on your guns and every enemy gun. New setting **MAP -> REDUCE SHAKE** (off by default; on = 30% shake). | a402f4d |
| 4 Living backgrounds | Each painting is now **2 parallax layers** (the street-level part slides against the skyline). **Neon signs in the paintings flicker** (one drops out every few seconds, some buzz), **furnaces / clock faces pulse**. Slums: rain + **puddle glints** on wet floors. Foundry: rising **embers**, **steam** puffs from the back wall. | 8ffef94 |
| 5 Props, traps, HUD | **Traps glow red and pulse faster just before they fire.** Caches glow and hop now and then; charge orbs bob; **exit doors breathe cyan with a light sweeping up them** (their "pulse" was actually frozen before - bug fixed). HUD: **HP bar shakes** when hit, **cell counter pops** gold on a gain, **charge bar pulses** when full. | 0505d33 |

## Kill test (step 1 before anything else)
Done as asked: the camera alone was published, screenshots taken, and every bot re-run before steps 2-5.
- New test suite **view**: every room is loaded from every entrance the level generator can use. The pathfinding
  check lists every spot you can stand on, and the camera's view is computed at each spot. **599 exits / keys /
  caches / trap danger spots / time objects in 170 room entrances are all on screen from somewhere you can stand,
  on an iPhone screen and on a narrower 16:9 phone.** Every key door / dead lift also fits on screen together with
  something to drag time from. A control run at 6x zoom finds 448 hidden things, so the test really can fail.
- It found one real problem: in the **Maintenance Shaft** the vault on the side ledge needs a time drag from the
  crusher, which the closer camera hid. That room keeps the old 1.92 camera (rooms can now have their own zoom).
- All existing bots (the run bot walks every generated room of 20 seeded layouts, the economy bot, the Sentinel
  fight bots) still pass at the new zoom.

## Before / after screenshots (local folder `~/borrowed-seconds/build/pass5/`)
- `before/` (Pass 4 build): alley_left, market_left, fire_escape_left, neon_tower_down, f_press_left,
  f_conveyor_left, f_hoist_left, f_flue_left
- `after/` (closer camera, same rooms + f_flue, gallery3_x = the "alive" pose sheet: idle / wind-up / white hit
  flash / landing / death break-apart for all 9 enemies)
- `step4/` (living backgrounds): alley_left, market_left, f_press_left, f_conveyor_left
- `step5/` (props / traps / HUD): alley_right, works_left, f_crib_left
- In the browser: `?gallery=3` shows the alive poses of every enemy.

## Performance (headless Chrome on the laptop's real GPU, 844x390 iPhone landscape, **CPU slowed 4x**)
| Room | Pass 4 | Pass 5 (final) |
|---|---|---|
| Neon Alley | 60.0 fps | 60.1 fps |
| Market | 60.1 | 60.0 |
| Neon Tower (up/down room) | 59.8 | 59.8 |
| Trap gauntlet (works) | - | 60.0 |
| Press Line (Foundry) | 59.9 | 59.7 |
| Conveyor (Foundry) | 60.1 | 59.7 |
| Hoist Well (Foundry, up/down) | 60.1 | 59.5-59.6 |
| Tool Crib (Foundry, Riveter fighting you) | - | 60.1 |
Slowest 1% of frames: 16.8 ms everywhere (= no dropped frames). One measuring run showed 48-52 fps in Hoist Well /
Tool Crib; two reruns gave 59.5-60.1, so it was a one-off. To stay inside the budget I cut ember / steam counts
after step 4 (34 -> 26 embers, 4 -> 3 puffs per vent). All effects are pooled (max 40 effect nodes) or drawn from
time with fixed caps.

**Download:** first download **+28 KB** (index.pck 8.75 -> 8.78 MB gzipped; the engine is unchanged); Foundry pack
+0.5 KB. No new heavy assets: the parallax layers are cut from the existing paintings.

## Tests
`./test.sh` now has 7 suites: smoke 35, region 40, combat 79, run 91, economy 4, **view 6 (new)**, **feel 38 (new)**
- all pass. Live touch test 17/17. The combat suite had a hidden timing race (its "careful player" bot sometimes
fought nothing and "won" in 0 s); fixed, it now really wins its fight in ~25 s.

## Test on iPhone (5 things)
1. **The closer camera.** Is the Borrower a good size now, or too close? Do the **red edge arrows** help you notice
   enemies coming? (One number to change: `zoom` in `resources/camera_tuning.tres`, now 2.2; Pass 4 was 1.92.)
2. **Up/down rooms (Fire Escape, Hoist Well, Neon Tower):** climb the stairs and drop into a pit. Does the camera
   follow smoothly without making you feel seasick?
3. **Hit feel:** hit a Collector with light taps, then a heavy hold. Does the heavy hit "crunch" (freeze + shake)
   without feeling laggy? Try **MAP -> REDUCE SHAKE** too.
4. **Read the enemies:** each enemy now crouches/aims in its own way before attacking and traps glow red right
   before they fire. Can you react to them better than before? Do the break-apart deaths look good or silly?
5. **Backgrounds:** do the flickering signs, rain glints, embers and the parallax look alive, or distracting? Any
   stutter in the Foundry on your phone?

## If you want real parallax layers (optional, ChatGPT)
The current depth comes from cutting the existing paintings into bands. True separate layers would look much
better. In the same ChatGPT chat as the art, ask for these (each as a **separate PNG, 1672x941, transparent
background where it says so**), then put them in `assets/art/incoming/` and tell me:
- **Neon Slums - far layer** `bg_street_far.png`: "Same cyberpunk slum style as before. ONLY the distant skyline:
  night sky with rain haze, far megatowers with small magenta/cyan neon signs and a giant clock tower, no nearby
  buildings, no street. Full image, no transparency, 1672x941."
- **Neon Slums - mid layer** `bg_street_mid.png`: "Same style. ONLY the mid-distance slum buildings: stacked shacks,
  balconies, hanging laundry, 2-3 large neon signs (one hourglass sign), standing on a common ground line at 70% of
  the height. Everything above and between the buildings fully TRANSPARENT. 1672x941 PNG with alpha."
- **Neon Slums - near layer** `bg_street_near.png`: "Same style. ONLY foreground silhouettes at the left and right
  edges: a noodle stall awning, pipes, cables and a lamp post, very dark with rim light. Everything else fully
  TRANSPARENT. 1672x941 PNG with alpha."
- **Foundry - far layer** `bg_foundry_far.png`: "Same clockwork-foundry style. ONLY the distant hall: huge gears,
  a tall hourglass reactor tower, a glowing clock face, haze. No machines in front. Full image, no transparency."
- **Foundry - mid layer** `bg_foundry_mid.png`: "Same style. ONLY the mid-ground production line: robot arms,
  hourglass presses, catwalk railings, furnace mouths with orange glow, on a ground line at 70% height. Everything
  else fully TRANSPARENT. PNG with alpha."
- **Foundry - near layer** `bg_foundry_near.png`: "Same style. ONLY dark foreground silhouettes at the edges: a
  hanging crane hook and chains, steam pipes, a crate stack. Everything else fully TRANSPARENT. PNG with alpha."
(Rooftop, interior and Safehouse can stay as they are; the same three-prompt pattern works for them later.)

## Known issues
- **Still nobody has played it on a phone.** Every check is bots, screenshots and headless Chrome.
- The parallax is a cut of one painting, so the near band can't reveal anything "behind" it; it's subtle on purpose.
- The camera zoom is my pick: your 1/6 target was already met by the old camera (1/5.7), so I went a bit closer.
- Pawnshop / Tool Crib vault doors: the only time object you can drag from is an enemy that chases you (same as before).
- 4 quiet sounds from Pass 4 are unchanged.

---

# BORROWED SECONDS: Pass 4 report (art + variety, 2026-11-30)

Live: https://rai515515.github.io/borrowed-seconds-web/ (published, live touch test and commit after every milestone;
last live check **17/17**). Every decision I made without you is in DECISIONS.md under "Pass 4".

**Step 0 note:** the browser the Claude extension uses on this laptop is **Brave**, not Chrome, so the 3 download
settings were set in Brave's profile (backup `Preferences.bak-20261129-225940` next to it). Downloads of ChatGPT images
worked, so images were saved as their original PNG files (lossless) instead of being captured in tiles.

## Milestones

| | Milestone | Status | Evidence |
|---|---|---|---|
| A | Cyberpunk art via ChatGPT (one chat) | **done** (17 images, no limit hit, Grok not needed) | Player + 9 enemies as real part rigs; tiles, props, traps, icons; checked in the pose galleries (`?gallery=1`, `?gallery=2`) and room screenshots. Commits 7177363, ee6f537 |
| A | Rig enemies with real parts | **done** | All 9 enemies are cut-out rigs posed from their AI state (walk, wind-up, strike, hit, death); joints measured from the art, not guessed |
| A | Remove code-drawn placeholder neon | **done** | Off wherever a painted background exists (kept only as fallback) |
| A | Web download < 25 MB, lazy-load Foundry art | **done** | First download 18.9 MB, Foundry pack (3.6 MB) loads in the background ~5-6 s after start; live test checks it |
| B | 6+ vertical chunks per biome, 2+ vertical transitions per run | **done** | 12 new up/down chunks, every entrance/exit pair passes the pathfinding check; seeds below. Commit bb045d0 |
| C | Cells per run, 10 bot runs, prices for 1 upgrade | **done** | economy suite (new): numbers below. Commit 01d9e20 |
| C | Loudness normalisation (EBU R128) | **done, 4 sounds a bit quiet** | 49 files measured; spread 19.4 dB -> 5.8 dB, no clipping left |

## Art list

| Item | Status |
|---|---|
| Style sheet | done (reference only) |
| Player "The Borrower" (11 parts: hood, coat, time gauntlet, chrono blade) | done, works with all 11 existing animations |
| Collector, Runner, Shield Guard, Sniper, Bomber, Riveter, Drone, Enforcer, Clockmaker | done, all rigged (shield guard's shield disappears when broken) |
| Tilesets Neon Slums + Foundry Stacks (fill, wall, edge strip, platform) | done |
| Backgrounds: Slums street, rooftop, interior; Foundry hall, furnace; Safehouse | done (painted in the Pass 3 follow-up, not redone) |
| Props: exit doors, vendor, weapon rack, Mara terminal, Grid Uplink, cache, med station, key door, run door | done |
| Traps: spikes, saw, crusher, laser/flame jet, turret, conveyor, steam vent, crane | done |
| Icons: 6 weapons, 10 mods, 3 Grid Keys, cell, flask, charge, heart, map, interact, dodge, settings | done (HUD, buttons, shop/rack/mod cards, pickups) |
| Still code-drawn | debris, collapsing floor, timed door, breakable wall, lift, projectiles, the "!" warnings, the vertical-exit frames |

Every character now has a thin rim light (cyan = you, red = enemies) because the dark painted characters disappeared
into the busy painted backgrounds at phone size.

## Seeds and vertical transitions (10 seeds per biome, all pass every layout rule)

| Seed | 101 | 202 | 303 | 404 | 505 | 606 | 707 | 808 | 909 | 1234 |
|---|---|---|---|---|---|---|---|---|---|---|
| Neon Slums | 4 | 4 | 2 | 4 | 2 | 3 | 4 | 2 | 2 | 2 |
| Foundry Stacks | 3 | 2 | 4 | 3 | 3 | 4 | 2 | 3 | 2 | 2 |

Before this pass: 2 vertical exits in 10 Slums seeds and 0 in the Foundry. Now 29 and 28. All 210 chunks of those 20
layouts were loaded in the engine and walked through their exits.

## Cells per run (bot, 10 seeds)

The bot enters every room of both biomes, kills everything and opens every cache. It doesn't fight, so this is the
**most** a run can earn. Medians: Neon Slums ~106-113 cells, whole run ~250, plus 18-54 in key vaults.
New prices: charge capacity 100, Scattergun blueprint 115, flask 130, Cleaver / Glaive blueprints 130, armory 150
(second levels ~double). A run that dies at the Enforcer can buy the cheapest thing; a typical run (Slums + half the
Foundry, ~180) buys one upgrade, not two. A full winning run buys two.

## Tests

- `./test.sh` (5 suites): smoke 35/35, region 40/40, combat 79/79, run 91/91, **economy 4/4** (new).
- Web touch test (`tools/webtest.mjs`): 17/17 on the live URL (new: Foundry pack loads, Foundry art exists).

## What to test first on iPhone

1. **Look at yourself.** Is the new Borrower easy to see against the backgrounds? Does the cyan outline help, or is it
   too much? Same for the red outline on enemies.
2. **Enemy animations.** Watch a Collector wind up (crouch, baton raised behind) and strike, a Shield Guard lose its
   shield, a Bomber's fuse flashing, a Drone diving. Tell me any pose that looks broken.
3. **Go up and down.** Climb the zigzag stairs in a Fire Escape / Hoist Well and jump into the opening at the top; drop
   into a pit. The stairs need precise jumps (70 px steps) - tell me if they're annoying.
4. **The Foundry on a slow connection.** If the first Foundry room shows plain shapes, the art pack is still loading; it
   should switch to painted art by itself.
5. **Prices.** Do your first runs feel like they earn ~1 upgrade each?
6. **Sound.** Anything still too quiet (door, lever and footsteps are a little under the rest) or too loud?

## Known issues

- **Nobody has played it on a phone.** All checks were bots and screenshots in headless Chrome.
- **The stair jumps are tight**: the pathfinding check only accepts these stairs at certain positions; real players
  have air control, so it should be easier than the check, but it's untested by hand.
- **Rigs are generic**: enemies share one pose system. Some attacks (Riveter rivet gun, Sniper aim) use a general
  "strike" pose rather than a hand-made animation.
- **4 sounds** (door, lever, footsteps, heavy swing) are 2-4 dB under the -16 LUFS target (sharp transients).
- **Cells per run is an upper bound** (the bot kills everything); real numbers will be lower.
- The pathfinding check (and so the generator) is approximate: it lets through or rejects jumps by a few pixels
  depending on position.

---

# BORROWED SECONDS: Pass 3 report (cyberpunk roguelite scale-up, 2026-11-29)

Live: https://rai515515.github.io/borrowed-seconds-web/ (published and touch-tested after every milestone; last
check 15/15 on the live URL). Every decision I made without you is in DECISIONS.md under "Pass 3".

## Milestones

| | Milestone | Status | Evidence |
|---|---|---|---|
| M1 | Run system: chunks, seeded generator, pathfinding check, RUN + META saves | **done** | run suite: 10 seeds x 2 biomes pass every rule; 201 generated chunks loaded in the engine and walked through their exits; save/reload/death checks. Commit a320fe0 |
| M2 | Safehouse hub: Mara story, vendor, weapon rack, Grid Keys, key doors | **done** | run suite: vendor purchases, rack, Accelerate key from boss 1, DECAY gesture + rusty door. Commits a320fe0, e3617dc |
| M4 | Biome 1 NEON SLUMS: 15+ chunks, Enforcer boss | **done** (19 chunks) | region suite (puzzles, boss phases), run suite. Commit b9d9549 |
| M3 | Run loot: tiers + modifiers, 2 weapons + gauntlet, mods 1-of-3 | **done** | run suite: tier damage 20/26/33, all 5 modifiers, Scattergun, slot swap, mods. Commit 08f7fc0 |
| M6 | ChatGPT cyberpunk art | **partly** | 6 painted backgrounds from one ChatGPT chat (street, interior, rooftop, Safehouse, Foundry hall, furnace), live; room screenshots checked. New enemies and props are still code-drawn |
| M5 | Biome 2 FOUNDRY STACKS: 12+ chunks, Riveter, drones, Clockmaker | **done** (14 chunks) | run suite: plating, drone dives, steam, conveyor, Clockmaker rewind + shatter. Commit f1552ad |
| M7 | Audio: new effects, one CC0 loop per biome | **done** | 47 sounds load (region + web tests), music checks in run suite, sources in CREDITS.md. Commit 76cd12c |

## Tests (last full run, commit bbc2b01)

- `./test.sh`: smoke 35/35, region 40/40, combat 79/79, **run 86/86** (new suite `tools/run_test.gd`).
- Web touch test (iPhone-size headless Chrome, real touch events): 15/15 local and live.
- **Seeds tested** (each biome): 101, 202, 303, 404, 505, 606, 707, 808, 909, 1234. All 20 layouts pass every rule
  (start -> 6..10 -> boss, no identical chunks in a row, rising difficulty, treasure + health, matching sockets,
  pathfinding). Layout lengths: Slums 8-12 chunks, Foundry 8-12. Same seed = same layout (checked).
- The pathfinding check is tested both ways: it accepts a 150 px gap, a 70 px step, a ledge with a lift, and
  rejects a 400 px gap, a 120 px wall and an unreachable ledge. It also caught 4 real layout bugs in my own new chunks.
- Download: about 19 MB gzipped (10.2 MB engine + 8.7 MB game).

## How a run works now

Safehouse (start here) -> walk into the RUN DOOR -> Neon Slums (random chunks) -> Enforcer -> GRID UPLINK: pick 1
of 3 mods -> Foundry Stacks -> Clockmaker -> pick a mod -> run won, back to the Safehouse.
Die = run over, back to the Safehouse. **Cells and Grid Keys are kept**; weapons, mods and flasks are lost.
Closing the page mid-run is fine: it resumes at the start of the room you were in.
MAP button = pause: run map, **seed**, your mods, MUSIC/SHAKE/NUMBERS/DEBUG, ABANDON RUN.

## What to test first on iPhone

1. Fresh start: you should be in the Safehouse. Stand at the VENDOR and WEAPON RACK: a pink button appears at the
   top centre; tap it. Is it easy to hit? (Your first few runs will have few cells, so most items stay grey.)
2. Walk into the RUN DOOR. Play a few rooms: do the cyan EXIT doors read clearly? Open MAP: can you read the seed?
3. Close Safari mid-run and reopen the link: you should be back in the same room with the same HP.
4. Try the health flask (red bottle button left of the gun). Is it too close to the gun button?
5. Beat the Enforcer (or die trying). After a kill: grab the green GRID KEY, then the GRID UPLINK, then pick a mod.
6. In the Foundry: a RIVETER (orange, "PLATED") needs two held heavy hits. Drones dive one at a time. The CLOCKMAKER
   heals itself back unless you hold it while it shows "REWINDING - HOLD IT!".
7. Is the music too loud or wrong? MAP -> MUSIC turns it off.

## Known issues

- **Art is half done (M6)**: all rooms have new painted cyberpunk backgrounds, but the Riveter reuses the
  Collector sprite, and the Drone, Clockmaker, vendor, chests, key doors and new traps are simple drawn shapes.
- **Nothing was played on a real phone.** All play was by test bots in headless Chrome at 13-14 FPS.
- **Balance is untested by a human.** New: Riveter, drones, Clockmaker, prices (flask 60/150, capacity 50/120,
  blueprints 50-60, armory 80; I did not measure how many cells a typical run earns).
- **The 9 new sound effects are synthesized and unheard**; the 2 music loops are real CC0 tracks I couldn't listen to.
- Accelerate key doors need something to hold first (an enemy or donor cell nearby) - the shaft and tool crib have one.
- Only 2 vertical exits appear across 10 Slums seeds and none in the Foundry: most runs travel left to right.
- Old save files (v1) are ignored: everyone starts fresh in the Safehouse.
- Unused leftovers kept in the repo: Chrono Anchor, shutter lever, breakable wall, upgrade pickup scripts.

---

# Morning report: Borrowed Seconds Pass 2 (2026-11-29)

**Play it:** https://rai515515.github.io/borrowed-seconds-web/ (iPhone Safari, landscape). To start over: MAP -> ERASE SAVE.

All 5 steps are done. After each step I ran the tests, published, checked the live site and committed.
Every choice I made on my own is in `DECISIONS.md` ("Pass 2").

| Step | Commit | Live web test |
|---|---|---|
| 1 Camera & scale | 999b536 | 13/13 |
| 2 Combat feel | 8d92d42 | 13/13 |
| 3 Enemy mechanics | f483a38 | 13/13 |
| 4 Traps + 2 gauntlet rooms | 95c7408 | 13/13 |
| 5 Loot | 8a4dee6 | 13/13 |

**Final test results:**
- `./test.sh`: smoke 35/35, region 56/56 and a new combat suite 79/79.
- Live site: 13/13 real-browser touch checks at iPhone size.

## What changed
1. **Camera & scale**
   - The camera is 1.6x closer, so the player is now about 16% of screen height (was about 10%).
   - The view leads in the direction you face and frames you low, so threats ahead and above are visible.
   - HP and charge bars are about twice the size.
   - The pistol button is about 80 pt across, with the ammo count above it.
   - One 64 pt **MAP** button (top right) replaces the 4 small buttons. It opens the map plus settings: screen shake, damage numbers, debug, restart and erase save.
2. **Combat feel**
   - Faster run (280 px/s) and shorter swings (0.24 s).
   - Dodging can cancel the end of a swing.
   - Dodge i-frames cover the whole roll, so you always pass through enemies, and touching an enemy never hurts.
   - On a hit: flash, sparks, hit pause, knockback, stagger, and damage numbers (can be switched off).
   - Every wind-up shows a "!" bubble and plays a beep. Big attacks show "!!" and wait longer.
3. **Enemies**
   - **Packs** attack 2 at a time; the rest wait at a distance.
   - **Collector:** 2-hit combo up close, a lunge from mid range, and at low HP it runs for a charge orb or recharges (heals).
   - **Runner:** dashes through you and back, and is OPEN for 1 s after each dash. Other hits only glance.
   - **NEW Shield Guard:** blocks every hit from the front. To beat it, roll behind it (it turns slowly), freeze it, or break the shield with a heavy hit.
   - **NEW Sniper:** its laser sight shows for 0.8 s before it fires. Hold the bolt to stop it in mid-air.
   - **NEW Bomber:** runs at you and explodes after a 1.2 s fuse. Freeze it, then hit it to kick it into other enemies.
   - **Elites** (18% of spawns) get one extra ability: SWIFT, WARDED or VOLATILE. They glow, have 1.6x HP and drop more.
   - **Sentinel phase 3** (at 25 HP) adds a full-height Chrono Pulse. You can't jump it; dodge through it or freeze the Sentinel while it charges.
4. **Traps**
   - Seven trap types plus a timed door: spikes, rail saw, crusher, flame and laser jets, falling debris, collapsing floor, wall turret.
   - Every trap responds to time powers:
     - **Hold** = freeze it.
     - **Hold and let go on the trap** = speed it up (costs 15 charge).
     - **Keep holding 1.8 s** = drain it for good (+20 charge).
   - Each old room has 1–2 traps.
   - Two new gauntlets sit between the shaft and the boss, **Pressure Works** and **Furnace Run**. A new Chrono Anchor before the boss means dying to it no longer sends you back through both.
5. **Loot**
   - **Cells** (the currency) drop from every enemy and are saved. Nothing uses them yet.
   - Weapon drops: 6% from normal enemies, 35% from elites, and the Sentinel always drops one.
   - **VIGOR** upgrade: +10 max HP.
   - Three new swords:
     - **RAPIER** (fast)
     - **CLEAVER** (heavy; its 3rd hit breaks shields)
     - **GLAIVE** (almost double reach)

   Walking over a sword equips it and leaves your old one on the floor.

**Balance evidence:** two scripted bots fight the Sentinel inside the test.
- The **careless** bot walks up, attacks from the front and never dodges. It dies in about 26 s and never gets past the shield.
- The **careful** bot reads the telegraphs, dodges through attacks, hits only during openings and freezes the pulse. It wins.

## Test first on iPhone
1. **Scale.** Does the closer camera feel right, or cramped? It's one number: `zoom` in `resources/camera_tuning.tres`. Are the HP bar, pistol and MAP buttons easy to hit at arm's length?
2. **Combat feel (corridor).**
   - Roll through a Collector's lunge.
   - Watch the "!" before every attack.
   - Turn damage numbers and shake on and off in MAP.
3. **Runner.** Dodge or jump its dash, wait for OPEN, then punish. Try hitting it while it isn't open (it should glance).
4. **Shield Guard.** Try all three ways past it: roll behind, freeze, and a heavy hit (hold).
5. **Shaft.**
   - Freeze the Bomber's fuse and kick it.
   - Hold a Sniper bolt with your **right** thumb.
6. **Pressure Works.**
   - Hold a trap (freeze).
   - Hold and let go on it (speed up).
   - Hold it 2 s (drain).
   - Freeze the timed door while it's open.
7. **Sentinel phase 3.** Is the pulse readable? Is the fight fair for you?
8. **Elites and loot.** Pick up a dropped sword and feel the difference.

## Known issues
- **No real-device play yet.** The headless software-rendered browser runs at 11–12 FPS (was 19 at the old zoom: more painted pixels on screen). Real iPhone FPS is unknown; tap DEBUG in MAP to see it.
- **The careful bot is frame-perfect.** A real careful player will take some hits, and the fight may still need tuning from your play.
- **Placeholder art.** New enemies are recoloured existing sprites (Guard = steel-blue Collector with a drawn shield, Sniper = green Runner with a rifle) or drawn in code (Bomber, all traps, loot), as you asked.
- **Unheard sounds.** The 10 new sounds (beeps, explosion, laser, saw, flame and so on) were synthesized with ffmpeg and are CC0, but I couldn't listen to them.
- **Sniper bolts and the left thumb.** On the left half a still thumb only becomes a time drag after 0.2 s, so a moving bolt is hard to catch there. Use the right thumb.
- **Rooms vary between loads.** Elites are random per room load.
- **Cells do nothing yet.** That's the next scaling step: a shop or upgrades.
- **Housekeeping.** The browser test tools left ~50 MB Chrome profiles in Claude's temp folder (`/tmp/claude-1000`) on every run, and it filled up mid-run. I deleted only those throwaway test profiles, and the tools now clean up after themselves.

---

# Previous report: overnight run (2026-11-29, M1-M4)

**Play it:** https://rai515515.github.io/borrowed-seconds-web/ (iPhone Safari, landscape)

All four milestones are done, published and committed. Your bug list was empty, so M1 was a bug hunt.
ChatGPT art first failed to download, so I built the region first, then got the art in another way.
Every decision is logged in `DECISIONS.md`.

## Milestones

| Milestone | Status | Evidence |
|---|---|---|
| M1 Fix bugs | **done** | 4 real bugs fixed (below). Smoke tests 30 → 35. New real-browser touch test at iPhone size (`./webtest.sh`): 13/13 on the live site |
| M2 Art via ChatGPT (one chat) | **done** | 10 images from one chat: style sheet, player parts, 3 enemies, 4 backgrounds, tileset, props, UI icons. Pose gallery and room screenshots checked for misalignment. Shipped art is about 3 MB; the whole game package is 6.2 MB |
| M3 Region 1 "Silent District" | **done** | 6 rooms, Runner, Sentinel, anchor save, shortcut, secret room, map. Region test 52/52 (`./test.sh`). The live site keeps the save across a page reload (web test) |
| M4 Audio (CC0) | **done** | 27 effects + rain loop, all CC0, every file listed in `CREDITS.md`. Tests check that all 28 load (web too) and that game events play them |

Commits: a1d7a74 (M1), 92cf095 (M3), 19fc99b (M4), then ee3b2cd, 4e19caa, a4bd04b and 8a1822e (M2 art).

## Bugs fixed
1. **Left thumb hijacked by enemies.** If your thumb landed within 85 px of an enemy, a time drag started instead of the joystick. Now the left side always starts the joystick. Holding the thumb still on an enemy for 0.2 s starts a time drag.
2. **HUD and pistol button under the iPhone notch/corners.** The page let the game draw under the landscape safe areas. That setting is removed, so Safari now keeps the game inside the safe area.
3. **Save lost on page reload (web).** Godot's browser filesystem sync left the anchor save in memory only. Saves now go to `localStorage`, and the live test proves a reload starts you at the Anchor.
4. **Player could get stuck between the shaft lift and the ledge.** There was a 25 px gap, narrower than the player. The ledge is now flush with the lift.
5. **Smaller fixes.**
   - Characters and text were small on a phone: camera zoomed 1.2x, HUD text 20 px, bigger top buttons.
   - About 35% fewer draw calls in outdoor rooms.
   - Source art was being shipped in the game package: 17 MB → 6.2 MB.

## Known remaining issues
- **Not yet played on a real iPhone or Android phone.** Everything was tested in headless Chrome emulating a 844x390 touch screen. Real feel, FPS and audio on Safari are unconfirmed.
- **Untested combinations.** Each piece is tested on its own, but the full region has not been played start to finish by hand, and difficulty is untuned. The Sentinel may be too hard or too easy.
- **I could not listen to the sounds.** They were picked by file name, with levels checked by tool only. Some may sound wrong.
- **Enemies are single painted sprites** moved by code (squash, lean, flash), not part-rigs. The player's joint caps show as dark circles at the knees and elbows.
- **The concrete tiles were made seamless by mirroring,** so a faint symmetric pattern is visible.
- **The temporal gate can also be beaten by chaining dodges,** not only with Accelerate.
- **Two unexplained quirks:**
  - Brave never saved ChatGPT downloads to ~/Downloads, though ChatGPT reported "saved". I couldn't find out why.
  - One texture drew as a white box until I switched it to a sprite. The cause is unknown, but it's fixed.

## Test first on iPhone
1. **Start screen.** Open the URL in landscape. The HP bar and pistol button should be clear of the notch, and the page must not zoom or scroll.
2. **Room 1 controls.**
   - Move with the left thumb near the Collector. It should never start a time drag unless you hold still.
   - Swipe up to jump, tap to attack, hold for a heavy attack, swipe sideways to dodge.
   - Hold the moving platform, drag the line onto yourself, release, then jump across.
3. **Corridor.** Watch the Runner's flash-then-dash. Hit the lever by the shutter, then walk into the shutter (shortcut).
4. **Hub.** Touch the Anchor, **reload the page**, and check that you start at the Anchor.
5. **Shaft.**
   - Use the donor cell to power the lift and ride up.
   - Take the Accelerate module.
   - Steal from the upper cell, drop the line on yourself, step on the plate and run through the gate.
   - Hit the cracked wall 3 times for the secret room.
6. **Sentinel.**
   - Is the fight fair?
   - Does the sound work? Safari needs one tap first.
   - Does FPS hold? Tap DEBUG to see it.
7. To restart from scratch: MAP → ERASE SAVE.

## Art not generated
None missing from the list. Simplifications: the three enemies were drawn on one sheet and are used as whole sprites, not separated parts. The hub and secret room reuse the corridor background, tinted. The wall, pipe and platform tiles are partly unused (pipes not placed).

## How the art got onto disk
The image is shown at native size inside the ChatGPT page and captured in tiles with the browser tool's lossless capture. The tiles are stitched back together, and sprites are captured on black and on white to recover exact transparency. The scripts are `tools/stitch.sh` and `tools/matte.sh`. Full-size sources are in `assets/art/incoming/` (kept in git, not shipped).
