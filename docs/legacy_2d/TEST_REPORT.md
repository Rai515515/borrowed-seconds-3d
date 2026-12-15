# BORROWED SECONDS — Phase 1 test report

Updated: 2026-12-05

## Scope

Focus interruption cleanup, keyboard healing/flask separation, and desktop Stasis input. No jump physics changes.

Phase 1 passed independent Antigravity QA; this report is part of its acceptance checkpoint.

## Backup gate

- Snapshot: `/home/rahul/bs-recovery/phase1-preimplementation/`
- Main and gameplay worktree diffs/untracked archives captured separately.
- SHA-256 verification and untracked archive listing verification passed before implementation.

## Commands and results

### Focused suites

All commands ran in `/home/rahul/borrowed-seconds` with project-local Godot config/data paths.

| Command | Result |
|---|---|
| `export XDG_CONFIG_HOME="$PWD/.toolchain/config" XDG_DATA_HOME="$PWD/.toolchain/data"; timeout 90 godot --headless --path . -- --tool=res://tools/controls_test.gd` | 16 passed, 0 failed. Covers all 3 interruption notifications; joystick, jump, firing and time-drag interruption; H/F behavior; keyboard Stasis availability/repeat; touch Stasis. |
| `export XDG_CONFIG_HOME="$PWD/.toolchain/config" XDG_DATA_HOME="$PWD/.toolchain/data"; timeout 180 godot --headless --path . -- --tool=res://tools/forgive_test.gd` | 35 passed, 0 failed. |
| `export XDG_CONFIG_HOME="$PWD/.toolchain/config" XDG_DATA_HOME="$PWD/.toolchain/data"; timeout 300 godot --headless --path . -- --tool=res://tools/abil_test.gd` | 12 passed, 0 failed, including Stasis ability gate. |

### Broad suite

- Command: `./test.sh`
- Result: all suites passed except `run`, which reported 107 passed / 1 failed. The failing assertion is `choosing a mod leads to the EXIT HALL (mod kept)`, with output `chose AFTERIMAGE room=safehouse`. This is the previously documented run-suite failure and is unrelated to this control change. The runner ended with `SUITES FAILED: 1`.
- Other observed results: smoke 35/0; region 40/0; combat 79/0; economy 4/0; view 9/0; feel 69/0; move 24/0; forgive 35/0; ability 12/0; net 48/0; frame 18/0; jump 12/0; controls 16/0.
- The `run` suite also reported pathfinding / seeded-run checks passing; only the mod-choice-to-exit-hall assertion failed.
- Repeated Godot shutdown output: `ERROR: N resources still in use at exit` in several suites (counts varied); some suites also emitted ObjectDB instance leak warnings. These are teardown warnings/errors, not failed assertions, and were not introduced by the focused control checks alone. No script parse errors occurred in the final runs.
- The first development invocation of the new control suite exposed a test-script type-inference error; after correction, a synthetic duplicate touch-down exposed a bad test event (not a game defect). The test was corrected to send a screen-drag event and the final suite passed.

## Files changed in this milestone

- `scripts/controls.gd`
- `tools/controls_test.gd`
- `tools/controls_test.gd.uid` (Godot-generated script UID sidecar)
- `test.sh`
- `TASK_BOARD.md`
- `AGENT_HANDOFF.md`
- `TEST_REPORT.md`

Existing `PROJECT_STATUS.md`, `config/feel.gd`, `scripts/player.gd`, `tools/move_test.gd`, and jump tests were preserved without edits in this milestone. `test.sh` was updated only to register the new suite; existing suite order and assertions were retained.

## Known issues before this run

- Previous project status records a run-suite failure for the mod-choice-to-exit-hall assertion.
- The current run-suite failure remains: mod-choice-to-exit-hall (`AFTERIMAGE`, returned to `safehouse`).
- Godot reports ObjectDB/resources still in use at test-suite shutdown; investigate separately.
- Mobile interruption behavior still requires a real-device check; automated tests dispatch Godot screen input and notifications headlessly.
