# BORROWED SECONDS — agent handoff

Updated: 2026-12-05

## Authoritative location

- Project: `/home/rahul/borrowed-seconds`
- Branch: `movement/jump-unify`
- Starting commit: `591ed82` (`pre-delegation-checkpoint`)
- Godot: 4.7.2
- Main scene: `scenes/world.tscn`

The current jump implementation was preserved. Do not change jump physics in the Phase 1 control task.

## Recovery snapshot

Pre-implementation snapshot: `/home/rahul/bs-recovery/phase1-preimplementation/`

- `main/` contains main checkout status, branch/HEAD, staged and unstaged patches, combined tracked diff, untracked-file archive, and SHA-256 manifests.
- `gameplay/` contains the same recovery materials for `/home/rahul/bs-wt/gameplay`; that worktree was not modified.
- `SNAPSHOT_SHA256SUMS` covers the snapshot contents. Verify with `sha256sum -c` from the snapshot directory.

## Phase 1 changes

- `scripts/controls.gd`: focus/pause cleanup cancels active time drag with rollback/refund, clears touch and firing IDs, and releases movement/jump/heal state. Keyboard controls: H heals, F uses a flask, E activates Stasis (subject to `Player.press_freeze()` ability/cooldown checks).
- `tools/controls_test.gd`: control-path regression tests.
- `test.sh`: registers the `controls` suite.
- `TASK_BOARD.md`: active and remaining work.
- `TEST_REPORT.md`: commands and observed test outcomes.

## Important boundaries

- Do not work in `/home/rahul/bs-wt/gameplay` or `/home/rahul/bs-wt/setup-trial` for this milestone.
- Do not overwrite the checkpoint snapshot.
- This handoff and the reviewed Phase 1 changes are included in the acceptance checkpoint.
- Review failures as behavior defects; do not weaken unrelated tests to get a green run.
