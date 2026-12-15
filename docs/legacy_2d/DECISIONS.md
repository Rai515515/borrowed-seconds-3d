# Decisions log (overnight run 2026-11-29)

Decisions made without asking (the user was asleep). Newest at the bottom.

- **M1 bug list was empty** (the two "MY BUGS" bullets had no text). Nothing specific to fix, so M1 = bug hunt:
  extend the automated tests + play the live web build in Chrome, fix what is found.
- Baseline before any change: `./test.sh` 30/30 PASS, commit 43244ec, live site serving that build.
- **Web touch test added** (`./webtest.sh`, `./verify_live.sh`, `tools/webtest.mjs`): headless Chromium emulating an
  iPhone-sized landscape screen (844x390, DPR 3) sends REAL browser touch events; the web build publishes a small
  `window.bsState` snapshot (player state, counts of jumps/attacks/dodges, ammo...) so the test can check results.
  An early failure ("joystick stops when the 2nd finger lifts") was traced to the TEST sending an invalid CDP event
  (touchEnd must carry no points), not to the game. Fixed in the harness.
- **Bug fixed: left thumb hijacked by enemies.** A press within 85 px of an enemy always started a time drag, even
  on the joystick half, so the player could not move when an enemy was under the thumb. Now the left half starts the
  joystick; only a thumb held still on a target for 0.2 s (`left_drag_delay`) becomes a time drag. Right half unchanged.
- **Bug fixed: HUD/pistol under the iPhone notch/rounded corners.** `viewport-fit=cover` let the canvas extend under the
  landscape safe areas (~47-59 pt each side); removed so Safari keeps the game inside the safe area.
- **Readability on phones:** camera zoom 1.2 (character ~20% larger), HUD text 16->20 px, top buttons radius 34->40.
- **M2 (ChatGPT art) stopped after 3 failures, placeholders kept.** One chat was started and the style sheet image
  generated fine, but getting the file onto disk failed 3 different ways: (1) script-made download link,
  (2) ChatGPT's own Download button, twice (ChatGPT showed "Your image is saved" but no file appeared in ~/Downloads;
  the browser's download list can't be inspected from here), (3) sending the bytes to a localhost receiver, which
  chatgpt.com's Content-Security-Policy blocks (`connect-src`). Root cause of (1)/(2) unknown (browser side).
  Per the rules: logged, placeholders kept, continued with M3. The palette was read from the generated
  style sheet (pixel sampling in the page) into `assets/art/palette.md` and used for the code-drawn rooms in M3.
- **M3 structure:** one `scenes/world.tscn` (now the main scene) builds rooms from code (`scripts/world.gd`) and swaps
  them in place; the old grey-box room stays as `scenes/room.tscn`, used only by the mechanics smoke test.
  Rooms: apartment (tutorial + freeze platform + 1 Collector) -> corridor (2 Collectors + Runner, shutter lever) ->
  hub (Chrono Anchor + Mara terminal) -> shaft (donor cells, dead lift, Accelerate module, temporal gate, cracked wall
  to the secret storeroom) -> arena (Sentinel). The secret room has the +25 charge capacity upgrade.
- **Shortcut design:** the shutter is in the corridor next to the hub exit; hitting its lever opens it for good and it then
  links straight to the apartment start (and back). From the apartment side it says "opens from the other side".
- **Accelerate before the shaft:** dropping the time line on yourself still works but only KEEPS the stolen time
  (no speed boost) and leaves the target frozen. That is how the room-1 freeze puzzle is solved. After the
  Accelerate module (shaft, saved) it becomes Accelerate as before (costs 20).
- **Temporal gate** stays open 1.4 s: too short at run speed (~1.9 s needed), enough with Accelerate (~1.25 s).
  (A well-timed dodge chain can also make it; accepted as a skill route.)
- **Sentinel**: 100 HP, shield blocks FRONT hits while guarding; openings = behind / recovery / time freeze (bosses
  stay frozen only 1.6 s, 10 s cooldown). Phase 2 at 50 HP: roar, faster, 3-shell burst, leap slam with jumpable
  shockwaves. Entrance gate locks when you walk in; death -> scene reload at the Anchor with the boss reset.
- **Death/RESET** = reload the world at the last Anchor (or the apartment start if none). Charge resets to 0.
- **Save on the web uses localStorage**, not Godot's user:// (IndexedDB). The web test caught the anchor save staying
  in memory only (IndexedDB held an older copy), so progress was lost on reload. localStorage writes are synchronous.
  Native builds (Android/desktop) still use user://. Map overlay has an ERASE SAVE button.
- **Real bug fixed by the region test:** a 25 px gap between the shaft lift and the upper ledge trapped the player
  (capsule is 28 px wide). The ledge now starts flush with the lift.
- **Performance:** lit windows only (dark ones implied), ~35% fewer draw calls in the exterior rooms
  (headless software-render FPS 13 -> 19, same as the simple rooms).
- Debug/test hook: the web build accepts `?room=<id>&entry=<name>` to start in a room (used by `tools/webshots.mjs`).
- Tests now keep Godot's user data inside the project (`XDG_DATA_HOME=.toolchain/data`).
- **M4 audio source:** kenney.nl only serves downloads through a JavaScript popup (no direct link), so Kenney's own
  OpenGameArt uploads were used (same author, CC0). Packs: Kenney "50 RPG Sound Effects", Juhani Junkala
  "512 retro sound effects", kresiek-the-furry "AMB Rain Loop 1": all CC0, license checked on each page and in the
  pack's own license/INFO file. Every file's source is listed in CREDITS.md. The "Sci-fi Sounds" pack download failed
  (timeout) and was not needed. Sounds were picked by name; I can't listen to them, so levels were only checked
  with ffmpeg (none silent, none clipping above 0 dB). Footsteps -16 dB, rain -14 dB, so they sit under the action.
- Rain ambience plays in the outdoor rooms (apartment, Sentinel yard) and fades out indoors.
- **M2 resumed (after M3/M4) with a download-free method:** the generated image is shown inside the ChatGPT page at
  native pixel size (an overlay), captured in tiles with the browser tool's lossless zoom capture, and stitched back
  (`tools/stitch.sh`). Sprites are captured twice, on black and on white, and the exact alpha is recovered from the
  difference (`tools/matte.sh`). Result is pixel-identical to the original except for alpha rounding.
  (The tool draws the mouse pointer into captures, so tiles are 896x320 CSS px with the pointer parked below.)
- **Player art:** ChatGPT parts sheet -> 11 parts cut by connected components; joint points read off a 50 px grid;
  scale fixed by leg length so the hip stays 45 px high and the existing 11 animations work unchanged
  (`tools/process_player_art.sh`, `assets/art/player/parts.json`, `puppet.gd` uses pivots). Rig joints moved to fit
  the art (neck 19, shoulders 14, elbows 14, hand 20 px). Gauntlet forearm = front (sword) arm, as in ChatGPT's
  own reference figure; back limbs tinted 72% for depth; the coat's dark shoulder-socket oval is painted over.
- `build/.gdignore` added: Godot was importing every screenshot PNG under build/.
- **Enemies use one assembled painted sprite each** (ChatGPT drew all three on one sheet), animated in code: squash in
  wind-ups, lean in dashes, red flash tint for telegraphs, cyan when frozen, dim during recovery (`enemy_art.gd`).
  Full separated-part rigs for enemies were skipped: too much rigging for one night; hitboxes are unchanged.
