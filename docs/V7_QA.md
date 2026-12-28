# V7 independent gameplay QA (2026-12-28)

This QA pass is based on review source commit `8b1872c2048927a3e73c20cc78644acdb4a825ed` with the independent gameplay fixes. Art and site packaging are integrated separately.

## Reproduced and repaired

- **Directional attack buffer:** queued Stinger became Launcher (and vice versa) when the stick reversed before cancellation was permitted. The input direction and lock modifier are now sampled at Attack press, not reinterpreted during recovery. Existing 24 facing/timing checks plus five new checks passed (`sim_input_timing`); the unpatched source failed both queued reversals.
- **Desktop camera feedback:** even after the previous touch fix, desktop side/back/diagonal movement rotated the camera by roughly -0.95/+1.22/-0.48 rad in 20 frames; lock-on opposed manual arrow/pad camera orbit. Recenter now requires deliberate near-straight forward motion; lock auto-framing resumes when manual input has been idle for 0.35 s. All five camera-manual assertions passed (four previously failed).
- **Save recovery:** direct writes could leave truncated JSON, destroying prior progress; invalid attribute levels could index outside their upgrade ladder. Writes now stage and verify complete JSON, keep the previous valid snapshot, and rename without changing the existing save schema or discarding unknown keys. Seven independent file-storage checks and old/new save tests passed. Browser persistence synchronization still depends on the browser; an abruptly killed tab cannot be guaranteed durable.
- **Special/Heal credit:** a continuous Borrow hold could reactivate its once-per-hold Special after temporarily reaching the credit cap; a Heal charge could drain its price before the end and still award HP. Both failures reproduced and fixed: only Borrow release rearms, healing verifies the full 3-second cost, and the heal label shows actual HP recovered. All 19 combat-refresh assertions passed.

## Campaign and stress coverage

Godot 4.7.2: `sim_acts` completed missions 6–12; `sim_abuse` completed missions 1–5, Overtime and hub using default six seconds per spot and seed 4. Both `SIM PASS`, exit 0 and no engine errors. The wall time exceeded the old 240-second per-case cap on a contended CPU-only machine; the strict test runner now allocates 600 seconds for these two unchanged long tests.

The balanced input-driven bot cleared the first five campaign jobs (mission file IDs 1, 2, 3, 6, 7) sequentially, carrying an isolated save and spending accumulated Chips. Mission times 141.7 s, 183.5 s, 159.7 s, 153.2 s, 134.2 s; ranks S, S, SS, S, S; no deaths, falls or persistent stuck enemies. Brief movement-against-obstacles totals 2.2, 3.4, 1.5, 1.7, 1.4 seconds respectively. These were actual automated player inputs, not human play.

To exercise later gameplay sooner, three independent input-driven tests started from explicit replay fixtures. They copied the real Mission 2 save, added plausible prior mission receipts (A, 300 s, 650 Chips each), unlocked the legitimately awarded M3 moves, and bought upgrades through the production shop rules. These are not actual intervening mission clears.

| File ID | Campaign job | Profile | Time | Grade | Deaths | Additional check |
|---|---|---|---:|---|---:|---|
| 10 | 8 | Borrower (seed 21) | 210.4 s | A | 0 | Held Borrow 172.6 s; debt/interest and zero payout worked |
| 12 | 11 | Careful (seed 31) | 171.4 s | S | 0 | Boss attacks, save clear |
| 5 | 12 | Brawler (seed 41) | 101.7 s | S | 0 | 11 weapon switches; real Regent fight and ending UI |

All three returned successful mission receipt/save, exit 0, zero falls/persistent stuck enemies and no engine errors. Cumulative tiny movement stalls 3.15, 1.0, 1.28 seconds. Finale played through actual ending choices/credits with normal GUI accept input and confirmed `ending_restored`, `ending_extra`, and all three production ending films. A few bot intent probes recorded interruption by dodge/hitstun or an airborne move (not a persistent input failure). No claim that the entire twelve-job campaign has been input-driven cleared in one run.

A separate novice (seed 51, 22% dodge reaction chance, 0.16 s timing jitter) cleared Mission 1 in 200.1 s with grade B and one death. The checkpoint restarted its real wave; the bot recovered and got the receipt/clear recorded in the in-memory model. No falls, persistent stuck enemies or input intent mismatch, exit 0 and no engine errors. Five distinct player profiles have now completed input-driven runs (nine mission clears total).

Supplementary current-fix simulations passed: touch, combat, debtor, economy, fluid, camera_walls.

## Actual rendered QA

The production title and opening scene were rendered under a temporary Xorg dummy display and Mesa 25.0.7 llvmpipe OpenGL 4.5 Compatibility on Godot 4.7.2. The real focused title button opened Night Market and triggered the real first-visit prologue. The first title/film run saved actual PNGs, but software rendering timed out before completing every step. One initial film frame included the intentional circular transition Wipe; the committed fixture waits for that overlay to leave before capturing. The corrected Performance-mode opening retry returned `VISUAL PASS` (title, actual prologue, skip using Escape, screenshots). The clean pre-art film image showed that the diagonal obstruction was the intentional Wipe, not a persistent scene bug.

A separate rendered Mission 1 pass at 640×360 using the game's Performance setting passed:
- Actual touch controls displayed.
- Two independent viewport-routed contacts held movement and rotated camera simultaneously.
- Hero translated, and both contacts released cleanly.
- Pause touch opened the real menu, which fit the viewport.
- Actual mission, movement and pause PNG captures saved and visually inspected.

An earlier fixture supplied viewport-local coordinates to the default physical-coordinate conversion on a half-size window, causing a false pause miss. The corrected fixture uses `push_input(event, true)` and passed. The software renderer reported unavailable VSync and shader cache directory; no hardware/device FPS or iOS/Android/browser visual certification is claimed.

### Re-run rendered check

On a machine with working graphics (or a temporary software X11 display), use an isolated data directory; no live save is changed by the fixture. The opening and mission portions can be run separately on slow hardware:

```sh
mkdir -p /tmp/bs3d-render-qa /tmp/bs3d-render-user
XDG_DATA_HOME=/tmp/bs3d-render-user V7_QA_OUT=/tmp/bs3d-render-qa \
  V7_QA_PART=mission V7_QA_PERFORMANCE=1 \
  godot --rendering-method gl_compatibility --audio-driver Dummy \
     --disable-vsync --fixed-fps 15 --resolution 640x360 \
     res://tools/review/v7_visual_qa.tscn
```

Use `V7_QA_PART=opening` for title → prologue; optional `V7_QA_DETAIL=1` saves the second film beat. This reproduces actual viewport captures rather than Blender stand-ins or headless-only assertions. The test scripts are developer-only, not part of the shipped web game.
