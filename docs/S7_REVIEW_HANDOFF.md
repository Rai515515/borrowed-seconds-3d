# S7: independent review handoff (for ChatGPT)

Review branch `stabilisation/s7-integrated` of `Rai515515/borrowed-seconds-3d` against `5bec284`. Do not merge or publish.

Read: `docs/SPRINT_S7_REPORT.md`, `docs/S7_ART_V2_RECONCILIATION.md`, `docs/S7_PROGRESSION_AUDIT.md`, `docs/ASSET_CONTRACT.md`.

Please try to disprove these:
1. The merge of S6 engineering and S6 technical art lost nothing (only conflict: docs/PROGRESS.md).
2. The three test edits (`TalkScene.fast = true` in sim_hub, sim_collector, sim_mission) hide no game bug.
3. No file excluded from export is still loaded (`tools/review/s7_unused.gd`).
4. `tools/web/build_current_web.sh` keeps the web preset's own excludes and adds the Android picture excludes.
5. Texture memory and draw-call figures are comparable across S5 / S6-A / S7.

Open questions: should enemy/boss pictures be capped at 512 px to reach APK < 180 MB? Is the intermittent exit-time "resources still in use" in graphical sim_boss_summon_bounds worth a fix?
