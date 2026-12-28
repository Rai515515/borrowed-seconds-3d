# Borrowed Seconds 3D — browser playtest and five-player QA
28 December 2026. Public playtest: https://borrowed-seconds-3d-playtest.umbersun32.chatgpt.site

## Results
All five automated, input-driven campaign profiles attempted all 12 main missions at 60 Hz. Four completed the actual ending console, films and credits, and the fifth reached the final boss but timed out. 59/60 genuine mission clears; this is not a 100% pass or a human playthrough. Total simulated game time ~4 hours 47 minutes.

| Player profile | Missions cleared | Game minutes (incl. failure) | Deaths | Borrowed seconds | Ending |
|---|---:|---:|---:|---:|---|
| Balanced | 12/12 | 48.1 | 4 | 0.0 | Restored, 3 films |
| Beginner | 12/12 | 60.5 | 19 | 21.9 | Restored, 3 films |
| Cautious | 12/12 | 49.9 | 0 | 10.5 | Restored, 3 films |
| Close-range brawler | 12/12 | 48.3 | 5 | 33.6 | Restored, 2 films |
| Extreme Borrow | 11/12 | 80.6 | 47 | 1215.5 | 20-minute final-boss timeout |

The extreme Borrow player earned nearly no spendable Chips because interest consumed them. It had zero upgrades and 77 Chips entering the finale; it died 19 times there. This is a game-balance/learning finding, not evidence of a crash or broken story. Four other styles beat the existing boss without cheat damage or forced completion. A separate recovery attempt from the same save completed with cautious tactics; see the final recovery result below. Do not weaken the debt system or boss solely to make a deliberately risky tactic succeed.

## Fixed and verified
- 22 Book 4 models, textures and hands integrated; prior game story, UI theme, music and save IDs preserved.
- High-debt glitch (local enemy acceleration) and capped debt; targeted debt test passes.
- Stale deferred music-player callback fixed; music transition regression passes.
- Camera projection at zero depth fixed. Both projection regression and full town/side-job/shop test pass cleanly (all three towns).
- Real campaign bug: in Old Workshop, boss summons using lateral offsets -7, +7, +21 put third Ticker off the arena. Recorded in balanced, brawler and borrower runs. Fixed symmetric in-bounds helper positions. Targeted three-helper ground test passed and exact-seed full brawler/borrower M10 retests cleared with zero falls. Historical reports preserved below; subsequent novice M10 clear also had zero falls.
- A single temporary stuck enemy report in balanced Mission 4 resolved in play; arena and campaign cleared. No persistent blocked progression observed. No script errors in campaign logs.
- Hardened harness (authentic ending, isolated saves, no fake clears); future runs now treat CLOCKER_FELL as a strict QA error as well.

## Web build
Actual Godot 4.7.2 Web export uses a separate single-threaded Compatibility-renderer twin; Android/base game renderer unchanged. Export v2 exited zero with no error or warning output. The 209,123,476-byte game pack and 39,514,754-byte WASM were chunked under the hosting limit and SHA-256 checked after reassembly. Current owner-private Site version 2 successfully published; initial download approximately 237 MiB. No game GitHub writes. Cloud browser reported unavailable WebGL2, so no visual/browser-frame-rate validation is claimed. Use a WebGL2-capable browser on the laptop, hardware acceleration enabled.

## Not a final release
Prior strict full-suite run was not all green; the remaining dummy-renderer null material warnings persist in the functional Mission 2–5/Overtime simulation even though all assertions pass. Prior Bailiff headless shutdown resource leaks exhausted two attempts. These engine reports are not silently suppressed. Actual human rendering, usability, sound, and performance remain unverified; Android installation/30 FPS still deferred. The project is ready for public browser playtesting, not yet certified Play Store release-ready.

## Final recovery result — 08:22 UTC
PASS. The same extreme-Borrow campaign save entered the Regent fight with 77 Chips, zero purchased attribute upgrades, and its original unlocked moves. No game rules or health were edited. The player adapted tactics (stopped holding Borrow constantly, used careful dodge, varied strings and earlier healing). Seed 23. The genuine mission clear and save-clear signals were received, then the restored ending (two films). Final fight: 622.5 simulated seconds, six deaths, 15 borrowed seconds, 319 banked Chips, zero enemies falling out; exit 0, no runtime errors. This demonstrates the high-debt save is recoverable and not a progression softlock, although mechanically demanding. Five distinct campaign histories have now reached the real ending, with 60/60 mission objectives cleared after one strategy retry. Original first-pass result remains 59/60 (not 60/60 first try).
The source and published version are unchanged from the review backup; this is evidence-only addendum.

