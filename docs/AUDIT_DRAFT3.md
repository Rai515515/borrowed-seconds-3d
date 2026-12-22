# AUDIT — Draft 3 (hand-play review, 21 Dec 2026)

Method: no game code changed. Two review tools (`tools/review/capture_bot.tscn`, `tools/review/capture_hub.tscn`) run the real game in a window at **phone landscape 1600x720 (20:9)** and save screenshots from the real gameplay camera to `build/review/before/` (local only; `build/` is git-ignored). The bot played Mission 1 start to rank screen (clear, 276 s, 1 death). The hub was walked by teleporting the player to each spot and letting the normal camera settle.
Shots are named in each row. Ranking = what a player sees first. P1 broken, P2 missing/half-made, P3 looks wrong.

## P1 — broken

| ID | Problem | Evidence | Cause |
|---|---|---|---|
| A-01 | **There are no on-screen touch controls.** No stick, no attack/dodge/jump buttons. On the phone the APK shows the level and nothing can be pressed (only the hub's context button exists). | `grep` for TouchScreenButton / joystick finds none; `docs/PROGRESS.md` l.98 "No touch controls yet (M1c)"; `docs/SCOPE_PLAN.md` phase F "Phone" is later. Every shot has the keyboard help line instead. | Never built; the ledger (H1-A5) never lists it. Not a half-made thing, a whole missing feature, so it is **not** fixed in this pass (rule: no new features). Needs Rahul's yes. |
| A-02 | **Rank screen: the "Return to the Night Market" button is cut off at the bottom of the screen** at phone shape, and "R replay" is a keyboard hint. A player on a phone cannot leave the mission. | `before/rank_screen.png` — button is half below the screen edge. | `hud.show_clear` builds one tall text block + button in a panel that is not fitted to the screen height (text is 28 px, 10 lines). |
| A-03 | **Mara's three states are wrong and look the same.** Rule (STORY): steady at debt 0-4, flicker 5-9, silent at 10 (max debt = credit line = 10). The code does steady only at exactly 0, flicker 0-5, silent from 5. And flicker looks like steady (same bright cyan), silent starts too early. | `before/mara_debt{0,4,5,9,10}_*.png`: debt 0 and 4 identical bright cyan; 5, 9 and 10 identical grey. `levels/hub/hub_mara.gd` `state_for_debt`. | Thresholds `debt <= 0.01` and `credit_line*0.5` instead of `credit_line*0.5` and `credit_line`. Flicker only blinks one blend shape for 0.3-0.8 s, too subtle; the tint is the same as steady. |
| A-04 | **Every hub NPC stands in a T-pose** (arms straight out): the shopkeeper, Ito, the crowd. | `before/hub_arrival.png`, `hub_walk_noodle.png`, `hub_ito.png`, `hub_board_after.png`. | `levels/hub/hub_npc.gd` only bobs the model with code; pack glbs have no clips and nobody plays the shared `ual_library` Idle on them (Mara does). |

## P2 — missing or half-made

| ID | Problem | Evidence | Cause |
|---|---|---|---|
| A-05 | **Browser fights draw 95-109 calls, limit 80.** | `docs/STEP_LEDGER.md` H1/H18: 102/102/109 (arenas 1/2/3). Base scene with 0 enemies 89/82/47; HUD alone 17; 6 enemies add ~27. | Many small meshes/materials: gates, zones, enemy surfaces, HUD controls. Re-measured in Phase 2. |
| A-06 | **Keyboard help line is always on screen** ("WASD move Space jump...") — useless on a phone, cramped on a laptop, collides with the subtitle bar. | every Mission 1 shot. | `hud.gd` static label. |
| A-07 | **HUD overlap:** the HOLD bar starts on top of the HP and Seconds bars; the HP bar is wider in Arena 2 than elsewhere; the objective line sits under the banner ("ARENA CLEAR - GO" over the objective); the first banner and a subtitle share one line. | `before/fight_a2_*.png`, `windup_a2_0.png` (HOLD over HP), `alley_1.png`. | Fixed pixel positions in `hud.gd` and bar widths read from player stats. |
| A-08 | **"E Mara" / "E Overtime" prompts are huge** and cover the thing they label. | `before/mara_debt0_1.png`, `hub_overtime_locked.png`. | Label3D pixel size for the prompt is too big at phone size. |

## P3 — looks wrong

| ID | Problem | Evidence |
|---|---|---|
| A-09 | The Collector is a flat unlit pink/cyan silhouette (old model, A6 not done); it reads as a placeholder next to Rusher/Winder. | `boss_0.png`, `boss_windup_*.png` — art request. |
| A-10 | Pickups are big flat orange blocks (some larger than the player's torso) that look like missing-texture cubes. | `boss_0.png`, `debt_hud.png`, `fight_a1_1.png` (orange gems). |
| A-11 | Enemy health bars are a plain red rectangle floating over heads, no frame. | `windup_a2_0.png`, `windup_a1_0.png`. |
| A-12 | The Debtor is dark on a dark street; only the white hair and cyan trim read. Enemies/telegraph circles read well. | `windup_a1_0.png`, `fight_a2_1.png`. |
| A-13 | Bloom: lamps and window cubes blow out to white blobs and cover half the screen when the camera is close. | `fight_a1_1.png`. |
| A-14 | Camera sits behind benches/lamps: the Debtor's legs are hidden by a bench in the boss fight. | `boss_windup_0.png`. |
| A-15 | The shop floor patch (invisible wall + slab) looks natural from the camera: the stall front has an orange floor strip and the player stands at the counter without a visible gap. The invisible wall stays; nothing to replace unless the level glb gets a real floor (art request). | `hub_shop_front_near.png`, `hub_shop_front_side.png`. |
| A-16 | Hub is dark/purple-heavy with large flat shadow blobs, cyan fog patches near Mara. Mission 1 is a little bluer than the hub. | `hub_walk_centre.png`, `mara_*`. |

## Not found broken
Mission 1 plays start to clear without a stall (bot). Fights show a clear red telegraph glow plus a floor circle for big attacks. Shop, board and Overtime panels open and read at phone size. Overtime opens after a clear (`sim_hub`).

## Plan
Phase 2: A-03, A-04, A-02, A-05, A-06/A-07 (HUD), A-08. Phase 3: A-12, A-13, A-10, A-11, A-14, A-16. Not done here: A-01 (needs Rahul's yes), A-09 (art request).

## Status after the repair pass (21 Dec)
| ID | Result |
|---|---|
| A-01 touch controls | NOT DONE (a whole feature; needs Rahul's yes). Touch controls (T1, minimum layer: stick, camera drag, Attack/Dodge/Jump/Pause, Interact) added in a later step; phone feel not yet tested. Gun/Lock/Borrow/Heal/gestures wait for T2. Also an FPS counter was added to the Android debug build. |
| A-02 rank screen | FIXED, `tests/sim/sim_rank_fit` (was off-screen, now centred, button fully visible; fails on old layout). |
| A-03 Mara | FIXED, `tests/unit/test_mara_state` (steady 0-4, flicker 5-9, silent at max debt 10; looks: cyan / magenta blinking / dark grey frozen). |
| A-04 T-pose | FIXED (Idle / Walk clips from the shared library). |
| A-05 draw calls | NOT MET. Fights 96/102/108 (was 102/102/109 on record); hub 77 peak (limit 80, OK). Only the idle full-screen tint was cut; the rest is art (see ART_REQUESTS 2-3). |
| A-06 help line | FIXED on touch devices (hidden); stays on keyboard. |
| A-07 HUD overlap | FIXED (bars keep 320 px; banner lowered). |
| A-08 prompts | FIXED (smaller, Mara's higher). |
| A-09 Collector, A-10 pickups | Art requests. Pickups made ~25 % smaller. |
| A-11 enemy bar | FIXED (thin bar; the box came from the bar being stretched). |
| A-12 Debtor readability | Two tries. (1) calmer bloom: made the trim dimmer, reverted. (2) stronger rim + fill light + neon x1.6: small gain only. Real fix = lighter coat art. Logged, moved on. |
| A-13 bloom | Left as is (see A-12 try 1). |
| A-14, A-16 | Not changed (camera scans pass; lighting kept). |
| A-15 shop floor | Kept (looks natural from the camera). |
| A-17 (new) | Bot balance note: in Arena 2 ("hold the court") the casual bot died 4 times on the old commit and 8 times now; any tiny change shifts the bot's run, so this is chaos not a regression. Combat timing and AI were not touched. Worth a hand-play feel check. |

## Run-through 22 Dec 2026 (BATCH 2, U1)
Ran `tools/review/capture_hub.tscn` (29 hub shots) and the real-game camera bot through Mission 1 (`capture_bot.tscn`, seed 11, clear in 251 s, rank A) at 1600x720; looked at arrival, shop, board, Ito, noodle stall, tower view, mission start, Arena 1/2/3 fights, boss and rank screen.
- No crash, soft-lock, stuck input or missing scene. The whole route hub > board > Mission 1 > boss > rank screen ran.
- Known art issues still show: the old cyan Collector silhouette (A-09) and the big flat orange pickup cube (A-10).
- New visual nit: on the rank screen the in-game objective line and HP/Seconds bars stay visible behind the clear panel (top-left). Logged in BACKLOG.
- Pause menu still lists keyboard hints on touch devices (P1.5 fixes this).
- Hub interact prompt "E Ito" sits over Ito's torso; readable, no change.
