# S8-R defect register (branch recovery/s8-vertical-slice, baseline stabilisation/s7-integrated)

Nothing here has been tried on a real phone.

| ID | Defect | What changed | Status |
|---|---|---|---|
| D01 | No iPhone audio | Web page asks for a "playback" audio session and resumes audio on touch / return to tab | Changed, UNCONFIRMED (needs an iPhone) |
| D02, D03 | Goal unclear | On-screen arrow with distance, light column over the goal | Changed; arrow seen in footage |
| D04 | Camera cramped | Wider view on touch, slow auto-recentre while running forward | Changed; automated camera checks match S7; feel unverified |
| D05 | Hard to read | Brighter ambient and exposure, thinner fog | Partly; enemies still blend into the scene |
| D06 | Radio lines frame Ito | Frames Dexter | Changed; seen in web build |
| D07 | Frozen crouch with sword | Weapon hidden in conversations, Dexter stands up once with a wider shot | Changed; seen in web build |
| D08 | Desk scene has no walls | None | Open (art) |
| D09 | Small long narration | Shorter lines, larger text | Changed; seen in web build |
| D10 | Slow start | New game goes from waking straight into Mission 1 (town walk skipped) | Changed; flow seen in web build. Still misses the 40 s target: film plus a long wake conversation (skippable) |
| D11 | 60 s repeat fight | Replaced by three different waves | Changed; automated mission check passes |
| D12 | Orange hit flash | Short pale flash | Changed |
| D13 | Large download | None | Open |
| D14 | Flat combat | First fight now teaches attack and dodge; hit flash and fight 2 changes above | Partly |
| D15 | Story told, not felt | None beyond shorter opening | Open |
| D16 | Boss forgettable | His "You were quicker before" exchange has its own pauses | Changed, not viewed |
| D17 | Phone layout | Longer film text only | Open (Safari bar, button crowding) |
| U01 | iPhone stutter | Not measurable here | Open |
| U02 | Web sample audio and runtime buses | Not tested on iOS | Open |

## Checks run
- Full test set (`tools/run_tests.sh`): ALL TESTS PASSED, this branch and the S7 baseline.
- Android APK builds and passes signature and alignment checks. Not installed on a phone. Signed with a new debug key, so an older install must be removed first, which deletes its save.
- Web build: title screen and opening clicked through in headless desktop Chrome.
- Mission 1 footage (bot-played, 35 s, both versions). The new clip predates the attack/dodge teaching line. It does not reach the reworked court fight or the boss.
- Save compatibility: no save format changes; not tested by upgrading an installed game.

## Not met from the brief
- No head-to-head prototype of the open-source candidates (see DEPENDENCIES.md).
- No authored cinematic timelines, no new animation work, no new art or sounds.
- Performance not measured on a phone.

## Art handoff (Claude Duet), only if the owner likes the direction
1. `ui/memory/story_sets.gd` desk set: enclose with walls and a ceiling light. Accept: no sky visible in any prologue shot.
2. Enemy separation in `data/night_env.tres` lighting: add rim or emissive accents to enemy materials. Accept: an enemy at 8 m is picked out at a glance on a phone screen, with no extra draw calls.
