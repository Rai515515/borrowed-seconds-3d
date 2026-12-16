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
