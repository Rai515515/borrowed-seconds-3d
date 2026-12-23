# Report: BATCH 2 finish (cloud, branch `draft3-cloud`)

`draft3` and `main` were not touched. No APK built (P7.2 skipped as asked). Part 5 skipped.

## What works now (tested headless or in pictures, not on a phone)
- Camera test gives the same result every run (was 0.6 % to 10.6 % on the same code). Limits unchanged.
- New Debtor with coat springs and the P5 clips; readability boost lowered. Old/new pictures: `docs/screens/draft3/debtor_*.png`.
- Borrow and Heal touch buttons; buttons dim when the move is unavailable.
- `tools/phone_perf.sh` (rewritten): installs the APK and prints FPS per place.
- Stress loop (10x), bot soak (20/20 clear), pause/focus-loss test.
- Story text moved to `data/story/` (`docs/STORY_TEXT.md`).
- Memory scene player + Mission 1 memory (test scene only, not in the game). Draft lines: `docs/STORY_LINES_M1.md`.
- Mission code handles 1-5 arenas. Missions 2-5 still have no level, waves or story.

## Bot, Mission 1 (5 runs)
| Run | Before BATCH 2 | Now |
|---|---|---|
| mid 7 | 519.6 s, 7 deaths, B | 215.1 s, 0 deaths, S |
| mid 31 | 252.4 s, 0, A | 205.7 s, 0, S |
| mid 53 | 236.3 s, 1, B | 263.1 s, 1, A |
| good 11 | 250.5 s, 1, A | 245.9 s, 1, A |
| casual 5 | 432.1 s, 5, B | 252.6 s, 1, B |
Clear rate 5/5 both times. Part of the drop in deaths comes from the earlier health/damage change (U3).

## Draw calls (limit 80; browser-type renderer, 6 enemies, software graphics in the cloud)
| Place | `draft3` | `draft3-cloud` |
|---|---|---|
| Arena 1 / 2 / 3 | 127 / 116 / 91 | 126 / 117 / 98 |
| Hub peak view (mobile renderer) | 77 | 76 |
Fights are OVER. Readings move by several calls between frames. Top 5 causes, not fixed:
1. Level meshes: 23-64 calls.
2. Enemies: 27-43 calls (6 enemies).
3. HUD: 18-34 calls.
4. Player: 10-17 calls.
5. Lights: up to 12 calls (Arena 2 only).

## Needs a real phone
- FPS and lowest FPS: `tools/phone_perf.sh`. Cloud numbers say nothing about phone speed.
- Thumb test: right side is crowded at 16:9; can Borrow/Heal be held while moving?
- New Debtor brightness on a small screen.
- Draw calls on the phone's own renderer in fights.

## For Rahul to decide or check
- The Debtor pack's IMPORT.md asked for your OK on the look before import. It was imported on your instruction; to undo, revert commit `90c9a6a`. The pack's own brightness check reads 1.416 against 1.6 asked, and its bone-count check fails (69 against 57, the new coat bones).
- The old Debtor atlas file is now unused and was not deleted.
- The centre banner moved higher to clear the new buttons.
- The hands in the memory scene are grey stand-ins; no hand model exists.
