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