- **Backgrounds:** 4 painted 16:9 backgrounds (apartment, corridor, shaft, industrial skyline) drawn behind rooms with
  gentle parallax and scaled so the view never leaves the image. Hub and storeroom reuse the corridor one (tinted).
  Rain FX still drawn on top outdoors. JPEG q84 (~170 KB each).
- **Tiles:** concrete fill and wall tiles were made seamless by mirror-tiling (no time for hand-made seams); the floor
  top uses the brass-lipped strip; tall solids/ceilings use the brick-and-panel wall tile.
- Source art (assets/art/incoming/, ~12 MB of full-size PNGs) is kept in git but excluded from exports (+ .gdignore): game package 17 MB -> 5.3 MB.
- **Props** (anchor, terminal, donor cell, lift, temporal/arena gate, shutter, fan, debris) and **UI icons** (health,
  charge, pistol, anchor) from ChatGPT are wired in; code-drawn versions stay as fallbacks if a PNG is missing.
  The temporal gate art is squeezed to 96 px wide to match its narrow collider.
- Moving platform: drawing its texture inside `_draw()` rendered as a solid white box on the web build (cause not
  found; same call works for other props). Switched it to a Sprite2D child, which renders correctly (screenshot).

## Pass 2 (2026-11-29, theme-independent)

### Step 1: camera & scale
- **Zoom 1.92** (= 1.6x the old 1.2), in `resources/camera_tuning.tres` (`zoom`). On an iPhone the player is now ~16% of the
  screen height (was ~10%). Rooms are all wider/taller than the view, so camera limits still work unchanged.
- **Look-ahead 170 px** in the facing direction (swings across in ~0.25 s when turning), **player framed low**
  (view centre 95 px above the feet) so ledges and threats above stay visible, and the view drops 110 px while falling fast.
  All in `camera_tuning.tres`; the camera is `scripts/follow_camera.gd`, used by the region and the test room.
- **HUD for arm's length:** HP/charge bars 520x52 / 520x44 with 32/28 px text (were 340x30, 20 px), icons 80 px.
  Everything stays 30 px (`Hud.MARGIN`) inside the edges; the page itself already stays out of the notch.
  1 pt on an iPhone landscape = ~2.3 game px, so a 64 pt target = ~148 px.
- **Pistol button:** radius 92 touch / 80 drawn = ~80 pt across. The ammo count moved from the top-right corner to
  right above the pistol button, where your thumb already is.
- **One top-right MAP button (~64 pt)** replaces the four small RESET/DEBUG/SHAKE/MAP buttons. It opens the map plus a
  settings row: SCREEN SHAKE, DAMAGE NUMBERS, DEBUG, RESTART, ERASE SAVE. Fewer tiny buttons = fewer mis-taps; the
  test room shows the same row under a MENU button.
- Tutorial/room signs moved down so they sit inside the (smaller) view instead of above it.
- Web test fix: at the new zoom the test's right-thumb tap point (75%/55% of the screen) could land within the 85 px
  time-drag radius of the approaching Collector, so a "tap" became a time drag (intermittent FAIL on tap/swipe checks).
  Test gestures now use 75%/30% (sky). Headless software-rendered FPS is 12 (was 19 at the old zoom: more painted
  pixels per frame); real phones render on the GPU.

### Step 2: combat feel
- **Snappier player** (`player_tuning.tres`): run 250 -> 280 px/s with faster accel/decel; light swing 0.30 -> 0.24 s;
  heavy 0.55 -> 0.46 s; dodge 0.25 -> 0.22 s with cooldown 0.65 -> 0.40 s and distance 175 px.
- **Dodge cancels a swing** once its hit window is over (Dead Cells-style recovery cancel).
- **Dodge-through:** i-frames now cover the whole dodge (0.26 s > 0.22 s), and the player's body never collides with
  enemies (it never did: player mask = world only) - so you always roll through. **No contact damage**: only an
  enemy's attack hitbox hurts, never touching its body (combat test proves both).
- **Hit feedback:** white flash, sparks, hit pause (light 0.06 s, heavy 0.13 s), knockback scaled by damage, stagger
  state on every hit (Collector/Runner), screen shake (toggle in MAP menu), floating damage numbers (toggle in MAP menu,
  orange + bigger for heavy hits, red when YOU are hit) and a red flash on the player.
- **Telegraphs:** every wind-up shows a yellow-then-red "!" bubble above the enemy, the body flashes, and a warning
  beep plays; big attacks (Sentinel bash/slam) get a "!!" bubble, a deeper alarm and longer wind-ups (0.6 -> 0.75 / 0.8 s).
- New shared base class `scripts/enemy_base.gd` (body/hurtbox/hitbox, time-drag API, damage feedback, telegraphs, drops);
  Collector, Runner and Sentinel now extend it. `scripts/fx.gd` = damage numbers + sparks.
- 10 new sounds (warnings, explosion, laser, shield break, saw, flame, spike, fuse) were **synthesized with ffmpeg**
  (pure tone/noise generators): no downloads needed, CC0. Listed in CREDITS.md.
- New test suite `tools/combat_test.gd` (run by `./test.sh`). Old smoke checks that hard-coded the old speed/timing now
  read the tuning; one combo check had to give its dummy more HP (HP is now clamped at 0, so a kill under-reported the hit).

### Step 3: enemy mechanics
- **Packs take turns:** every enemy asks `Game.request_attack()` before a wind-up; at most **2** hold an attack slot.
  The others HOLD ~170 px away and shuffle (test: 4 Collectors never have more than 2 attacking).
- **Collector:** close = "!" then a 2-hit SWIPE combo (9+9); 130-230 px away = a longer "!" then a 170 px LUNGE (15)
  followed by a long recovery (the lunge is its gap-closer, every 2.5 s: deterministic instead of random, so it is
  readable and testable). At <=35% HP it flees once per life: runs to a charge orb on the floor and eats it (+14 HP),
  or with no orb nearby runs off and RECHARGES for 1.5 s (+14 HP unless you hit it first). Light hits don't interrupt
  a committed strike; heavy hits do.
- **Runner:** dashes THROUGH you to 160 px past where you stood, is OPEN for 1 s, turns ("!" 0.42 s), dashes back
  through you, OPEN 1 s again. While OPEN hits do x1.5 and stagger; any other time they only GLANCE (half damage).
  Dodge or jump each dash.
- **Shield Guard (new, 60 HP):** tower shield blocks every frontal hit (pistol too). It turns only after you've been
  behind it for 0.7 s ("BACK OPEN"). A frozen guard can't block. A heavy hit (>= 25) breaks the shield permanently.
  Attacks: shield bash ("!", 16) and an overhead club ("!!" 1.0 s wind-up, 26, big hitbox). Placeholder look: the
  Collector sprite in steel blue + a drawn shield.
- **Sniper (new, 30 HP):** red laser sight tracks for 0.55 s, locks (beep) and fires at 0.8 s. The bolt flies at
  520 px/s - slow enough to catch: hold it with a time drag and it stops mid-air (steals 8 charge), hangs, then fizzles.
  Freezing the Sniper mid-aim cancels the shot. It hops back when you get within 210 px. Placeholder: green Runner sprite + rifle.
  Note: catch bolts with the RIGHT thumb; on the left half a touch only becomes a time drag after holding 0.2 s.
- **Bomber (new, 20 HP):** runs at you, lights a 1.2 s fuse up close (red blast ring, "!!", accelerating beeps), blast
  r=120: 30 to you, 45 to every enemy inside. Freezing stops the fuse; hitting a frozen bomb KICKS it (640 px/s arc) and
  it explodes on the first enemy it touches or where it lands. Killing it mid-fuse sets it off. Code-drawn placeholder.
