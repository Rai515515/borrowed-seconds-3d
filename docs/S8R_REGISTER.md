# S8-R defect register (branch recovery/s8-vertical-slice, baseline stabilisation/s7-integrated)

Nothing here has been tried on a real phone.

| ID | Defect | What changed | Status |
|---|---|---|---|
| D01 | No iPhone audio | Web page asks for a "playback" audio session and resumes audio on touch / return to tab | Changed, UNCONFIRMED (needs an iPhone) |
| D02, D03 | Goal unclear | On-screen arrow with distance, light column over the goal | Changed; arrow seen in footage |
| D04 | Camera cramped | Wider view on touch, slow auto-recentre while running forward | Changed; automated camera checks match S7; feel unverified |
| D05 | Hard to read | Brighter ambient and exposure, thinner fog | Partly; enemies still blend into the scene |
| D06 | Radio lines frame Ito | Frames Dexter | Changed, not viewed |
| D07 | Frozen crouch with sword | Weapon hidden in conversations, Dexter sits up | Changed, not viewed |
| D08 | Desk scene has no walls | None | Open (art) |
| D09 | Small long narration | Shorter lines, larger text | Changed, not viewed |
| D10 | Slow start | New game goes from waking straight into Mission 1 (town walk skipped) | Changed; no timed run of the whole opening |
| D11 | 60 s repeat fight | Replaced by three different waves | Changed; automated mission check passes |
| D12 | Orange hit flash | Short pale flash | Changed |
| D13 | Large download | None | Open |
| D14 | Flat combat | First fight now teaches attack and dodge; hit flash and fight 2 changes above | Partly |
| D15 | Story told, not felt | None beyond shorter opening | Open |
| D16 | Boss forgettable | His "You were quicker before" exchange has its own pauses | Changed, not viewed |
| D17 | Phone layout | Longer film text only | Open (Safari bar, button crowding) |
| U01 | iPhone stutter | Not measurable here | Open |
| U02 | Web sample audio and runtime buses | Not tested on iOS | Open |

## Not met from the brief
- No head-to-head prototype of the open-source candidates (see DEPENDENCIES.md).
- No authored cinematic timelines, no new animation work, no new art or sounds.
- Performance not measured on a phone.

## Art handoff (Claude Duet), only if the owner likes the direction
1. `ui/memory/story_sets.gd` desk set: enclose with walls and a ceiling light. Accept: no sky visible in any prologue shot.
2. Enemy separation in `data/night_env.tres` lighting: add rim or emissive accents to enemy materials. Accept: an enemy at 8 m is picked out at a glance on a phone screen, with no extra draw calls.
