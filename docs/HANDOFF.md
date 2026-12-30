# HANDOFF — M0 state (written 2026-12-15, by Claude Code / Setup Engineer)

> UPDATE 2: the playable draft (Debtor, Clockers, Tick, style meter, HUD, Mission 1 with 3 arenas) is done on branch `m1b-draft` — see the end of docs/PROGRESS.md. Phone test still pending.
>
> UPDATE: M1a (player, Chrono Blade, dummy, test arena) is done on branch `m1-combat` — see the end of docs/PROGRESS.md. The notes below are still true; the phone test is still pending.

Plain summary: the studio is set up, the project builds and passes its tests, and a phone test build exists. **The one fact everything rests on (does the phone run it at ≥30 fps?) is still unknown** because Rahul's phone was not available. No game code exists yet (M1 not started).

## 1. Where things are
| Thing | Path |
|---|---|
| This project (git, branch `main`, 2 commits + this one) | `~/borrowed-seconds-3d` |
| 2D game (READ-ONLY, never touch/deploy) | `~/borrowed-seconds` (old design docs copied to `docs/legacy_2d/`, 21 files) |
| Phone test APK (arm64, debug, 30.9 MB) | `build/borrowed-seconds-3d-debug.apk` (gitignored) |
| Upload folder for the Duet channel | `~/bs3d_for_duet/` (`ual1.glb` + `BS3D_DOCS_BUNDLE.md`; rebuild the bundle after doc changes) |
| Godot | `godot` = 4.7.2.stable.arch_linux; export templates `~/.local/share/godot/export_templates/4.7.2.stable/` |
| JDK | `/home/rahul/dev/jdk17` (JDK 17; set in `~/.config/godot/editor_settings-4.7.tres`) |
| Android SDK | `~/Android/Sdk` (build-tools 36.0.0 + 36.1.0, android-35/36, NDK 28.2 + 29.0, cmake 3.22.1, platform-tools). `adb` is NOT on PATH: use `~/Android/Sdk/platform-tools/adb` |
| Debug keystore | `~/.local/share/godot/keystores/debug.keystore` (never commit) |

## 2. What was verified (with evidence)
- `tools/run_tests.sh` → `ALL TESTS PASSED` (loads `tests/perf/perf_arena.tscn` headless 120 frames + runs `tests/unit/test_time_debt.gd`).
- All 13 input actions exist, each with 2 events (keyboard + gamepad) — checked via `InputMap` headless.
- Perf scene runs on the laptop (Mobile renderer, Vega 7, 10 s/step, another Godot was running): n=4 avg 45, n=8 avg 47, n=12 avg 49, n=16 avg 48 fps. **Not representative of the phone.**
- `tools/build_apk.sh` produced a signed APK; `aapt` confirms package `org.borrowedseconds.threed`, versionName 0.0.1, minSdk 24.

