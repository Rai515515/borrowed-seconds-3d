# DECISIONS (settled choices)

## 2026-12-15 — Owner decisions (final)
1. Platform: Android touch first, tested on Rahul's own phone. Gamepad + keyboard also mapped.
2. First big target: full Region 1 in 3D, built fun-first (docs/MILESTONES.md).
3. Keep the game's hook: time debt (borrow seconds) on top of DMC-style combat.
4. Structure: DMC-style missions + endless wave mode "Overtime".
5. Art comes last. Gameplay first, free CC0 placeholder models.

## 2026-12-15 — D-PROVISIONAL-01 — Renderer and enemy cap (provisional, phone not tested)
- Renderer: Mobile (Godot default for Android 3D).
- Max enemies on screen at once: 8.
- Reason: Android phone not available on 2026-12-15; laptop run (45–49 FPS, not representative) only proves the perf scene works.
- Re-test: run tools/phone_perf.sh 300 on the phone at the first chance. If FPS < 30 with Mobile, switch to Compatibility renderer. If FPS ≥ 30 at 8 enemies, try raising the cap.
- Owner of the re-test: Antigravity (not Claude Code).

## 2026-12-15 — D-02 — Studio change: Claude Code is the only coder for now (Rahul's call)
Antigravity, Codex and other AIs are not used until Rahul says otherwise. Handoffs from the Duet channel are written for Claude Code. M1 is split into M1a (player + blade + dummy), M1b (Clocker, waves, Tick, style meter), M1c (touch UI, pause, APK).

## 2026-12-15 — D-03 — MoveData has 4 extra fields (M1a)
TECH_SPEC lists 13 MoveData fields; they are all there unchanged. Four optional fields were added (default = no effect) because the moves need them and no animation root motion is used: `lunge_speed` (stinger dash), `dive_speed` (helm breaker), `air_gravity_scale` (air string low gravity), `follow_jump_speed` (launcher hold-to-follow). Strings are stored as one MoveData per hit (ground_1..4, rush_3, air_1..3) linked by `cancels_into`.

## 2026-12-15 — D-04 — Playable draft first (Rahul's call)
M1b (Clocker, waves, Tick, style meter, health bar) is built together with an early art pass (The Debtor v2, Clocker, Night Market kit) and Mission 1 as a draft level, before the touch UI (M1c). Mission framework is a draft; M3 will harden it.

## 2026-12-15 — D-05 — Navigation cell size (draft, small)
`project.godot` got `[navigation] 3d/default_cell_size=0.2, default_cell_height=0.1` so the Mission 1 navmesh can use agent radius 0.4 and max climb 0.3 exactly (the defaults round them up and warn). Navigation only; no renderer/physics change. Mission 1 bakes its navmesh at load (about 25 ms on the laptop).

## Draft 2 tuning (Phase 8, data only, PROVISIONAL)
- Repeated move style value 0.3 -> 0.15, so mashing still stays <= B with the slower decay.
- Enemy and Collector damage down about 25 % from the spec numbers; Chips: Clocker 7, Rusher 6, Winder 10, Bailiff 22, Pinger 9, Courier 100, Collector 150.

## 2026-12-16 — D-06 — Art v3 and night look
New level, hero and enemy models; night environment with 6 reflection probes, 8 neon lights, rain, hero rim light; zone streaming (current zone +-1). Renderer stays Mobile. Old models kept in assets/models/_old_v1/.

## 2026-12-16 — D-07 — Story text is PROVISIONAL
All lines live in data/story/mission_01_story.tres. Rahul decides the story later.

## 2026-12-16 — D-08 — Checkpoints
Death restarts the current wave; the hold arena restarts its timer; dying to the Collector restarts the boss fight at full HP with 5 Seconds.

## 2026-12-16 — D-09 — Enemy roster and the Collector
Clocker, Rusher, Winder, Riot Bailiff, Pinger, Courier, and the 3-phase Collector (all extend Clocker).

## 2026-12-16 — D-10 — Progression and shop (PROVISIONAL numbers)
Chips, 5 attributes, 5 moves, 3 consumables, saved to user://save.json. Headless runs never write it. The training arena opens the shop with B.

## 2026-12-16 — D-11 — Web twin
Built by tools/web/make_web_twin.sh from draft2 into the twin's branch web-twin-draft2: Compatibility renderer, 3D scale 0.7, no MSAA, 4 lights per object, physics interpolation; levels/missions/web_quality.gd turns off probes and point-light shadows, fades lights at 22 m, halves sparks, caps 6 enemies / 6 orbs, warms shaders. Glow stays on (no measurable cost).

## 2026-12-16 — D-12 — Changes found while testing
Heavy (hold J) did not trigger in Draft 1 or 2; fixed. The camera now tilts up to see over crates and stalls.

## 2026-12-18 — Story = The Last Hour (replaces D-07 provisional)
The full story bible is in `docs/STORY.md`. Story text still lives in `data/story/*.tres`.

