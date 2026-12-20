# BORROWED SECONDS 3D — STEP LEDGER

Branch: `draft3` · Base: `origin/draft2` · Started: 2026-12-18
The ledger and git history are the only truth. Any agent can resume from here.

## Rules (5 lines)
1. Do ONLY the current step. Extra ideas go to `docs/BACKLOG.md`.
2. Keep each step small (~300 changed lines); split bigger steps into sub-steps (S5a, S5b…) in the ledger first.
3. Use Godot 4.7 APIs already in this repo. Run `tools/run_tests.sh` headless after every change; it must pass.
4. Pass → tick the step `[x]`, add one evidence line, then `git add -A && git commit -m "draft3 <step id>: <title>" && git push origin draft3`.
5. Fail → fix (max 2 tries). Still failing → mark `[BLOCKED]` with the exact error, what you tried and next idea; commit, push, STOP. Never force-push, never delete branches, never touch `main` or `draft2`, never edit `.blend` files, never use `Engine.time_scale`.

## Pack locations
- `/home/rahul/bs3d_packs/draft3/` — unpacked from `~/Downloads/bs3d_draft3_pack.zip` (added 18 Dec 09:20: `draft3_hub_claudecode.md`, art/hub, art/npc_*, reference/, screens/, docs/PLAYTEST_2.md, tools/camera_check/).
- `/home/rahul/bs3d_packs/art4a/` — unpacked from `~/Downloads/bs3d_artpack4a.zip`.
- `/home/rahul/bs3d_packs/art4b/` — unpacked from `~/Downloads/bs3d_artpack4b.zip`.

## Steps
- [x] **S0** — Set up the ledger and the packs (no game code)
  - Found and unpacked: `bs3d_artpack4a.zip` → `~/bs3d_packs/art4a/`, `bs3d_artpack4b.zip` → `~/bs3d_packs/art4b/`.
  - Missing: `bs3d_draft3_pack.zip` (searched `~` and `/`, max depth 4; not in `~/Downloads/`, not anywhere on the laptop). `~/bs3d_packs/draft3/` is empty.
  - Tried: `find ~ -name 'bs3d_draft3_pack.zip' -o -name 'bs3d_artpack4*.zip'`, `find / -iname '*draft3*'`, `find ~ -iname '*bs3d*'`. Only old `bs3d_draft2_pack*.zip` and the two art packs exist.
  - Resolved 18 Dec: Rahul put `bs3d_draft3_pack.zip` in `~/Downloads/`; unpacked to `~/bs3d_packs/draft3/`.
  - Baseline (branch draft3 = origin/draft2):
    - `tools/run_tests.sh` → `ALL TESTS PASSED` (camera meter: `OCC FINAL occluded=0.2% arm_pulled_in=5.5% frames=8971`).
    - Bot playtest Mission 1 (`tools/playtest_bot/run_bots.sh`):
      - mid seed 7: clear True, time 414.7 s, deaths 5, best S, rank B, chips 731
      - mid seed 31: clear True, time 298.2 s, deaths 2, best S, rank A, chips 796
      - mid seed 53: clear True, time 263.6 s, deaths 1, best S, rank B, chips 704
      - good seed 11: clear True, time 217.2 s, deaths 0, best S, rank S, chips 920
      - casual seed 5: clear True, time 348.4 s, deaths 4, best A, rank B, chips 762
      - Clear rate 5/5.
- [x] **S1** — Story file
  - Evidence: `docs/STORY.md` (story bible verbatim), `docs/DECISIONS.md` +2 dated entries (2026-12-18). No game code.
- [x] **S2** — Plan the hub pack (no game code)
  - Source: `~/bs3d_packs/draft3/draft3_hub_claudecode.md`. Rules applied: branch = `draft3` (not `draft2`/`draft3-hub`); no push/merge/main instructions followed; **Mara hologram v1 is skipped** — step A4 places Mara v2 in the hub instead (with the hologram shader, idle/bob/facing, and state from debt). H12 keeps only her story lines + typewriter. Pack paths remapped to `~/bs3d_packs/draft3/`.