- **Elites:** 18% of regular spawns (tests use 0%) get one random affix: SWIFT (whole AI 1.35x faster), WARDED (a bubble
  absorbs the first 3 hits), VOLATILE (explodes 0.6 s after death). Glowing outline in the affix colour + its name above
  it, 1.6x HP, 2x+1 charge drops. The secret room's guard is always a SWIFT elite.
- **Sentinel phase 3 "MELTDOWN" at 25 HP** (phase 2 stays at 50). New CHRONO PULSE (phase 3 only): 1.3 s charge with
  rings and "FREEZE IT or DODGE THROUGH", then a 460 px-tall wall rolls out both ways at 800 px/s. Too tall to jump; the
  only answers are a dodge-roll through it or freezing the Sentinel during the charge ("PULSE DISRUPTED", it opens up).
- **Rebalance:** bash 20->22, slam 18->20, shockwaves 12->14, shells 15->14, pulse 26; phase speeds 1.0/1.3/1.45.
  **Evidence:** two scripted bots fight a fresh Sentinel in the combat test (game run 3x faster). A CARELESS bot (walks
  up, mashes attack from the front, never dodges) dies in ~26 s without getting past the shield. A CAREFUL bot (reads
  telegraphs, rolls through bashes/pulses, jumps shockwaves, steps off the cannon line, hits only during openings,
  freezes the pulse) wins without taking damage. A real careful player won't be frame-perfect, so expect to take some hits.
- New enemies placed: corridor = Shield Guard + Collector pack; shaft = Bomber (floor) + Sniper (gate ledge); secret
  room = SWIFT elite guard. Region regression test clears enemies before puzzle checks (combat is tested separately).

### Step 4: traps
- One base, `scripts/trap.gd`; 7 trap types + a timed door in `scripts/traps.gd`, all drawn in code (placeholder art).
  Every trap runs on a visible cycle with a warning beat (spikes peek, crusher shakes + floor shadow, flames sputter,
  laser shows a thin aim line, debris cracks + floor shadow, turret barrel glows, floor shakes).
- **Time powers on ALL traps** (they are time objects like the platform):
  - FREEZE = hold it: it stops dead and does no damage; stays frozen 3 s after you let go (drop on yourself).
  - SPEED UP = hold it and let go ON the trap itself (or drop time stolen from anything else onto it): -15 charge,
    the cycle runs 2x for 6 s. (Chosen because "Accelerate" already means "drop on yourself"; releasing on the
    trap reads as "push time into it".) A sped-up trap does not also sit frozen for 3 s.
  - DRAIN = keep holding 1.8 s (a ring fills, "keep holding: DRAIN"): off for good, +20 charge on top of the +10 steal.
    The cost is the hold: the world only slows to 25%, enemies keep coming and that thumb is busy.
- Types: spikes (15), saw on a rail (14), crusher (35), flame jet (12/tick), laser jet (18), falling debris (20),
  collapsing floor (crumbles 0.6 s after you land, returns after 3 s; drained = stays solid), wall turret (slow
  freezable bolts, 14; holds fire within 300 px so it never shoots you as you walk in), timed door (open 1 s of every
  4 s: FREEZE it while open to keep it open, SPEED UP to open twice as often, DRAIN releases the lock for good).
- Per room: apartment spikes (tutorial sign), corridor flame jet + saw, hub falling debris (by the shaft exit),
  shaft crusher, arena spikes on both side platforms (the boss floor stays clean so the fight stays readable),
  storeroom laser.
- **Two new gauntlets between the shaft and the Sentinel:** Pressure Works (spikes, crusher, floor saw, 2 collapsing
  floors over a pit, wall turret, timed door, one random-affix elite) and Furnace Run (2 flame jets, laser, 2 debris,
  spikes under a saw, crusher, a 2-Bomber pack) ending at a NEW Chrono Anchor right before the arena, so a boss death
  no longer sends you back through both gauntlets. Map widened to 8 columns.
- Test tools now delete their throwaway Chrome profiles: ~50 MB each piled up in /tmp/claude-1000 and filled the
  temp quota mid-run. I deleted only those test profiles (my own throwaway files) to continue.

