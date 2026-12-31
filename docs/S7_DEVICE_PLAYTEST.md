# S7: phone playtest (about 30 minutes)

Install `BorrowedSeconds3D-S7-debug.apk` over the S6 build (same signing key, version 0.0.7). Do not uninstall first: uninstalling deletes the save.

| # | Do | Look for |
|---|---|---|
| 1 | Open the app twice, note seconds to title | crash, black screen |
| 2 | New game, watch intro, play Mission 1 | stutter, touch buttons under thumbs, text size |
| 3 | In the narrow alley, shoot the runner while moving along walls | Dexter leaving the screen |
| 4 | Pause in a fight, resume; press Home, return | enemies spawning while paused, lost sound |
| 5 | Lock on in a crowd, dodge quickly several times | camera jumps |
| 6 | Die once on purpose | restart at the right place |
| 7 | Finish, buy something, close the app, reopen | save kept |
| 8 | Play Mission 5 (finale) if unlocked | boss phases, mask, talk after the boss, exit |
| 9 | After 20 minutes | phone heat, slowdowns |

For numbers, the game logs a `BS3D_PERF` line every 5 s (see docs/DIAGNOSTICS.md): `adb logcat -s godot | grep BS3D_PERF`.

## Web preview
Chromium only, phone-sized emulation. **Not tested on Safari or an iPhone.** It needs HTTPS hosting (opening the zip or a plain LAN server will not work on a phone). It was not published.