- [x] **H1** — Effects pool: pool `combat/hit_spark.gd` (shared materials, ~12 reused emitters), `pop_text.gd`, `orb.gd`, `slash_trail.gd`, `floor_mark.gd`, `sfx.gd` if they create resources per use. Gate: twin `tools/fps_arena3.tscn` FPS_N=6 max draws ≤ 80 in all 3 arenas.
  - Done: `hit_spark.gd` (12 pooled emitters/parent, shared mesh/process/material caches), `pop_text.gd` (8 pooled Label3D/parent), `sfx.gd` (8 pooled players/parent), `orb.gd` + `slash_trail.gd` (shared mesh/materials). `floor_mark.gd` unchanged (Mobile ignores `GeometryInstance3D.transparency`, so per-mark alpha needs its own material). `tools/run_tests.sh` → `ALL TESTS PASSED` (camera meter `OCC FINAL occluded=0.1% arm_pulled_in=11.1%`).
  - Gate FAILED: twin rebuilt from draft3 + H1 files, `FPS_N=6`: before (draft2 twin) max draws 101/103/110; after 102/102/109 (arena 1/2/3). Gate is ≤ 80.
  - Tried: (1) pooled the effects and shared materials/meshes; (2) broke down the peak with a temp twin script: peak frames show `sparks=0, marks<=2, orbs<=3, labels=0`; with `FPS_N=0` the twin draws 89/82/47 (HUD alone = 17 draws; hidden HUD = 72/65/30); the 6 enemy meshes add ~27 surfaces in Arena 3. `max_lights_per_object=2` and glow-off changed nothing.
  - Root cause: the 80-draw ceiling is missed by the base scene (level gates/zones + enemy meshes + HUD), not by effects, so the effects pool cannot reach it.
  - Next idea: Rahul decides — (a) accept H1 with tests passing (allocation/stutter fix done) and continue H2, or (b) merge gate/zone surfaces in the twin and enemy materials, plus H2 HUD consolidation, then re-measure the ≤ 80 gate. Noted in `docs/BACKLOG.md`.
  - Resolved 18 Dec: Rahul chose (a) — accept the pool (tests pass) and continue at H2. Gate stays open for the overall draw-call budget (twin measurement in H17/H18).
- [x] **H2** — HUD never overlaps: top-left VBox stack (HP → Seconds/Debt → power-ups → objective → wave); one banner at a time (queue, max 2 waiting); pop text ≤ 40 px, max 3 alive; subtitles/banners hidden while pause/shop/rank open. Gate: stress screenshot + sim prints `HUD OVERLAP none`.
  - Evidence: `ui/hud/hud.gd` (objective moved before wave in the top-left VBox; style rank letter/bar/points in one VBox so they no longer touch; banner moved to y=150 and queued max 2; `push_modal`/`pop_modal` group `hud`, rank screen also hides subtitle + banner; `debug_stress`), `combat/pop_text.gd` (max 3 alive, pixel_size fitted to ≤40 px via camera unproject), `ui/shop/shop.gd` + `ui/pause/pause_menu.gd` (push/pop modal). New `tests/sim/sim_hud.tscn` → `SIM PASS`, prints `HUD OVERLAP none` (19 checks). Stress screenshot `docs/screens/draft3/hud_stress.png` (viewed: no overlaps). `tools/run_tests.sh` → `ALL TESTS PASSED` (camera meter `OCC FINAL occluded=0.0% arm_pulled_in=11.1%`).
- [x] **H3** — Import hub art: `bs3d_level_hub.glb`, `hub_display_placeholder.png`, `bs3d_npc_mara/ito/citizen_a/citizen_b.glb`, `hologram.gdshader`, screens to `docs/screens/draft3_ref/`, licenses. Gate: headless load OK.
  - Evidence: `assets/models/{hub,npc_mara,npc_ito,npc_citizen_a,npc_citizen_b}/` (glb + stats + placeholder png + hub textures extracted on import), `shaders/hologram.gdshader`, `docs/screens/draft3_ref/` (11 png), rows added to `assets/third_party/LICENSES.md`. Headless load check → `HUB IMPORT PASS` (hub meshes=5, npcs 1 each, placeholder/shader load, ref png 1280x720). `tools/run_tests.sh` → `ALL TESTS PASSED` (`OCC FINAL occluded=0.3% arm_pulled_in=5.3%`).
- [x] **H4** — `levels/hub/hub.tscn`: level glb, shared WorldEnvironment (.tres used by mission_01 + hub), OmniLight3D at each `light_*` marker (colour from name, energy ~2.5, range ~11, no shadows), rain sheets, Player at `spawn_player`, CameraRig + level layers/fade. No enemies/drain/lock-on/Overclock/Tick in hub.
  - Evidence: `data/night_env.tres` (Environment+Sky moved out of mission_01.tscn; both scenes use it), `camera/rain_sheets.tscn`, `levels/hub/hub.tscn` + `hub.gd` (7 OmniLight3D from `light_*`, energy 2.5 / range 11 / no shadows; player at `spawn_player` on floor; CameraRig target + layers/fade), `player/player.gd` `hub_mode` gates borrow/heal/gun/lock_on/`_poll_moves`. Temp headless check: `HUB CHECK PASS` (lights=7, on_floor=true, overclock=false debt=0 shots=0 lock=null heal_t=-1, movement works). `tools/run_tests.sh` → `ALL TESTS PASSED` (`OCC FINAL occluded=0.4% arm_pulled_in=7.3%`).