### Step 5: loot
- `scripts/loot.gd`. **CELLS** (gold gems) drop from every enemy: Collector 3, Runner 2, Shield Guard 5, Sniper 3,
  Bomber 2 (only if YOU set it off), Sentinel 25; elites x3. They pop out, then fly to you within 260 px. Saved.
  Cells are kept on death and there is nothing to spend them on yet (that's the scaling step: shop/upgrades).
- **Weapon drops:** regular enemies 6%, elites 35%, the Sentinel always. **VIGOR** (+10 max HP, up to +50, saved):
  regular 3%, elites 15%. Walking over a weapon equips it and leaves your old one on the floor (swap, Dead Cells-style).
  The equipped weapon is saved.
- **3 sword variants** (the standard TIME-BLADE stays): QUICKSILVER RAPIER (FAST: 8/9/13, 0.17 s swings, heavy 20),
  FOUNDRY CLEAVER (HEAVY: 18/21/30, 0.36 s swings, heavy 44; its 3rd light hit is >= 25 so it breaks Shield Guard
  shields), LONG GLAIVE (REACH 118 px vs 65: 11/12/17, heavy 25). The painted sword is tinted and lengthened per
  weapon (placeholder until theme art). HUD shows cells + weapon name under the bars.
- Tests: random weapon/vigor drops are switched off in the test suites (`Loot.no_items`) so runs stay deterministic;
  the loot test forces drops and separately checks the drop rates over 4000 rolls.
- Web debug: `?loot=1` lays out every pickup next to the player (screenshot check).

# Pass 3: cyberpunk roguelite scale-up (2026-11-29)

## M1: run system
- **Chunks are code-built** (no editor in this setup): each chunk = a data entry (size, solids, sockets, tier, tags,
  links) + a build function for enemies/traps/props (`scripts/chunks_slums.gd`, `chunks_hub.gd`, registry
  `chunk_lib.gd`). The data part is what the generator and the pathfinding check read, so they never need to build nodes.
- **Chunks are separate rooms** swapped in place (as before), not stitched into one continuous level: it reuses the
  whole existing room/camera setup and kept every puzzle intact. Travel is one-way (Dead Cells-style exits only);
  the door you came in through is shut.
- **Sockets** left/right/up/down with an exit trigger and an optional seal (solid used when that socket isn't the exit).
  Exit "right" leads to the next chunk's "left" etc.; chunks also get a map cell and two chunks may never share one.
- **Pathfinding check** (`scripts/nav_check.gd`): simulates the real player (gravity 1100, jump 430, run 280,
  28x84 box) walking, walking off edges and jumping at 7 speeds against the chunk's solids; BFS until the exit
  door is touched. No dodge, no air steering = conservative. One-way "links" cover lift rides and frozen-platform
  crossings (the only moves physics can't see). Results cached per chunk + socket pair; a whole biome
  generates in ~0.1 s.
- **Rules enforced** (`scripts/run_gen.gd`, re-checked by `RunGen.problems()` in the test): start -> 6..10 -> boss,
  no identical chunks in a row (no repeats at all while unused chunks remain), tiers of combat/trap/puzzle chunks
  never drop, >=1 treasure and >=1 health chunk, sockets match, unique map cells, every chunk's in->out passes the check.
  Treasure/health chunks are tier 0 (fit anywhere, never first).
- **Seeded**: `RandomNumberGenerator` seeded from the run seed + biome. Same seed = same layout (tested).
  Seed shown in the pause menu (MAP). Web debug: `?seed=<n>` starts a run with that seed.
- **Converted Silent District rooms**: apartment = start chunk (tutorial), corridor (t1), shaft (t2 puzzle), works (t2
  trap), furnace (t3), hub -> "Neon Clinic" (health), secret -> "Forgotten Storeroom" (treasure), arena -> boss chunk.
  Removed what makes no sense in a roguelite: Chrono Anchors, the shutter shortcut, the breakable secret wall,
  the Accelerate module pickup and the temporal gate (Accelerate is now the biome 1 boss's Grid Key; the shaft's
  side ledge became an optional Accelerate key vault). The secret wall/lever/anchor scripts stay in the repo, unused.
- **Saves**: META (`borrowed_seconds_meta_v2`: cells, Grid Keys, vendor upgrades, blueprints, starting weapons, boss
  kills, stats) and RUN (`borrowed_seconds_run_v2`: seed, biome, chunk index, HP, charge, flasks, weapons, mods, vigor,
  used stations/chests). Both localStorage on the web, user:// elsewhere. The run is saved on entering each chunk;
  a reload resumes at the start of that chunk. Old v1 saves are ignored (fresh start).
- **Death** ends the run (RUN wiped, cells kept). **Pause** (MAP) freezes the game during a run; it shows the
  run map (only explored chunks + "?" for the next), the seed and your mods, plus ABANDON RUN.
- **Cells are banked instantly** into META (the brief says currency is permanent), so dying never loses them.

## M2: Safehouse hub
- Safehouse = a hub chunk: Mara terminal (story chapter = number of different bosses killed, `scripts/story.gd`),
  VENDOR, WEAPON RACK, RUN DOOR (walk in = new run, random seed).
- **Vendor and rack don't pop up on their own**: the first version opened the shop when you walked past (the web touch
  test caught it: the panel paused the game and ate every touch on the way to the run door). Now standing there shows
  a big SHOP / WEAPONS button (top centre); tap it to open. Panels pause the game; LEAVE closes.
- Vendor stock (cells, META): +1 health flask (60, 150 - max 3 flasks), +25 charge capacity (50, 120), blueprints
  that add CLEAVER (60), GLAIVE (60), SCATTERGUN (50) to the drop pool, ARMORY ACCESS (80) = choose starting melee +
  ranged weapon at the rack. Base pool: Chrono Blade, Needle Rapier, Sidearm.
- **Health flasks**: new button left of the gun button (runs only), heals 60% max HP; refilled by MED STATIONs.
- **Grid Keys** (META, permanent): FREEZE from the start, ACCELERATE dropped by the biome 1 boss (first kill), DECAY by
  the biome 2 boss. ACCELERATE keeps its old gesture (hold something, drop on yourself). **DECAY** is the mirror
  gesture: hold YOURSELF, drop the line on an enemy or rusty door (costs 25): the enemy ages for 6 s (+50% damage
  taken, Shield Guard's shield rots, Riveter's plating comes off). Without the key, holding yourself does nothing.
- **Key doors** guard optional vaults inside chunks (better chest: +1 weapon tier, more cells). Green = Accelerate
  (drop time on it), rust = Decay. Never on the main path, so the pathfinding check ignores them.

## M4: Biome 1 NEON SLUMS
- 19 chunks (8 converted + 11 new): start `apartment`; tier 1 `corridor alley market stairwell noodle`; tier 2
  `shaft works rooftops substation billboard`; tier 3 `furnace checkpoint(elite) underpass`; health `hub clinic2`;
  treasure `secret pawnshop`; boss `arena` (Enforcer Yard). `stairwell` and `noodle` have an UP exit (fire escape /
  hatch); `rooftops`, `substation`, `clinic2` can be entered from below, so some runs climb.
- The pathfinding check caught 4 real bugs in my first drafts (a step under a platform you couldn't jump onto from one
  side in market / checkpoint / pawn vault; rooftop gaps of 180 px at the edge of jump range). Fixed by moving the
  platforms 80 px off the steps and cutting the gaps to 140-150 px.
- Every new puzzle is solvable inside its chunk (substation lift: donor cell in the same chunk).
- **Boss**: the Sentinel is renamed ENFORCER UNIT (same 3 phases: OVERDRIVE at 50 HP, MELTDOWN pulse at 25 HP).
  First kill drops the ACCELERATE Grid Key, every kill drops a tier 2+ weapon. Class name kept (`Sentinel`) so the
  tests and scripts didn't need a rename.
- **Cyberpunk look before the painted art (M6)**: code-drawn neon layer (`RoomArt.NeonLayer`): outdoor chunks get a
  parallax skyline with lit windows in cyan/magenta/amber, vertical neon signs and hologram ads; indoor chunks get
  flickering neon strips and hanging cables. Painted backgrounds tinted blue/violet, floor tiles cooler with a cyan
  edge, signs in cyan frames. Tutorial signs moved below the HUD (they were hidden under the HP bars).

## M3: run loot
- **"Max 2 weapons + gauntlet"** = one MELEE slot (tap combo / hold heavy) + one RANGED slot (the gun button) + the
  gauntlet (time powers). A pickup swaps into its own slot and leaves your old weapon on the floor. This keeps the
  touch controls unchanged (no extra weapon button).
- Weapons: melee CHRONO BLADE (start), NEEDLE RAPIER (fast), FOUNDRY CLEAVER (heavy), NEON GLAIVE (reach); ranged
  SIDEARM (start pistol) and the new SCATTERGUN (5 pellets x 7, 420 px cone, 2 shells, closer = more pellets).
- **Tier** 1-3 (x1.0 / x1.3 / x1.65 damage). Biome 1 rolls 70/25/5%, biome 2 30/50/20%; vault chests and bosses +1 tier.
  Every drop has exactly 1 **modifier**: FROSTBITE (x2 vs frozen), INCENDIARY (burn 4 x 5), ARC (50% jumps to the
  nearest other enemy), SIPHON (+3 charge per hit), KEEN (1 in 5 hits x2). Starting weapons are tier 1, no modifier.
- **Mods** (1 of 3 at each biome's GRID UPLINK, seeded by the run): Overclock +20% dmg, Subdermal Plating +30 HP,
  Time Thief, Cold Snap, Spare Medkit +1 flask, Capacitor +25 charge cap, Bounty Chip +50% cells, Quick Hands,
  Afterimage, Executioner.
- Drop rates kept from Pass 2 (6% / 3% regular, 35% / 15% elite).

## M5: Biome 2 FOUNDRY STACKS
- 14 chunks (`scripts/chunks_foundry.gd`): start Foundry Gate; t1 Conveyor Line, Steam Vents (UP exit via a steam
  launch onto the gantry), Smelter Floor, Catwalks; t2 Press Line, Crane Bay, Cargo Lift (puzzle: donor cell + dead
  lift, enterable from below), Forge Heart; t3 Overseer Post (elite), Slag Run; Shift Infirmary (health), Tool Crib
  (treasure + Accelerate vault); boss Clock Tower Floor. A run now goes Neon Slums -> mod choice -> Foundry Stacks ->
  mod choice -> run won.
- **New traps** (time objects like all traps): CONVEYOR (carries you; freeze stops it), STEAM VENT (harmless, launches
  you ~256 px up once per burst: a traversal tool; the pathfinding check models it as a link), CRANE (crate on an
  overhead rail, 20 damage).
- **RIVETER** (70 HP): plating = every hit does 20% ("CLANG"). Two heavy hits (25+) crack it off, or DECAY rots it at
  once. Rivet gun (3 rivets x 10, "!") and stomp (24, "!!"). Since DECAY only comes from this biome's boss, the first
  clear relies on heavy hits / the Cleaver; later runs get the shortcut.
- **DRONE** (12 HP, flies, swarms of 2-4): hovers in a ring above you, dives one at a time through the attack slots
  ("!" then a 520 px/s dive, 8 damage). One swing kills it.
- **THE CLOCKMAKER** (160 HP): pendulum sweep ("!!", 22), gear toss ("!", 14; 3 gears in phase 2), and REWIND: after
  losing 30+ HP since its mark it winds back for 1.8 s and heals everything back. Freezing it during the rewind
  shatters it: no heal, stunned 2.2 s, +50% damage taken. First kill drops the DECAY Grid Key.
- Placeholder art: Riveter = Collector sprite in rust with drawn plates, Drone and Clockmaker fully code-drawn.

## M6: ChatGPT art - PARTLY DONE (backgrounds)
- First attempt blocked: the Claude-in-Chrome extension was not connected during the main Pass 3 session.
- Second attempt (same night, extension connected): one ChatGPT chat, 6 painted 1672x941 backgrounds - neon street,
  slum interior, rooftop/corp yard, Safehouse loft, Foundry hall, Foundry furnace. Saved with a script-made download
  link (it works in this Chrome; ~/Downloads received each file, md5 all different). Sources in
  `assets/art/incoming/pass3/` (not exported).
- Rooms now pick a background by biome + style (`RoomArt.bg_name`): Slums outdoor -> street, rooftop/arena -> rooftop,
  everything else -> interior; Foundry -> hall, furnace style -> furnace; Safehouse -> loft.
- The 4 old Pass 1 backgrounds are removed from the game (sources stay in `incoming/raw`).
- New backgrounds are imported as lossy WebP (quality 0.82) instead of lossless: 1.4 MB for 6 vs 3.2 MB for the old 4.
  Web pck went from 8.7 to 6.5 MB gzipped.
- The art is already dark and busy, so tints are 0.6-0.7 to keep the player and enemies readable.
- Signs in Enforcer Yard, Clock Tower Floor and the Safehouse moved: they overlapped the HUD / the TERMINAL label.
- Not done: painted sprites for the Riveter, Drone and Clockmaker, and for the run props. They stay code-drawn.

## M7: audio
- 2 CC0 music loops from OpenGameArt (license field checked on each page): "Cyber Runner" by ansimuz (Neon Slums) and
  "Cyber March" by iamoneabe (Foundry Stacks, first 120 s with fades so it loops without a hard cut). Vorbis q2,
  1.1 + 1.4 MB. In `assets/music/` (not assets/audio, which Sfx loads in full at start), loaded only when that biome
  starts. Safehouse is silent (rain only where it rains). -13 dB under the effects. MUSIC on/off in the pause menu.
- 9 new effects synthesized with ffmpeg (drone dive, rivet, steam, clock tick, rewind, vendor buy, run door whoosh,
  decay, flask). freesound.org timed out from here and OpenGameArt's pack pages hung for minutes, so synthesis was
  faster and needs no license. Levels checked with ffmpeg volumedetect (-3 to -13 dB peak); I can't listen to them.
- Riveter's rivet gun now fires after 1 s of approaching at range instead of a random 0.9/s roll (the test caught it
  sometimes never firing in 3 s; predictable is also easier to read on a phone).
- Download size (gzipped as GitHub Pages serves it): engine 10.2 MB + game data 8.7 MB = ~19 MB.

# Pass 4 (2026-11-30): art + variety

## Step 0: browser download settings
- The browser the Claude extension is connected to is **Brave** (`/opt/brave-bin/brave`, profile
  `~/.config/BraveSoftware/Brave-Browser/Default`); there is no Chrome/Chromium profile with Preferences. Step 0 was
  applied there (Brave is Chromium-based, same Preferences format). Backup: `Preferences.bak-20261129-225940`.
- Before: `download.prompt_for_download` unset (default), no `default_directory`, and automatic downloads for
  `https://chatgpt.com:443,*` were **already** allowed (setting 1) - which is why downloads worked in Pass 3.
- Set: prompt_for_download=false, default_directory=/home/rahul/Downloads, chatgpt.com automatic downloads = 1.
  JSON validated; after the relaunch Brave rewrote the file and kept all three values (its settings page can't be
  opened by the extension, so this file check is the evidence).
- Brave relaunched itself ~7 s after each close (parent = init; no autostart/systemd/cron/Hyprland rule found). The
  first edit attempt was blocked by my own check because a 2-day-old zombie "brave" entry looked like a live process;
  the edit was made while no live Brave process existed.

## A: art via ChatGPT (one chat, 17 images, no limit hit)
- **Capture = download, not tiles.** The brief says downloads don't work, but with the settings above they do: each
  image's original PNG (with real alpha) is fetched from the page and saved by a script-made link. That is the
  original file, so it is more lossless than stitched captures. Sources: `assets/art/incoming/pass4/`.
- Images: style sheet; Borrower parts; Collector, Runner, Shield Guard, Sniper, Bomber, Riveter, Drone, Enforcer,
  Clockmaker parts (one message each); Slums + Foundry tilesets; props; traps; 2 icon sheets.
  Backgrounds: the 6 painted in the Pass 3 M6 follow-up already cover "2 per biome + Safehouse" (Slums: street,
  rooftop, interior; Foundry: hall, furnace; Safehouse) - not regenerated.
- **Cutting:** `tools/cut_sheet.py` finds the pieces as alpha blobs, reads them row by row, names them in prompt order
  and refuses if the count is wrong. The Collector sheet had a ~37% alpha glow haze over everything: cut at 45% alpha
  and the rest rescaled.
- **Real rigs for enemies** (replaces single image + squash/lean): `tools/build_rigs.py` -> `assets/art/rigs/<name>/`.
  Joint pivots are *measured*: every limb was drawn with a flat mauve joint-cap disc, found by colour + erosion; the
  torso's painted shoulder socket is found the same way and the arm is attached on it (its cap covers the socket).
  Hip/neck are torso fractions, checked in standing/walking previews (`tools/rig_preview.py`) and in the engine
  (`?gallery=2`). `scripts/enemy_rig.gd` chains the part transforms in code (no extra nodes) and keeps the lowest
  foot on the ground; `EnemyRig.pose()` turns the numbers every enemy already has (wind-up squash, attack lean,
  walk speed, death) into joint angles, with holds per character (shields stay in front, rifle level, Enforcer cannon
  raised while aiming, Clockmaker pendulum = its sweep angle). Code-drawn rivet gun / tower shield / rifle / bomb /
  drone / Clockmaker shapes are only drawn when a rig is missing. Broken Shield Guard shield = forearm part hidden.
- **Player:** same measuring, written in the existing puppet format (`assets/art/player`, `parts.json`) by
  `tools/build_player.py`, which also moves the skeleton joints in `scenes/player.tscn` to fit the art. The art is
  scaled so thigh + shin = 45 px, because the animations key the Hip at 45 px - all 11 animations work unchanged
  (checked in `?gallery=1`). Sword turned blade-down to match the animations; back limbs darkened 28%.
- **Readability:** the dark characters vanished into the busy backgrounds at phone size. Every painted character now
  has a rim light (`resources/rim.gdshader`): cyan on the player, red on enemies (friend/foe at a glance). Parts got a
  4 px transparent border for the outline to draw into.
- Debug: `?px=<x>` starts a `?room=` at that x (screenshots of enemies deep in a room).
- **Tiles** (per biome, `assets/art/tiles/<biome>/`): ChatGPT's "seamless" squares repeat almost cleanly as they
  are (panel grids hide the seams); mirror-tiling was tried first and made an obvious kaleidoscope, so it was dropped.
  The top strip carries its own neon (Slums) / hot (Foundry) edge, so the code-drawn neon line is skipped there.
  Safehouse uses the Slums set. Moving platforms use the biome's platform art.
- **Props** (`assets/art/props/`): exit/entry doors (painted door against the wall it leads through; the thin cyan
  frame + "EXIT >" label stay as the gameplay signal, entries dimmed), vendor, weapon rack, Mara terminal, Grid
  Uplink, cache, med station, key door, run door. **Traps**: spikes (tiled, rise with the spikes), saw (spins),
  crusher block, laser/flame emitter (turned along its beam), turret (mirrored to its side), conveyor (tiled,
  chevrons kept on top), steam vent, crane hook. Beams, steam, telegraph flashes and frozen/drained marks are still
  drawn in code. Every painted prop keeps its code shape as a fallback if the PNG is missing.
- **Icons** (`assets/art/ui/`): HUD heart/charge/cell, gun button follows the gun you hold (pistol/scattergun),
  flask button, MAP button, cards in the shop / rack / mod choice get an icon (top right), weapon + vigor pickups,
  cell pickups, Grid Keys.
- **Code-drawn neon layer removed** wherever a painted background exists (it only remains as a fallback).
- Debug: `?panel=shop|rack` (Safehouse) opens that panel for screenshots.
- Web download after A: pck 11.3 MB + wasm 10.1 MB (gzipped) = 21.5 MB.

## B: layout variety
- **Why runs were flat:** "down" sockets existed only as entrances and only 3 Slums chunks + 1 Foundry chunk had
  an up exit; a vertical transition needed one of those followed directly by a down-entrance chunk.
- **12 vertical connector chunks** (6 per biome, `scripts/chunk_vert.gd`): Fire Escape, Hatch Corridor, Neon Tower,
  Drain Shaft, Sky Bridge, Cable Drop / Ore Chute, Hoist Well, Smoke Stack, Boiler Room, Flue Climb, Casting Pit.
  Each has left, right, UP (zigzag stairs to a top ledge, jump into the opening; entering from above you land on
  the ledge) and DOWN (a floor pit you fall into; entering from below you stand on it and it closes behind you).
  Unused pits are sealed. Two of each biome put the right door up on the top ledge.
  All 12 entrance->exit pairs of all 12 chunks pass the pathfinding check (tested in run_test).
- **Stair fixes found by the pathfinding check:** (1) with the Dead Stairwell's 50 px gap, the low first step could
  only be climbed from the left, so these rooms could only be crossed left-to-right - the 2nd step now starts 50 px
  further right (and is 50 px narrower). (2) climbs passed or failed depending on where the stairs sat relative to
  the check's 20 px walking grid (x=300/700/900 pass, 250/800 fail) - the stairs were placed on passing positions.
  A 64 px step rise was tried for more margin and made it worse (the step above hangs lower), so it stays 70.
- **Existing chunks can be entered vertically:** every ordinary chunk (not start/boss/Safehouse) gets spawn-only
  "up" (dropped in from above) and "down" (climbed in through a floor hatch) entrances just inside its left door.
  Vertical *exits* still need a real opening.
- **Generator rule:** at least 2 vertical transitions per biome (`RunGen.MIN_VERTICAL`); vertical exits are tried
  first 70% of the time, layouts with fewer are rejected (up to 300 attempts; 300 seeds per biome needed at most 9).
  `problems()` checks the rule too.
- **Bug found by the seed walk:** a room's kill line is its height + 100 px, and a pit trigger can sit below that
  (Sky Bridge: trigger 1270-1310, kill line 1300). Rooms whose exit is the pit now put the kill line 300 px below
  the pit trigger.
- Vertical hatches you came through / closed hatches are drawn as a thin outline (was a black box).

## C: feel checks a bot can do
- **Cells per run** (`tools/economy_test.gd`, suite "economy" in test.sh): a bot plays the real layouts of 10 seeds
  in the engine, both biomes: enters every chunk, kills every enemy through the normal death path (real drops and
  elite rolls), opens every cache it can reach, counts the cells that spawn. It does not fight, so this is the
  most a run can earn. Measured (two measurements; elite rolls vary): Slums median 106-113 (range 85-147),
  whole run median 249-254 (206-299), + 18-54 in key vaults.
- **"Typical run"** = Slums cleared + half the Foundry (~180 cells): new players mostly die in the Foundry or at its
  boss. Prices (`RunProps.PRICES`, `Loot.BLUEPRINTS`) went up from 50-80 (2-3 upgrades per typical run) to:
  capacity 100/200, Scattergun blueprint 115, flask 130/240, Cleaver/Glaive blueprints 130, armory 150.
  Cheapest (100) <= a Slums-only run; two cheapest (215) > a typical run -> one upgrade per typical run. The
  economy suite checks exactly that. A full winning run (~250) buys two.
- **Loudness** (`tools/normalize_audio.sh`): EBU R128 (ffmpeg ebur128), target -16 LUFS, true peak <= -1 dBTP,
  for all 47 effects + both music tracks. Short effects (19 of them are < 0.4 s, which the meter gates out as
  -70 LUFS) are measured looped to >= 4 s. Before: -25.7 to -6.3 LUFS (19.4 dB spread), true peaks up to +4.8
  dBTP. After two passes: -20.6 to -14.8 LUFS (5.8 dB), peaks <= -0.7 dBTP. Not reached: door -20.6, lever -19.7,
  footsteps -18 to -19.5, heavy -18.5 (sharp transients: getting them to -16 needs heavy limiting) - stopped
  there rather than re-encoding the lossy files again. The mix stays in code (Sfx.VOLUMES / MUSIC_DB); the rain
  bed was at -31.6 and is now normalised, so its offset went from -14 to -20 dB to keep it under the action.
  Re-encoded at Vorbis q5: the game package grew ~1 MB.
- Web download after C: pck 12.3 MB + wasm 10.1 MB (gzipped) = 22.4 MB.

## Lazy-loaded Foundry art (web)
- Export preset "FoundryPack" -> `build/web/foundry.pck` (27 files: Foundry backgrounds, Foundry tiles, Riveter /
  Drone / Clockmaker rigs, Foundry music; 3.56 MB gzipped). The Web preset excludes them. `publish_web.sh` exports both.
- `Game._load_foundry_pack()` fetches it in the background right after boot (web only) and mounts it
  (`ProjectSettings.load_resource_pack`). Every Foundry loader already fell back to code-drawn art / silence when a file
  is missing; the rig cache no longer remembers a missing rig, and a Foundry room on screen when the pack arrives swaps
  in its background, tiles and music in place (`World._on_foundry_ready`). Android builds keep everything inside.
- Two bugs found on the way: (1) `HTTPRequest.download_file` wrote nothing in the web build -> the body is written to
  user:// by hand. (2) It passed locally but failed live with result 8 (BODY_DECOMPRESS_FAILED): GitHub Pages gzips the
  file, the browser unpacks it, and Godot tried again -> `accept_gzip = false`. The local test server now gzips like
  Pages so this can't hide again; the web test checks the pack mounts and the Foundry art exists.
- First download now 8.75 MB (game) + 10.14 MB (engine) = 18.9 MB gzipped; the 3.56 MB pack follows in the background.

# Pass 5 (2026-12-01): closer camera + everything feels alive

## Step 1: camera (kill test)
- **The 1/6 target was already met, so I zoomed in further.** Measured on the Pass 4 build (844x390 screenshot,
  `build/pass5/before/alley_left.png`): the Borrower was ~138 of 780 screen px = **1/5.7** of the screen height,
  already a bit *bigger* than 1/6. Hitting 1/6 exactly would have meant zooming OUT, against the goal "closer camera".
  I read 1/6 as an estimate and zoomed in modestly: **1.92 -> 2.2** (now ~155/780 = **1/5.0**). One number in
  `resources/camera_tuning.tres` (`zoom`) if it's too close on the phone.
- **Orientations:** the game is landscape-only (sensor landscape, both sides). Both sides give the same view; the
  view test checks an iPhone 19.5:9 screen and a 16:9 phone (narrower view = the worst case).
- **Look-ahead** now leads in the facing direction (150 px) plus up to 60 px more in the running direction.
- **Vertical follow:** the view's height follows the ground you stand on (smoothly). In the air it holds still
  until you are 110 px above or 60 px below that ground, so normal jumps don't bob the screen while stairs, up/down
  rooms and drops do move it. A teleport (>200 px in one frame: respawn, tests) snaps the view.
- **Off-screen enemy arrows:** red arrows on the screen edge for living enemies within 1100 px that are off screen,
  the nearest 6; nearer = bigger and more solid. Hidden while the map or a shop panel is open.
- **Ceiling traps (Crusher, Debris) hang above the view** when you stand on the floor (true before as well: they
  sit at y=140, the floor at 700). Visual fix only: a faint yellow/black hazard strip on the floor where each one
  lands (gone once the trap is drained). Hitboxes unchanged.
- **Rooms can keep their own zoom** (chunk def `"zoom"`). Only the Maintenance Shaft uses it (1.92, the old
  camera): from its vault ledge the only time object you can drag from is the crusher, which is off screen at 2.2,
  so the vault would have been impossible on a phone. Found by the region test once the camera framing changed.
- **New test suite `view`** (`tools/view_test.gd`, 6 checks): every room from every entrance the generator can use;
  the pathfinding check lists every standing spot; the camera's view at each spot (`FollowCamera.view_rect`, same
  maths as the camera) must show every exit, Grid Key, cache, key door, trap (its danger spot) and time object, on
  both screen shapes; every key door / dead lift must fit on screen together with a time object to drag from. A
  control run at 6x zoom must find hidden things (448 at 6x), so the test can actually fail.
  - The Pawnshop and Tool Crib vaults have no fixed time object near the door: the source has to be an enemy you
    lure over (the Riveter chases you). Accepted (worked the same way before); listed in the test output.
- **HUD / touch controls**: they are drawn in screen space, so the zoom doesn't change their size; same coverage as
  Pass 4. The arrows are 18-30 px, only at the very edge.
- **Performance tool** `tools/perf.mjs`: headless Chrome on the real GPU (ANGLE/OpenGL on the laptop's Radeon),
  844x390, CPU throttled 4x, rAF frame times over 8 s per room, measured after the Foundry pack has mounted (a first
  run showed dips that turned out to be the pack mounting mid-measure, in the old build too).

## Step 2: characters alive (visual only)
- **One "alive" layer on top of the existing poses**, never on the physics: the player's puppet node and the
  enemies' rig drawing get an extra transform around the feet (squash, stretch, lean, tilt). Bodies, hurtboxes and
  hitboxes are untouched; the new `feel` suite checks every collision shape stays identical.
- **Idle breathing** (2% height, ~0.4 Hz), **lean into the run/walk**, **jump stretch** (0.86 x 1.14) and **landing
  squash** scaled by fall speed (up to 24%), springing back in ~0.2 s. Player and all 9 enemies (enemies stretch/
  squash when their own physics leaves/lands on the floor).
- **Anticipation:** Collector, Runner, Shield Guard, Sniper and Riveter got their own wind-up pose (runner drops and
  leans in, guard pulls the shield back, sniper ducks to the scope with the rifle kept level, riveter braces and
  raises the gun); Enforcer, Bomber, Drone and Clockmaker already had one. All wind-ups also crouch (squash).
  First versions of the runner (lay almost flat) and sniper (rifle pointed at the sky) looked wrong in the gallery
  (`?gallery=3`) and were toned down.
- **Hit reaction:** white flash for ~0.04 s of game time (it holds through the hit pause, so it reads as 1-2
  frames plus the freeze), knockback (existing), a brief tilt away from the hit (0.1-0.32 rad, decays in ~0.2 s).
  White flash = a `flash` uniform in the rim shader; enemies swap to a shared white twin material (one material
  for all enemies, so no per-enemy shader cost).
- **Death:** a quarter-second slump, then every part flies off on its own arc with gravity and spin while fading
  (enemies 0.9 s; the player's part sprites after 0.35 s, then the room reloads as before).
- Gallery `?gallery=3` shows every rig: idle, wind-up, hit flash, landing, death at 3 moments.

## Step 3: combat juice
- **Hit-stop by size:** heavy hits (heavy attacks, shotgun blasts, getting hit, or any hit of 25+) freeze 40-80 ms
  (40 ms + 1 ms per damage, capped at 80); light hits 25 ms (they were 60 ms before - a light combo now flows).
  Explosions 80 ms. Boss slam shakes keep their own strength.
- **Shake scales with damage:** strength = damage / 22 (10 dmg gentle, 45+ the strongest), for player hits and hits
  on you (x1.3).
- **"REDUCE SHAKE" replaces the old SCREEN SHAKE on/off button** in the MAP menu (same place). Off by default; on =
  every shake at 30% (not zero, so heavy hits still read). Saved with your progress. The desktop F4 key still turns
  shake fully off.
- **Sparks / impact star / muzzle flash** come from one pool of at most 40 effect nodes (the oldest one is reused
  when full; idle ones stop processing). Impacts throw sparks away from the attacker; size scales with damage.
- **Muzzle flash** on your pistol and Scattergun, and on every enemy gun shot (Sniper and Riveter bolts, Sentinel
  cannon, turrets) - not on shockwaves or pulse walls.
- **Slash trail:** a ribbon between the middle and tip of the blade during the active part of each swing (cyan;
  orange for heavy). Drawn with `draw_primitive` (a first version with `draw_polygon` crashed the engine on
  zero-area slivers when the blade barely moved).
- **Test harness fix (combat suite):** after the "careless" bot dies, the scene reloads 1.3 s later; the "careful"
  bot used to start its fight without waiting, so whether it really fought depended on timing. With the new hit
  timings it grabbed the old scene's boss (and "won" in 0 s), then touched the freed touch-controls node and crashed.
  The test now waits for the reload and re-fetches the controls; the careful bot really fights (wins in ~25-29 s).

## Step 4: living backgrounds
- **Parallax by cropping the existing paintings (no new art, +0 MB):** each background is drawn twice: the whole
  painting far away (moves 10% against the camera, as before) and its street-level band (34%..72% of its height)
  as a nearer layer, drawn a little larger and moving 22% against the camera, with a soft top edge. The rain /
  embers / glints in front make the third layer. In screenshots the band edge doesn't show; the near band reads as
  closer. True separate layers would look better - the ChatGPT prompts for them are in MORNING.md.
- **Lights in the paintings come alive:** `tools/find_glows.py` finds the bright neon / fire spots in each painting
  (12 per image, `assets/art/backgrounds/glows.json`, 6.6 KB); the game adds a soft additive glow on each: neon
  signs flicker, drop out for a moment every ~8 s, every 4th one buzzes; fire / furnace / clock-face glows pulse slowly.
- **Neon Slums:** rain (existing, outdoor rooms) + **puddle glints**: short cyan / magenta / white reflections flashing
  on the wet floor tops in outdoor rooms, at most 16 at once.
- **Foundry:** **embers** rising and swaying in front of everything (additive), **steam** puffs rising behind the room
  from 4 vents along the back wall, and the **pulsing furnace glow** from the glow finder.
- All atmosphere is computed from time inside the camera view: no particle nodes, fixed caps, nothing to pool.
- **Perf:** first build measured 58.9-59.8 fps in Foundry rooms at 4x CPU (other rooms 60.0). Within noise, but per
  the budget rule I cut intensity, not the feature: embers 34 -> 26, steam puffs 4 -> 3 per vent.

## Step 5: props, traps and HUD move
- **Trap telegraph:** every trap that fires on a cycle (spikes, crusher, flame/laser jet, debris, turret, steam vent)
  reports how close it is to firing (`warn_k`), and one shared child node draws a red additive glow at its danger
  spot that swells and pulses faster until it fires. Their own warning tints stay. Saws, conveyors and cranes are
  always dangerous (no firing moment), so no pre-fire pulse.
- **Caches:** soft glow underneath and a small hop every 2.4 s (with a landing squash). **Charge orbs** now bob and
  glow (cells, Grid Keys and weapon pickups already bobbed).
- **Exits: found a latent bug** - the room art is drawn once, so the "pulsing" exit frame never actually moved. A
  small additive layer now redraws only the exits each frame: a breathing cyan glow and a light sweeping up the frame.
- **HUD:** HP bar shakes (and flashes red) for 0.35 s when you take damage; the cell count pops bigger and gold for
  0.3 s on a gain; the charge bar gets a breathing cyan halo and brighter fill while charge is full.
- **Perf (final build, 4x CPU, real GPU):** 59.5-60.1 fps in 8 rooms. One run showed 48-52 fps in Hoist Well /
  Tool Crib; two reruns of both (with a Riveter fighting the player) gave 59.5-60.1, so it was a one-off - logged
  here, not hidden. `tools/perf.mjs` now prints the player's HP and room so a death/reload mid-measure is visible.

# Pass 6a (2026-12-01): bigger view, control choice, cinematic camera, destructible rooms

## Step 1: zoom
- Zoom 2.2 -> 2.75: Borrower ~200/780 px = 1/3.9 of the iPhone screen height (target 1/4).
- Look-ahead 150 -> 120 px, run lead 60 -> 50, vertical offset -85 -> -70 (view is 708x327 world px on iPhone).
- Visibility test at 2.75: all 599 items + 24 time puzzles pass on iPhone and 16:9; no new per-room override needed (Shaft keeps 1.92).
- Combat test's zoom check now reads camera_tuning.tres instead of a hard-coded number.

## Step 2: control choice
- First launch (no scheme saved, normal start) opens a CHOOSE YOUR CONTROLS panel: 2 cards with a 3 s looping preview each; MAP -> CONTROLS reopens it.
- Debug/test URLs (`?room=`, `?gallery=`) skip the picker; `?controls=standard|custom` presets it. Headless tests default to custom.
- Standard: floating joystick (left half) + ATTACK (tap light, hold 0.3 s heavy), HEAVY, JUMP, ROLL (joystick down = down-dodge), GUN, FLASK (in runs); interact stays top-centre.
- Standard buttons r 74-92 px (64-80 pt), >= 20 px apart; right-side touches off the buttons only start time drags (no stray attacks).
- Custom audit (code): joystick = whole left half; GUN r92 (80 pt), FLASK/MAP r74 (64 pt), INTERACT r84; time-target radius 85 px.
- Custom audit missed inputs: 30-55 px quick flicks were neither tap nor swipe; swipes slower than 0.35 s were dropped; jump needed the attack thumb.
- Custom fix 1: any release beyond 30 px within 0.7 s = swipe (no dead zone).
- Custom fix 2: swipes >= 110 px count up to 0.7 s.
- Custom fix 3: flicking the joystick up (> 70% of its radius) jumps; re-arms when it comes back down.
- Layout editor (both schemes): drag buttons (saved per scheme as screen fractions), SIZE 100/115/130% (never below 64 pt), OPACITY 30/55/80/100%, RESET LAYOUT. Resizing is global, not per button.
- Touch test now 26 checks: picker on first launch, custom gestures, standard joystick + ATTACK/JUMP/ROLL/GUN, picker again on a fresh save.

## Step 3: cinematic camera
- Kill punch-in: +10% zoom in-and-out over 0.3 s (real time, runs through hit-stop).
- Finisher slow-mo: 0.4 s real at 30% game speed on the last enemy in the room, any elite, any boss.
- "Never hide an attack": skip punch-in (and slow-mo) while another enemy holds an attack slot (= winding up / attacking).
- Roll: 2.5 deg (cap 3) away from the hit on heavy hits dealt (heavy or >= 25 dmg) and taken (>= 18 dmg); decays in 0.35 s.
- REDUCE SHAKE halves the roll; new MAP button REDUCE CAMERA (saved) turns off punch-in, roll and slow-mo.
- Feel test death-burst check now waits in real time (the last-enemy kill plays in slow motion by design).

## Step 4: destructible rooms
- Scenery breakables (crate, pipe, hanging neon sign, glass pane, cracked wall panel) have NO collision, so they can never block a route.
- Placement: 2-7 per room, deterministic per room id, on floor tops, >= 190 px from sockets/doors, >= 140 px from every prop (caches, keys, key doors, vendors, traps, pickups...).
- None in the Safehouse or boss arenas. 1 hit breaks them (wall panels 2); explosions smash everything in their radius.
- Floor tiles: 100 px pieces of raised platforms, planned offline (`tools/plan_breakables.gd` -> `assets/breakables.json`). Kept only if:
  - there is floor below (a drop, never a death);
  - they are >= 200 px from sockets;
  - the platform holds no prop;
  - every generator-usable entrance->exit pair stays reachable with ALL the room's tiles gone.
- Result: 3 tiles in 2 Foundry rooms (most rooms have no wide raised platforms). A first plan put one on the Shaft vault ledge (between cache and key door): the prop-platform rule was added for that.
- Broken stays broken for the run (RunProps used-keys); a revisit shows settled rubble. Debris: <= 8 pieces per object, <= 48 in flight (hard cap); landed pieces are just drawn.
- Smashing scenery gives light feedback (20 ms stop, small shake) and never triggers weapon mods (no charge farming).
- View suite (now 9 checks): breaks all 741 breakables over every room entrance; every usable exit stays reachable; none overlaps an exit/key/cache/key door; debris peak 48.
- Perf (4x CPU): 57.7-60.1 fps; one run showed Hoist Well at 49.7, 3 reruns 59.8-60.0 (same intermittent dip as Pass 5).