## Cinematic and public browser update — version 3
- Nine production story films (opening, five memories, two regular ending films, conditional bonus film), 79 captions: all passed the scene regression. Fixed the bonus film's previously unreachable final camera shot and the final-memory Tower cut timing. Added speaker camera cuts and talk/idle poses at the stall. Long-hold and Escape skip now wait for key release, focus loss clears stale holds, and captions fade with the image.
- Exact Godot 4.7.2: memory control simulation, nine-film regression and story unit test all passed. The new pack's title and prologue also booted from an empty directory with no runtime error. The editor/export process issued diagnostic-folder and teardown leak reports, but export exited 0. No claim of visual or audio verification; the cloud's 3D display was unavailable.
- Web PCK: 209,125,188 bytes, SHA-256 `719dcea46e4b6c8b2dc4a9ea48e6ec49efef3f7344b06cbb2f70f9c44af318bb`. WASM: 39,514,754 bytes, SHA-256 `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0`. Published version 3; public unauthenticated manifest verified with these exact values. First load ~237 MiB.
- The owner authorized a separate public review branch. Existing branches, deployment history, theme, story, music and Android renderer remain unchanged. Play on a WebGL2-capable browser; actual human controls, audio, visuals, performance and Android release testing remain pending.

## Whole-game UI polish
The owner requested a cohesive finish across title, terminals, shops, mission and travel boards, HUD, touch controls, town signage, conversations, nine story films and web loading. The existing dark ledger / clock identity is preserved and refined; it now uses brass registration detail, cyan reserve, red debt and a separate violet local-glitch state. All game rules, saved state, story text, art and music are unchanged.
Targeted Godot 4.7.2 tests: seven simulation cases passed (UI polish, HUD, touch, memory, all nine story films, talk, towns), and the title scene starts. HUD stress reports no overlap (floating words max 27.3 px). The branded browser loading shell tests passed. Actual interactive 3D visuals, game feel, audio and performance still require human testing.
The polish browser export (version 4) was packaged with the branded loading HTML and deployed publicly. Game pack SHA-256 `b39b4a54a0d235319a11dd06a6d1a179e08c97e13dbdd17bff491ae358822401` (209,132,740 bytes); WASM unchanged. Exact exported title and Mission 1 booted headlessly with exit 0 and no runtime errors. Initial fresh editor import aborted during asset import; one repeat completed and the Web export exited 0. Known editor diagnostic-folder and dummy-renderer teardown messages remain documented. Cloud preview timed out, so no new claim of graphical/audio verification.

## Precision-rounded interface revision
On request, the actual Godot UI now uses continuous rounded corners, inset brass/cyan/red indicators, soft depth, rounded portrait/job-photo frames, capsule progress bars, and restrained transition motion. Oxanium Semibold and Space Grotesk Medium are bundled with their open font licenses; the browser loading screen uses the same local fonts. New geometry and font identity assertions pass, as do the HUD, touch, memory, story-film and dialogue regressions. The exact web pack starts the title and Mission 1 headlessly. Gameplay, save schema, the native renderer and story are unchanged. A graphical and audio playtest on the owner's device is still needed; no full-release certification.

## v6 — response to the owner's playtest
The source incorporates the new independent touch/camera, combat, lighting/performance, original adaptive score, and cinematic staging revisions. The packed Web game is ~193 MiB on the first download (v5 ~237 MiB) after exact logical-byte compaction. The title and Mission 1 start headlessly from the actual compact pack without runtime errors; nine packaged production films passed all 79 story beats and eight action trajectories/frustum checks. Keyboard and gamepad inputs remain available; touch controls are compact/customizable. Aim assist defaults on and is optional, and Performance mode lowers 3D resolution. Native renderer, story and save schema remain. See docs/PROGRESS.md, docs/CINEMATIC_DIRECTION.md, docs/COMBAT_REFRESH_2026-12-28.md, docs/FILM_AUDIO.md and docs/PLAYER_FEEDBACK_PERFORMANCE.md. Human graphics/audio/FPS and full strict release certification remain unverified (cloud WebGL2 unsupported; known dummy-renderer diagnostics).