- [x] **H5** — Hub flow: game start → hub; `mission_01_entry` → "FIRST LOAN" title card → mission_01; clear → rank screen "Return to the Night Market" (+ keep R replay), remove rank-screen shop button; pause menu gets "Return to the Night Market" → hub at `spawn_player_from_mission`; F2/training door → training arena.
  - Evidence: `project.godot` main scene → `res://levels/hub/hub.tscn`; `levels/hub/hub.gd` (spawns at `spawn_player`, or `spawn_player_from_mission` when root meta `hub_spawn = from_mission`; `mission_01_entry` box → fade-in "FIRST LOAN" card (0.35 s + 1.1 s hold) → `mission_01.tscn`; `training_door` radius 1.6 m and F2 → `arena_m1.tscn`); `levels/missions/mission_controller.gd` (rank screen button "Return to the Night Market" → hub from mission; R replay kept; T key + shop button removed); `ui/hud/hud.gd` (`add_clear_button`, clear panel VBox, `add_shop_button`/`shop_button` removed); `ui/pause/pause_menu.gd` ("Return to the Night Market" button → hub from mission). Temp headless flow check → `FLOW PASS` (16 checks: hub start, spawn, card, mission load, rank screen, no shop button, R replay, return spawn (0,0,12), pause return, F2, training door). `tools/run_tests.sh` → `ALL TESTS PASSED` (`OCC FINAL occluded=0.3% arm_pulled_in=6.9%`).
- [x] **H6** — Interact action: `interact` (E in hub only, pad Y, touch context button only while prompt shows); prompt "E  Pawn & Seconds" floats over target within 1.8 m and facing.
  - Evidence: `project.godot` `interact` action (E physical 69 + pad Y / button 3); `levels/hub/hub.gd` interact system (`add_interact`, `interact_targets` from `shop_counter`/`board_interact`/`overtime_interact`/`npc_mara`/`npc_ito`, Label3D prompt "E  <name>" billboard/no-depth at target + height, 1.8 m range + 70° facing arc via `player.facing`, `interacted(id)` signal on interact, `_unhandled_input` action `interact`); `ui/touch/touch_context_button.gd` (`TouchContextButton`, visible only while a prompt shows on a touchscreen or with test flag). Temp headless check → `H6 PASS` (16 checks: E/pad Y mapping, prompt text/position, touch button show/hide, interact event, touch press, range, facing, no interact without prompt, borrow does not Overclock in hub). `tools/run_tests.sh` → `ALL TESTS PASSED` (`OCC FINAL occluded=0.3% arm_pulled_in=6.9%`).
- [x] **H7** — Save keys: `missions_cleared`, `best_rank[m]`, `best_time[m]`, `overtime_unlocked`, `talked_*` flags (Chips exists); never wipe on update.
  - Evidence: `data/shop/save_model.gd` (`missions_cleared`, `best_rank`, `best_time`, `overtime_unlocked`, `talked_flags`, `record_clear`, `best_rank_of`, `best_time_of`, `talked`, `mark_talked`; `from_dict` keeps old saves and unknown future keys `_extra`); `levels/missions/mission_controller.gd` (`MISSION_ID = "1"`, `record_clear` on clear before `Save.write`). New `tests/unit/test_save.gd` → `unit save ok` (fresh save, first/better/worse/faster clears, talked flag, JSON round trip, old save keeps Chips/levels/moves/items + default new keys, unknown keys kept). `tools/run_tests.sh` → `ALL TESTS PASSED` (`OCC FINAL occluded=0.0% arm_pulled_in=10.1%`).
- [x] **H8** — Pawn & Seconds shop at `shop_counter`: existing shop UI (Attributes/Moves/Consumables); clerk NPC (`npc_citizen_b`, darker `_body` tint) at `shop_clerk`, idle, faces player when shop opens.
  - Evidence: new `levels/hub/hub_npc.gd` (`HubNpc`: loads a pack glb, `tint_body` on the `_body` surface, `face_point` (+Z forward), small code idle bob — pack glbs have no animation clips); `levels/hub/hub.gd` (`_spawn_clerk` citizen_b at `shop_clerk` with darker body tint `(0.58, 0.56, 0.64)`, `_on_interacted(&"shop")` → `_open_shop` pauses the tree, opens existing `Shop` UI (Attributes/Moves/Consumables), clerk turns to the player, close unpauses). Temp headless check → `H8 PASS` (16 checks: clerk position, darker surface, idle bob, prompt, shop opens/pauses, 3 tabs, clerk faces player dot 1.000, Moves list, close resumes, prompt returns). `tools/run_tests.sh` → `ALL TESTS PASSED` (`OCC FINAL occluded=0.3% arm_pulled_in=6.9%`).
