# BORROWED SECONDS — task board

Updated: 2026-12-05

## Active milestone: Phase 1 — safe checkpoint and critical controls

- [x] Snapshot main checkout and separate gameplay worktree before implementation.
- [x] Add focus, heal/flask, and keyboard Stasis regression coverage.
- [x] Implement focus/interruption cleanup, H/F separation, and E Stasis binding.
- [x] Run focused suites and broad suite; inspect and report failures.
- [ ] Verify touch interruption behavior on a real mobile device.
- [x] Prepare and review the checkpoint contents after test evidence and independent QA acceptance.

## Remaining project work

1. Resolve mobile-control issues from Antigravity's detailed audit and verify on device.
2. Stabilize player movement, combat, enemies/boss, hub/expedition progression, and save/reload behavior.
3. Resolve or explicitly accept known test failures, especially the recorded run-suite mod/exit-hall assertion.
4. Produce and verify fresh Android and web builds from an accepted source checkpoint.
5. Complete device/browser playtesting, balance, accessibility, performance, and release checks.
6. Integrate artwork only after the gameplay slice is stable and accepted.

## Worktree ownership

- Primary implementation: `/home/rahul/borrowed-seconds`, branch `movement/jump-unify`.
- Preserve separately: `/home/rahul/bs-wt/gameplay` and `/home/rahul/bs-wt/setup-trial`.
- Do not copy over shared player/control files without reviewing both worktree diffs.