## 2026-12-18 — Coding agents rotate (Freebuff first, then others); work is resumable via docs/STEP_LEDGER.md, one commit per step
Every step is small, tested, committed and pushed to `draft3`. The ledger and git history are the only truth.

## 2026-12-22 — Realistic human-scale stat values (Rahul's ask, U3)
Scale: 100 HP = healthy adult. Player sword: light 12-14, heavy 40, launcher 16, stinger 20, air 12-18, helm breaker 34, rush 30, second hand 28, round trip 22; Tick pistol 6 per round. Enemy HP: Clocker 100, Rusher 80, Winder 140, Pinger 50, Bailiff 260, Collector 1000. Bailiff shield (guard) 75; each Tick round strips 25 (still 3 rounds to break). Shop attributes: Vitality max HP 100/125/150/200; Edge sword damage +10/20/30 %; Reserve, Tick Mag and Credit Line unchanged (already human-scale). Enemy attack damage, timings and AI unchanged. Time-to-kill is about the same as before (verified with the bot, see the ledger).

## 2026-12-23 — Whole game in grey before the hand test (Rahul's call)
Missions 2-5 and Overtime are built now with stand-in shapes; Rahul tests the full game and feel changes are made everywhere at once. Combat numbers stay in shared data files so one change reaches every mission.

## 2026-12-23 — Ranks SS and SSS exist
The hidden Gift ending needs SS on all five missions, but grades stopped at S. SS from 90 points, SSS from 97. Longer missions get longer rank times (`time_par`).

## 2026-12-23 — Draft 4: 4 acts, 12 missions, 3 towns (Rahul's ask)
Rahul: a different main twist, either road (play very well OR borrow little) opens the best ending, nothing too sad, the hero is Dex, more acts, towns, stores, missions and enemies. New story in `docs/STORY.md`, plan in `docs/GAME_PLAN.md`. Mission file numbers and save keys did not change; the order the player sees is `Campaign.ORDER`. The game now starts at a title screen (`ui/title/title.tscn`).

## 2026-12-24 - Own typeface and UI look (Rahul's ask)
Typeface "Borrowed Time" (Text + Display), drawn by `tools/font/make_font.py`; nothing copied from another font. UI kit in `ui/theme/`: `Ui` (colours, helpers), `TicketBox` (shapes), `TicketRow` (menu lines). Project theme `ui/theme/game_theme.tres` holds the font, `Ui.install()` (called by Save) adds the boxes. Chakra Petch is no longer used; its files are still in `assets/fonts` (it never showed before: the setting stood in the wrong section of project.godot).

## 2026-12-24 - Own ratings instead of D..SSS (Rahul's ask)
Words live in `data/standing.gd`. Fight = Tempo: LATE, WAKING, TICKING, ON TIME, AHEAD, RACING, TIMELESS. Job = stamp: DEFAULTED, OVERDUE, PART PAID, PAID, PAID IN FULL, IN CREDIT, DEBT FREE. The letters stay inside the code and saves only, so old saves work and no numbers changed. The better ending still needs index 4 or more everywhere: PAID IN FULL.
UI effects kit in `ui/fx/`: Wipe (every scene change), ScreenFx (screen edge), Headline (falling letters), Stamp, SpeakerPhoto. Pictures in `assets/ui` are printed by `tools/ui_art/make_ui_art.py` from `tools/shot/shot_portraits.tscn` and `shot_jobs.tscn`; run again when new models arrive.

## 2026-12-25 - New story from Rahul's script (replaces "the Pawnbroker is you")
The Regent is Frank, father of Dexter and Mara; hidden until the last fight. One ending plus an earned extra scene. Borrowed seconds are Tower loans. Music: dark synth. Details in `docs/STORY.md`.
Kept although the script does not name them: the Foreman, Night Ferry as its own mission, side jobs, Overtime (already built and working).
Files keep old working names inside the code only: `enemies/pawnbroker/` = the Regent (class `Regent`), boss id `echo` = the Mirror Sentinel. Old ending scenes `ending_break`, `ending_pay`, `ending_gift` and `memory_m4` are unused, not deleted.
Echo stays on 57 bones: every clip it uses plays on it, and the 12 extra coat bones are not needed for a boss.
Music has no autoload: `core/music.gd` hangs one node on the root when first used.

## 2026-12-25 (evening) - Rahul: music is really good; models look bad; wants real sounds; UI must not change
- Music stays as it is. UI look is frozen.
- Humans get rebuilt by Duet on a CC0 human base (Quaternius Universal Base Characters), one test first: `docs/ART_ORDER_BOOK_3.md`. The old 5,000-triangle limit was wrong for people seen in close-ups.
- Sounds: modelled in `tools/music/make_sounds.py`, nothing downloaded. `core/ambience.gd` hangs one node on the root when first used, like `core/music.gd` (no autoload).
- 4x edge smoothing is on (`anti_aliasing/quality/msaa_3d=2`). If a phone struggles, this is the first thing to turn down.
- The first 20 effects are kept in `tools/music/old_sfx/`, not in the game.