- [x] **H9** — Mission board at `board_interact`: 5 cards (1 FIRST LOAN playable; 2–4 locked; 5 padlock + "next update"); Mission 1 → "Head out" sets objective "Go through the south arch" + floor arrow (no teleport); Label3D on `board_slot_1..5` shows number + best rank.
  - Evidence: new `ui/hub/mission_board.gd` (`MissionBoard`: 5 cards — 1 FIRST LOAN with best rank/time, 2 INTEREST RATES / 3 REPOSSESSION / 4 FORECLOSURE locked, 5 THE PAWNBROKER locked + next update; Head out enabled only after choosing Mission 1; Esc closes), `ui/hub/hub_ui.gd` (`HubUi` objective label, no combat HUD in the hub); `levels/hub/hub.gd` (`_open_board`, `_begin_ui`/`_end_ui` shared with shop, `_on_head_out` sets objective "Go through the south arch" + floor arrow, no teleport; `_make_board_labels` Label3D at `board_slot_1..5` with number + best rank; `_make_arrow`/`_update_arrow` amber arrow quad 2.2 m ahead pointing at `mission_01_entry`). Temp headless check → `H9 PASS` (30 checks: slot labels, prompt, board opens/pauses, 5 cards, locks, card 1 bests, Head out flow, objective label, no teleport, arrow on floor/position/direction, arrow follows player). `tools/run_tests.sh` → `ALL TESTS PASSED` (`OCC FINAL occluded=0.3% arm_pulled_in=6.9%`).
- [ ] **H10** — Overtime gate: closed (red strip) until `missions_cleared ≥ 1`, then rises once with a short camera beat + Mara line; interact panel "OVERTIME — endless floors, coming next update"; best-floor counter Label3D at `overtime_counter`.
- [ ] **H11** — Debt clock tower: SubViewport (256×384) Control with SECONDS / DEBT / CHIPS / best rank → albedo+emission of `hub_display` on `debt_display`; live; Debt > 0 → magenta flicker; style like placeholder png.
- [ ] **H12** — Mara story lines: `data/story/hub_story.tres` (PROVISIONAL, same format as mission_01_story.tres): first visit / before Mission 1 / after first clear / after a clear with Debt left / random tips (telegraphs, Overclock, shop). Typewriter subtitle, never blocks movement. **No v1 hologram model** (A4 adds Mara v2).
- [ ] **H13** — Ito at `npc_ito`: idle; interact → 2–3 lines; after first Mission 1 clear thanks + one free Patch Kit once.
- [ ] **H14** — Crowd: `npc_citizen_a/b` at `npc_crowd_01..06`, idle variety (clip offsets/speeds, `_body` tint variety); two walk a short loop (Walk, 1.2 m/s, stop for player); nobody blocks shop/board/exit; NPCs not hittable; attack buttons do nothing.
- [ ] **H15** — `tests/sim/sim_hub.gd`: hub → board → pick Mission 1 → mission loads; force clear → hub at `spawn_player_from_mission`; shop opens; Overtime gate closed before / open after first clear; Mara line changes after clear. Added to `run_tests.sh`.
- [ ] **H16** — Camera scans: copy `tools/camera_check/camscan.*`; `SCAN=hub` every zone ≤ 2.0 %; Mission 1 unchanged; add both to `run_tests.sh`.
- [ ] **H17** — Speed measure: hub laptop Mobile avg FPS, 1 %-low, draw calls with all 10 NPCs; browser renderer gate ≤ 80 draw calls everywhere in hub.
- [ ] **H18** — Rebuild web twin (`tools/web/make_web_twin.sh`, hub starts first there too); re-measure twin fights after the effects pool; screenshots to `docs/screens/draft3/` (arrival, shop, board, Overtime locked+open, Mara talking, Ito, tower screen); clips 60 s + 20 s.
- [ ] **A1** — Import Art Pack 4a (import only)
- [ ] **A2** — Rusher uses the new model
- [ ] **A3** — Winder uses the new model
- [ ] **A4** — Mara v2 in the hub
- [ ] **A5** — Memory vignettes (import only)
- [ ] **A6** — Import Art Pack 4b + Collector v2
- [ ] **A7** — Pawnbroker + Clock Tower arena (import only + measurement)
- [ ] **F1** — Full check
- [ ] **F2** — Report, then STOP
