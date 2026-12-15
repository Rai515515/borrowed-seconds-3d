# MASTER PLAN

Milestone gates. A milestone is complete only when implemented, integrated, tested and documented.

| # | Milestone | Acceptance gate | Status |
|---|---|---|---|
| M0 | Discovery / source-of-truth verification | project located, engine + git state recorded, docs read | DONE |
| M1 | Baseline QA | full `./test.sh` run, all failures catalogued | DONE (2 suites failing at baseline) |
| M2 | Fix run-flow defect | mod choice always reaches the EXIT HALL; no accidental run end | DONE (verified by probe + suite) |
| M3 | Fix boss balance gate | careless bot dies, careful bot wins, deterministic | DONE (85/0 combat suite) |
| M4 | Complete biome content | biomes 2–4 have their own 12+ chunk libraries, 6+ vertical chunks, valid 10-seed layouts, 12+ layout rules | DONE (probe + full suite) |
| M5 | Presentation integration for new biomes | backgrounds/tiles/music/ambience resolve for coolant/spire/zero; no missing-asset silence | DONE (code-level; painted art reuse documented) |
| M6 | Product copy cleanup | no prototype-only dialogs/metadata in shipped build | DONE |
| M7 | Full regression | all 14 suites green on the final tree | PENDING FINAL RUN |
| M8 | Local builds | fresh Web build (served locally) + Android debug/release export as far as toolchain allows | PENDING |
| M9 | Documentation package | `development/` reports + feature matrix + known limitations + reviewer handoff | IN PROGRESS |
| M10 | Owner playtest handoff | exact launch instructions + checklist | PENDING |

## Sequencing rationale
M2/M3 first: they were real failing gates and blocked trustworthy regression.
M4/M5 next: the known largest content gap.
M6/M7 after content so the final gate covers the whole product.
M8/M9/M10 last: builds are only meaningful once the tree is green.

## Out of scope / blocked
- New painted backgrounds and per-tier player animation sheets for biomes 2–4 require image
  generation that is unavailable locally and would need owner approval for paid tools.
- Git commits, pushes and publication are explicitly forbidden by the directive.