Final v6 input simulations: all three distinct M1 profiles and balanced's M2 continuation from the actual saved clear passed strictly, with one novice checkpoint death recovered and no falls/engine errors. Fifty-three strict broader test cases passed within the bounded full-suite run; two long simulations timed out, and legacy renderer diagnostics remain. Elite/Collector test assertions now validate the preserved relative HP multipliers against new base health; both gameplay retries passed. No claim of rendered human play or entirely clean full suite.

## V7 — independent model and game QA
- Senior visual review audited 98 GLBs (85 active visual assets, 44 skins).
  Repaired 60 existing assets: 957 permanently collapsed faces, 72 missing
  packed occlusion bindings, excessive skin normals and non-warning emissions.
  Added five rigged scenario-specific pieces, distinct young characters and a
  civilian Frank, restored the proper Ito actor, improved market/rooftop
  staging and safe-area framing. Preserved original characters, animations,
  game story, native renderer and save schema. See MODEL_QUALITY_V7.md.
- Actual Godot 4.7.2 OpenGL rendered before/after production scenes and Blender
  cast renders were inspected. The final cast regression passes 169 checks;
  all nine film scenes/79 beats passed the art team's final scene checks.
- Reproduced and fixed buffered attack direction changes, desktop camera
  recenter feedback and manual lock orbit, incomplete heal payments and
  duplicate specials during a single Borrow hold. Added atomic save snapshots
  and valid backup recovery; corrected title help, legibility, and interrupted
  web transfer recovery. Five distinct input-driven profiles cleared genuine
  game missions, including legal checkpoint recovery and three late mission
  replay fixtures with an actual Regent ending/credits; fixtures are not full
  sequential playthroughs. All-act and stress sims completed independently
  with a realistic test budget. See V7_QA.md for exact receipts and caveats.
- Native rendered QA exercised the real title→opening→Escape flow,
  two-finger viewport movement/rotation, contact release and pause menu.
  Visual checking used software OpenGL, not physical phone FPS. Do not
  claim absence of all bugs, a complete new five-profile campaign
  replay, physical-device browser/Android certification or iOS storage
  durability under abrupt tab termination. The older web-twin strict run
  still reported test timeout/legacy DummyRenderer cleanup diagnostics;
  assertions and independent targeted tests passed. The original
  prior review branches and source models remain available.

### V7 publication and final export receipt
The exact Godot 4.7.2 Web export exited cleanly. Lossless compaction verified
all 2,463 logical resource paths byte-for-byte: 222,835,176 → 164,764,936
bytes. PCK SHA-256 `3e82a789431be6745635f348cebab7c1665b7a99affa47d756ecf22a6cf7d3b9`;
WASM 39,514,754 bytes, SHA-256
`fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0`.
The actual compact PCK booted Title and Mission 1; the separate pack QA
passed all nine films/79 beats both headless and at 640×360 in native
OpenGL Compatibility (Mesa software renderer). The renderer captured
all nine production films, Title and Mission 1; no physical-device FPS
or WebGL hardware certification is asserted. The frozen integrated cast
suite passed 169/169 checks and all nine production film regressions.
A broader older web-twin run had 63 strict passing cases through the
mission/town tests; the abuse case timed out under contention but the
independent native full-workload run passed, and three other tests had
passing functional assertions with known DummyRenderer diagnostics.
The gameplay agent recorded 13 input-driven clears across five player
profiles: nine balanced consecutive campaign jobs on the same save,
one novice clear after a checkpoint death, and three legitimate
late-game replay fixtures (including the actual final boss, ending
films and credits). Those runs are not twelve consecutive full-campaign
jobs on five separate saves. Site version 7 was published publicly at
the existing browser URL. The original project branches were not merged
or overwritten. The public manifest, loader, first/last PCK parts and
application HTML/config were verified against the exact deployment; the
platform's injected body script is distinct from the application. The
input bot covered 11 of 12 distinct mission files; the remaining file
passed the full deterministic Acts sim. Camera meter and both scene
scan thresholds passed in the broader web-twin run.
