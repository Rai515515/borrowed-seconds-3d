# S7: progression audit

**Nobody has played this build by hand. Nothing here is a phone or human result.**

Evidence types: **S** = scripted simulation (teleports, forced kills); **B** = bot gameplay (real fighting, no graphics);
**G** = with graphics (software renderer; dialogue skipped or auto-advanced).

| Area | S | B | G | Notes |
|---|---|---|---|---|
| Hub, towns, side jobs | pass | - | pass | sim_hub, sim_towns |
| Mission 1 | pass | clear (rank A) | pass | sim_mission, sim_walk_in |
| Missions 2-4 | pass | clear | pass | sim_missions (+ dialogue variant) |
| Missions 6-12 | pass | clear | pass | sim_acts (graphical run on uncompressed textures) |
| Mission 5 finale + ending | pass | clear, ending restored | pass | mask release, phases, post-boss talk, films |
| Overtime | pass | - | pass | sim_missions |
| Save / load | pass | carried one save through 12 missions | - | unit test_save, test_save_storage |
| Failure / retry | pass | 0 deaths (not exercised) | pass | sim_mission, sim_collector |
| Shop / rewards / upgrades | pass | bot bought 14 levels | - | unit test_shop, sim_economy |

## Bot campaign (profile balanced, seed 7)
12/12 cleared, 0 deaths, 0 falls, 0 stuck enemies. Mission order 1 2 3 6 7 8 9 10 4 11 12 5.
Mission times 118-238 s. One profile and one seed: it shows there is no hard blocker on that path, not that the game is balanced or fun.
No softlock was seen. Untested: quitting mid-mission and resuming on a phone, app backgrounding, low-memory kill.