## 3. What is NOT done / unknown
1. **Phone FPS test (Step 5 gate) — pending.** Needs: USB debugging on, phone plugged in, `adb devices` lists it. Then `tools/phone_perf.sh 300`. Log lines look like `PERF n=8 avg=.. low1=.. mem=..`, ending `PERF DONE`. PASS = avg ≥ 30 and low1 ≥ 24 at n=8. If FAIL on Mobile: set `renderer/rendering_method="gl_compatibility"` (and `.mobile` line) in `project.godot`, rebuild, repeat once. If fails on Compatibility at n=4: STOP and tell Rahul (he decides: new phone / PC-first / lower visuals). Don't choose for him.
2. Phone model / Android version / Vulkan support not recorded (`adb shell getprop ro.product.model`, `adb shell pm list features | grep -i vulkan`).
3. Godot MCP decision not written (Step 5.7). At the last check free RAM was ~700 MB with several Godot processes running → leaning "Godot MCP: NOT installed (RAM)" but measure with the editor open on the perf scene, per the original rule.
4. `phone_perf.sh` launches `org.borrowedseconds.threed/com.godot.game.GodotApp` — the activity name is assumed (Godot's default), **not yet verified on a device**. If `am start` fails, run `adb shell cmd package resolve-activity --brief org.borrowedseconds.threed`.
5. No private GitHub repo (Rahul asked to be asked first; recommended). Nothing pushed anywhere.
6. Unverified on a device: touch/gamepad button indices (gamepad mapped assuming Xbox layout: A=0 jump, B=1 dodge, X=2 attack, Y=3 gun, LB=9, Back/Start=6, LT axis 4 = borrow, RB(10) = lock_on, D-pad down (12) = heal). The GDD wants RB=lock, LB=weapon switch; indices follow Godot's SDL layout (LB=9, RB=10). Re-check with a real pad.

## 4. Provisional decisions (see docs/DECISIONS.md)
- Renderer **Mobile**, enemy cap **8** — `D-PROVISIONAL-01`, owner of the re-test: Antigravity.
- 5 owner decisions dated 2026-12-15 are at the top of DECISIONS.md.

## 5. Project layout (what exists)
- `project.godot`: Mobile renderer, Jolt, canvas_items stretch/expand, 1280×720, main scene = perf arena (**change when M1 adds the real arena**), 6 autoloads: Events, GameState, TimeDebt, StyleMeter, HitStop, Save (typed signal stubs with TODOs; `TimeDebt.world_scale` exists).
- `combat/`: HealthComponent (working: damage/died), HitboxComponent, HurtboxComponent (stubs).
- `tests/perf/`: `perf_arena.tscn` + `perf_arena.gd` builds everything in code (floor, 40 MultiMesh boxes, unshadowed sun, 1 player + 16 pre-spawned mannequins shown N at a time, 40-particle burst every 0.5 s); `perf_logger.gd` steps N = 4/8/12/16 for 60 s each (`-- --fast` = 10 s each; PERF line every 5 s; then `PERF DONE` and quit).
- `tools/`: `run_tests.sh`, `build_apk.sh`, `phone_perf.sh` (see above).
- `export_presets.cfg`: one preset "Android", arm64-v8a only, debug, `build/borrowed-seconds-3d-debug.apk`. Landscape is set via `display/window/handheld/orientation=0` in project.godot.
- Empty (`.gitkeep`) folders: player, enemies, camera, levels/{hub,missions,overtime}, ui/{touch,hud}, data/*. (`levels/test/` also exists, empty/untracked.)
- Rig asset: `assets/third_party/quaternius_ual/ual1.glb` = mannequin (`Rig/Skeleton3D/Mannequin`) + one `AnimationPlayer` with 46 clips, incl. Idle, Jog_Fwd, Walk, Sprint, Jump(_Start/_Land), Roll, Sword_Attack(_RM), Sword_Idle, Punch_Cross/Jab, Pistol_Aim_*/Shoot/Idle, Hit_Chest/Hit_Head, Death01. `quaternius_ual2/ual2.glb` has UAL2 clips; `mannequin_f.glb` is the female mannequin. All CC0, listed in `assets/third_party/LICENSES.md`.

## 6. Gotchas learned (save the next agent time)
- The UAL zips contain a `.blend`; headless import errors ("Blender path is invalid") on it. Fix used: `.gdignore` in the raw extracted folders; use the copied `ual1.glb`/`ual2.glb`/`mannequin_f.glb`. Do not delete the raw folders without Rahul's OK (rule), but they are committed (repo is ~30 MB because of them; consider removing from git history later with permission).
- A node's `_ready` runs after its children's. The logger had to `call_deferred` its first step because the arena builds enemies in its own `_ready`.
- Unit tests that `.new()` a Node must `.free()` it, or the runner's "resources still in use" line counts as a failure.
- `perf_arena.gd` sets `loop_mode` on the shared Animation resource — fine for the test, but real enemies should duplicate or set loops in the import settings.
- Don't run `godot --headless --import` while another Godot is on the same project; it can hang on RAM. Another unrelated Godot process (the 2D game's autotest) was running during setup — it was not mine, don't kill it.
- RAM is ~5.6 GB and often <1 GB free. Prefer headless; never editor + phone build + browser together.
- git author on the two commits is a placeholder email (`noreply@example.com`), name Rahul. Set a real identity if Rahul wants the history attributed.

## 7. Exact next steps
**Rahul (manual, ~2 min):** phone → Settings → About phone → tap Build number 7× → Developer options → USB debugging ON → plug in → tap Allow.
**Then Claude Code or Antigravity (the scripts are ready):**
1. `~/Android/Sdk/platform-tools/adb devices` (must list the phone) and record model / Android / Vulkan.
2. `tools/build_apk.sh` (only if code changed) → `tools/phone_perf.sh 300`.
3. Fill the FPS table in `docs/PROGRESS.md`; replace `D-PROVISIONAL-01` with a final decision (renderer, enemy cap = highest N that passed, phone model); write the Godot MCP line.
4. If PASS: Rahul sends PROGRESS + DECISIONS to the Duet channel and opens Antigravity with `docs/handoffs/M1_antigravity.md` (branch `m1-combat`).
5. Optional but recommended: create the PRIVATE GitHub repo `borrowed-seconds-3d` (`gh` is logged in as Rai515515) — ask Rahul first.

