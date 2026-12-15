# HANDOFF — Milestone 1: Combat Core (for Antigravity)

You are the lead programmer on BORROWED SECONDS 3D, a Godot 4.7 GDScript project in this folder. Work alone, no questions unless blocked. Before writing code read: `AGENTS.md`, `docs/GDD.md` (Player verbs, Style meter, Enemies → Clocker), `docs/TECH_SPEC.md`, `docs/DECISIONS.md` (renderer + enemy cap).

## Build (branch `m1-combat`)
1. **Player:** CharacterBody3D + node state machine (idle, run, jump, fall, attack, dodge, hitstun, dead). Uses the Quaternius mannequin + UAL animations.
2. **Camera:** spec in TECH_SPEC. Lock-on toggle + soft auto-target.
3. **Chrono Blade:** ground string, rush string, heavy, launcher (+ hold to follow), stinger, air string, helm breaker. All as MoveData resources.
4. **Tick pistol:** hitscan, small damage, extends juggle.
5. **Dodge** with i-frames + cancel. **Perfect dodge** triggers 1 s world slow-mo via `TimeDebt.world_scale` (debt refund stubbed — M2).
6. **Juice:** hit-stop, camera shake, hit sparks, white damage flash, hit sounds (CC0 placeholders).
7. **Style meter:** D→SSS with variety rule + HUD.
8. **Clocker enemy:** telegraphs, attack tokens (EnemyDirector), hitstun, launch, juggle, knockdown, death.
9. **Test arena:** `levels/test/arena_m1.tscn`: doors lock, 3 waves (3, 5, 8 Clockers; never above the enemy cap), doors open.
10. **Touch UI:** floating joystick left, right-half camera drag, buttons Attack / Jump / Dodge / Gun / Lock / Borrow (greyed out) / Heal (greyed out). Swipe gestures on Attack (up = launcher, forward = stinger, down in air = helm breaker). Buttons are big (≥ 12 mm) and semi-transparent. Auto-Style assist toggle in a pause menu.
11. **Health, death, restart** from the pause menu.
12. Keyboard + gamepad must also work (input map already exists).

## Acceptance (all must be true, with evidence in docs/PROGRESS.md)
- [ ] `tools/run_tests.sh` passes. New unit tests: StyleMeter variety rule, MoveData cancel windows.
- [ ] `tools/build_apk.sh` builds. `tools/phone_perf.sh` shows ≥ 30 fps avg during wave 3.
- [ ] Every move listed above can be done on touch AND gamepad.
- [ ] A launched Clocker can be kept airborne with air string + Tick for ≥ 3 s.
- [ ] Never more than 2 Clockers attack at once.
- [ ] Style meter reaches SSS only with varied moves; spamming one move stays ≤ B.

## Out of scope (do NOT build)
Time debt economy, Overclock, healing, other enemies, missions, hub, shop, saving, final art, music.

## When done
Write a plain-words summary at the bottom of `docs/PROGRESS.md`: what runs, what's rough, the 3 things Rahul should test. Then stop.
