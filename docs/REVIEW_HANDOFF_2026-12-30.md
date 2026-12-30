# BORROWED SECONDS 3D: review handoff, 30 Dec 2026 (for ChatGPT review)

1. Branch/base: origin `dot/borrowed-seconds-3d-review-2026-12-28` @ e9816b4 (contains draft3-cloud 313445d; V6+V7 art already integrated). Changes are a local patch, not pushed.
2. State: NOT release-ready. Strict suite FAILED. No APK. No phone or human test.
3. Done: baseline; V7 located in the branch (not byte-compared with the Drive zip); Heavy wind-up pose.
4. Changed: player/states/attack_state.gd; tests/sim/sim_heavy_windup.{gd,tscn}; this note.
5. Decision: pose only, reusing the Heavy clip's opening frame. Damage, timing, cancels unchanged.
6. Before/after: held Attack showed only a chest-clock glow; now the pose also holds about 0.15 s. The pose has a raised knee and reads like a hop: needs a human eye.
7. Tests on e9816b4 (before the change): scene loads and unit tests pass. Fail: sim_bailiff, sim_foes (SIM PASS but engine objects left at exit), sim_missions (SIM PASS but "material is null" errors), camera meter. After the change: heavy_windup, combat, combat_refresh, input_timing, fluid, debtor, abuse, awkward, mission, missions report SIM PASS (result lines only for the last five). Full suite not rerun.
8. Unresolved:
 - Camera meter: hidden 4.1% (limit 2), arm pulled in 22.9% (limit 12). 313445d: 1.2% / 2.4%. Most of the rise is while the bot idles about 45 s at x 2.5-3.6, z -58.4 (alley 2), with a Pinger out past z -65. Inference: bot waits for an unreachable enemy, and the raised camera sits behind an awning with no camera collision. Not proven; not fixed. Threshold untouched.
 - Draw calls: max 159 with 6 enemies (target 80). Software OpenGL fallback, not the phone renderer, so indicative only. FPS from this machine is meaningless.
 - Bailiff/foes leftovers: freeing the arena before quit did not help (reverted).
9. Duet work order BS3D-WO-ANIM-01: Dex Heavy anticipation. Source: clip U2_Sword_Regular_C. Defect: no grounded wind-up; frame at 0.41 s looks airborne (inference from one screenshot). Want: 0.15-0.35 s grounded, weight-back, blade-drawn hold that flows into the existing hit at 0.66 s. Keep: skeleton, bone names, clip length and hit time, design. Accept: feet planted, no pop into the hit, readable from the default camera.
10. Performance: only the draw-call figure above.
11. Build: none. Android SDK host dl.google.com is blocked in this cloud session.
12. Next: fix the camera case (first confirm the awning), then draw calls, then APK on the laptop.

Scorecard (15 departments, /150): Not verified. No human or device play.
Not done from the directive: handbook chapters not read; movement, touch focus-loss, bosses, missions, saves, audio not reviewed.