M1 can be started on the provisional decision (Mobile, cap 8) without the phone, but the M1 acceptance test (`phone_perf.sh` ≥ 30 fps in wave 3) still needs the phone.

## 2026-12-28 — Book 4 model integration (local candidate; no remote changes)

Base: draft3-cloud at 313445d. Replaced the 21 character GLBs with Book 4 v3 and added the Book 4 v2 hospital-hands GLB. All original character file names and skeleton bone names/counts were preserved. Mission 1's existing memory script now uses the hands mesh, and retains the capsule stand-in if the model fails to load. The UI theme, music, dialogue, combat and campaign files were not changed.

Cloud verification: exact Godot 4.7.2, headless title and memory-m1 scenes exited 0; all 19 level/performance scene-load checks and nine unit checks were reached without reported errors. Full automated gameplay suite is not yet certified; see the latest progress/test log. Do not call this a release build.

Visual check blocked: the cloud's local-only Xorg display failed to open its local listening sockets on two attempts. Stopped trying. All 22 GLBs did render successfully in Blender; these previews are unposed model renders and not gameplay screenshots. Next visual verification: on the laptop, run the existing Godot shot_talk/shot_portraits/shot_memory scenes using a real display (or xvfb-run if installed). Update the existing portrait images in the frozen UI style if needed, and inspect the memory hands in context. Keep the original music and theme. Then run tools/run_tests.sh and only proceed when it ends ALL TESTS PASSED. Do not push without Rahul's explicit approval.

## 2026-12-28 — end of cloud QA and recovery

Current game: all 12 main missions, three towns, side jobs, five bosses, story and audio are in the existing campaign. The APK delivered to Rai is a signed debug playtest, not a release. The overall strict QA gate failed: headless Bailiff shutdown leaks after two attempts, null material in mission simulation, and p.d == 0 errors in towns. Floor's stale audio callback was fixed and retested successfully. Camera numeric gates passed. See COMPLETION_STATUS.md. Do not retry Bailiff cleanup without new evidence or change the renderer/theme/music/story/thresholds to hide failures.

Current source review: recovered the gameplay scripts from the delivered APK after the cloud reset, using the original Git base and binary art patch. Tests, notes and runner were reconstructed, not recovered byte-for-byte; the previous debug Android manifest repair helper was lost. The delivered APK remains intact and independently verified; do not imply that a new export has been repaired or signed with the same key. If rebuilding, use Godot 4.7.2, preserve package ID, inspect AndroidX provider duplicates / authorities, optional Vulkan features and version fields with aapt2, verify alignment and signature. Use a local debug key (never commit it). Different debug keys may require handling installed saves before switching builds. Do not delete or force-push anything.

Owner: test installation, first three missions with sound, phone touch/readability, and largest fight at >=30 FPS. Developer: investigate towns and mission renderer messages with evidence, review actual gameplay visual capture, then rerun strict gate using the original criteria. No Play Store release until those checks pass.

## 28 Dec — web and five-player QA
The user lacks an Android device, so a private browser playtest is the next human QA step. The browser build uses an isolated Compatibility-renderer twin; do not switch the Android renderer or story/theme/music. See tools/web/build_current_web.sh and tools/web/package_godot_web.py. Five input-driven campaign runs have separate saves and actual final console/films/credits; read the campaign reports rather than assuming PASS. The camera depth bug and Foreman three-helper position bug were fixed and retested. The browser still requires WebGL2; cloud Chrome lacked it. The strict previous full gate remains incomplete because known dummy-renderer/shutdown errors are unresolved. No release declaration before real visual/feel/performance checks.

## 28 Dec — approved review branch and public playtest
The final retry from the extreme-Borrow save cleared the genuine restored ending. All five input-driven campaign histories reached the ending after one strategy retry (59/60 first-pass, 60/60 after retry). Version 3 adds the cinematic fixes: 9 films / 79 captions and the memory-control regression passed; actual package title and prologue booted. Browser link is publicly playable: https://borrowed-seconds-3d-playtest.umbersun32.chatgpt.site. The owner authorized a separate review branch only; do not merge or force-push. See COMPLETION_STATUS.md. Priority next: real laptop rendering, audio, controls and performance; no claim of Play Store certification.

## 30 Dec 2026 (cloud session)
See docs/REVIEW_HANDOFF_2026-12-30.md. Heavy wind-up pose added. Strict suite still FAILS (camera meter, two exit-leak sims, missions null-material).

## 30 Dec, sprint S1-S4: blocked items
Exit leaks (two attempts), missions null material, Android SDK access. Details: docs/SPRINT_S1-S4_REPORT.md.
