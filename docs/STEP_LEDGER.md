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
- [ ] **S1** — Story file
- [ ] **S2** — Plan the hub pack (no game code)
- [ ] **H1 … Hn** — Build the hub (steps written by S2)
- [ ] **A1** — Import Art Pack 4a (import only)
- [ ] **A2** — Rusher uses the new model
- [ ] **A3** — Winder uses the new model
- [ ] **A4** — Mara v2 in the hub
- [ ] **A5** — Memory vignettes (import only)
- [ ] **A6** — Import Art Pack 4b + Collector v2
- [ ] **A7** — Pawnbroker + Clock Tower arena (import only + measurement)
- [ ] **F1** — Full check
- [ ] **F2** — Report, then STOP
