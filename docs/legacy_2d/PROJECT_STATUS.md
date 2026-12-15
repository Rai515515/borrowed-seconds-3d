# BORROWED SECONDS: PROJECT STATUS (source of truth)
Last updated: 2026-12-03 by the local executor (Claude Code). Update this file at the end of every milestone.

## Roles
ChatGPT = creative director / technical design authority / review partner. Owner = project owner. Claude Code = primary local executor (assets, code, tests, docs, previews, evidence).

## Direction (locked)
NEON WATERCOLOR CYBERPUNK. Signature neon magenta **#ff2fb4** must stay prominent (characters, effects, environment light, UI). Never used as a chroma key, never suppressed for tooling reasons. Never substitute placeholder art for approved art without permission.

## Repo state (do not disturb)
- Godot 4.7.2 / GDScript, `~/borrowed-seconds`, branch `master`, no git remote. Last commit `40df3a3` (Pass 7 Phase 3 WIP).
- Phase 3 work **uncommitted**: 20 files staged (+1070/-46), 3 files with further unstaged edits (+22/-6: `scripts/chunks_hub.gd`, `scripts/world.gd`, `tools/run_test.gd`). Untouched by all art work. Never commit/deploy/reset without explicit approval.
- Untracked, art pipeline only: `ART_INVENTORY.md`, `PROJECT_STATUS.md`, `assets/art/incoming/pass7/`, `docs/`, `tools/anim_gallery/`, `tools/pass7/`.
- Last full `./test.sh` (before Pass 7 art work): SMOKE 35/0, REGION 40/0, COMBAT 79/0, RUN 107/1 failed ("choosing a mod leads to the EXIT HALL (mod kept) chose AFTERIMAGE room=safehouse"), ECONOMY 4, VIEW 9, FEEL 69, MOVE 24, FORGIVE 35, ABIL 12, NET 48. Gallery test: 284/0 (182 frames).
- Phase 3 is not deployed and not browser-verified. Production player, combat and movement are unmodified by the art work.

## Pass 7 art: protagonist (Phase 1 done, Phase 2 in progress)
- Phase 1 (done): 182 cleaned Late-tier frames (17 animations + roll afterimage), manifests, standalone gallery `tools/anim_gallery/`, pose references. See `ART_INVENTORY.md`.
- Phase 2 architecture (APPROVED): complete per-tier animation sheets. Early new, Mid new, Late reused (sword regenerated at high resolution). The 12-layer modular plan and all chroma keying are dropped (old packs kept in `docs/backup_phase1/`; `tools/pass7/layers.py`, `promptgen.py` dormant).
- Locked designs = `assets/art/incoming/pass7/player/tiers/{rebel,mid,late}_{front,side,back}.png`. Near arm = bandaged organic forearm + fingerless glove (all tiers); far arm = cybernetic (light / medium / full). Mid and Late are not to be redesigned before the pilot is inspected.
- Pilot (not yet generated): P1 Early walk, P2 Mid walk, P3 Early sword_light, P4 Mid sword_light, P5 Late sword_light (regenerated). Prompts + exact reference order + output names: `docs/PASS7_PHASE2_PROMPTS.md`. P1 reference board: `~/Downloads/BORROWED_SECONDS_P1_REFERENCES.png` (1592x2369; top = Early front/side/back, bottom = 8-frame walk silhouettes).
- Acceptance: native-resolution inspection of EVERY frame (contact sheets are supplementary); real transparency or STOP and report (no white matting / fallback without approval); #ff2fb4 retained.
- **P1 candidate generated (2026-12-03): `assets/art/incoming/pass7/player/p1_early_walk_candidate.png`, report `p1_early_walk_candidate_report.md`. Status PENDING HUMAN REVIEW; inspector verdict REJECT AS-IS.** Passes: genuine alpha (53.9% zero, max 254, clean white-bg composite), 1536x1024, 4x2, no seam crossings, faces right, 8 distinct poses, Early equipment (no scarf/plates/canister), magenta retained, texture. Fails: near/far ARMS SWAPPED (metal vambrace on the near arm, bandage+glove on the far arm; no cyan tubes/amber ring), figure 455-479 px (spec ~400), feet baseline drift 8 px, margins <24 px in 3 frames. Alpha haze 1-13 on 18% of pixels (needs ingest clamp). P2 not started.
- **P1 REGEN candidate (2026-12-03 18:20): `assets/art/incoming/pass7/player/p1_early_walk_regen_candidate.png` + `_report.md` (+ contact, arms zoom 3x, white check, raw GIF). PENDING HUMAN REVIEW; inspector verdict REJECT.** Corrected: arm sides (near = organic + glove, far = bracer with cyan + amber), haze 7.7%, genuine alpha. Remaining: near wrist wrap reads as segmented metal plates not soft bandage (8/8 frames); far cyan elements are blocks not tubes; frames 7-8 far arm hidden (uncertain); walk shows one step not two (no opposite-leg stride), one-sided arm swing; figure 454-466 px (spec ~400), feet y 482-489 (spec 440), margins <24 px in 6 frames.
- **P1 REGEN 2 candidate (2026-12-03 18:27): `assets/art/incoming/pass7/player/p1_early_walk_regen2_candidate.png` + `_report.md` (+ contact, arms zoom, white check, raw GIF). PENDING HUMAN REVIEW; inspector verdict REJECT (closest so far).** Fixed vs regen 1: arm sides, bracer cyan+amber visible 8/8, haze 4.4%, margins (only frames 1, 5 under 24). Remaining: far hand has organic fingertips/glove (not mechanical); near wrap still plate-like (borderline); arms never pass each other (one-sided swing); lead leg per step unverifiable; height 453-460 (spec 400), feet y 480-488 (spec 440). Source duplicate `Elias Venn Rebel Walk Cycle(1).png` is byte-identical.
- **P1 REGEN 3 candidate (2026-12-03 18:33): `assets/art/incoming/pass7/player/p1_early_walk_regen3_candidate.png` + `_report.md` (+ contact, arms zoom, white check, raw GIF). PENDING HUMAN REVIEW; inspector verdict ACCEPT FOR HUMAN REVIEW (conditional).** All arm criteria pass (soft bandage + fingerless glove near; metallic arm with cyan + amber ring + mechanical hand far; far hand partly hidden in frames 3, 4, 7), Early design intact, #ff2fb4 retained (14.8%), genuine alpha. Open: human playback check (leg alternation, arm-swing flips 2->3 and 8->1); at ingest normalise height 467-474 -> ~400, feet y ~488 -> 440, margins (frame 4 left 6 px), clamp alpha haze 19%.
- **P1 regen3 playback verification:** measured, not watched. Near hand jumps 58-59 px and far arm 130-132 px at transitions 2->3 and 8->1 (all others <25 px): arm loop continuity FAIL. Near leg (large knee pad) leads every wide stride: leg alternation UNCERTAIN leaning FAIL; near leg and near arm both forward in frame 5. Overall walk cycle FAIL; far arm coherent through occluded frames 3, 4, 7. Playback GIFs (8 and 10 fps, 10 loops) saved beside the candidate for a human. Needs: regeneration with consistent arm/leg phase, or owner decision.
- Not started: extractor adaptation for tier sheets, tier frame sets in the gallery, bulk generation (~39 sheet-sets), production integration (needs its own approval).
- Missing animations (never fake): wall-slide, wall-jump, air-dash, double-jump, heal, time-freeze-cast, side idle.

## Image generation capabilities (investigated 2026-12-03, nothing generated, nothing tested)
Local: no GPU (AMD Lucienne iGPU only), no torch/diffusers/ComfyUI/ollama, so no local generation.
Installed connector tools (all paid/credit-based; none verified against this project's quality bar):
| Tool | Reference images | Transparency | Size control | Notes |
|---|---|---|---|---|
| vidIQ `vidiq_image_generate` | yes (URLs / base64 data URIs, up to 10) | `background: transparent` PNG, **gpt_image_2_6 only** | aspect 16:9, 9:16, 1:1 only | 22-28 credits/image; models nano_banana_pro/2_1, gpt_image_2_6, ideogram_4_6 |
| Higgsfield `generate_image` | yes (upload via `media_upload`) | not documented | per model aspect ratios | credits; many models; native GIF/SVG on gpt_image_2_6 |
| Vercel AI Gateway `generate_ai_gateway_image` | no (text only) | png output | `WxH` e.g. 1536x1024 | needs team id + AI Gateway credits; default openai/gpt-image-2 |
| Canva `generate-image` | yes (upload to Canva first) | not documented | aspect enum only | async job |
| Figma `generate_image` | no | not documented | width/height up to 2048 | writes into a Figma file; Figma AI credits |
| Gamma `generate_image` | subject refs only, URLs | no | 5 presets | not suited |
Limitations: unverified multi-reference fidelity (the pilot needs 4-6 attachments), exact pixel size/transparency not guaranteed, every call costs money. Best candidates for a controlled test: vidIQ (references + transparent PNG) and Higgsfield (references). Test only with owner approval of cost; ChatGPT remains the primary generator until a tool passes the pilot acceptance criteria.

## Decisions log
- 2026-12-03 Protagonist = Rebel (Early) + Augmented (Late) with Mid between; "Elias Venn" temporary name; frame-based animation; gallery before replacing production player; originals stay in Downloads.
- 2026-12-03 Full-sheet tier architecture approved; modular layers + chroma key dropped (signature magenta #ff2fb4 sat 88 units from the old #ff00ff key, so keying would eat it).
- 2026-12-03 Sword regenerated as two 1536x1024 2x2 images per tier (768x512 cells, ~400 px character) instead of upscaling the old ~127 px art (3.08x).

## Open decisions / blockers
1. Owner/ChatGPT: play `p1_early_walk_regen3_candidate_playback_8fps_10loops.gif`; given the measured arm pops, regenerate P1 with a consistent contralateral arm/leg phase (or decide to accept).
2. Owner approval needed before any paid generation through connector tools.
3. Failing RUN test ("EXIT HALL (mod kept)") unexplained; Phase 3 uncommitted with no remote; `ART_REQUESTS.md` still says "pixel-art look" (conflicts with the locked direction).

## Next action
Await ChatGPT/owner verdict on `p1_early_walk_regen3_candidate`; re-inspect any further regeneration (all 8 frames at native resolution), then P2.

## P1 regeneration 4 prep (2026-12-03)
- Board v2 `~/Downloads/BORROWED_SECONDS_P1_REFERENCES_v2.png` (1536x2105: top = Early front/side/back turnarounds, bottom = 8-frame choreography diagram; amber = NEAR limbs, cyan = FAR limbs). Diagram also at `assets/art/incoming/pass7/player/pose_refs/walk_choreography_diagram.png`. Previous board untouched.
- Choreography (angles from vertical, forward +): near leg thigh/shin f1 +25/+25, f2 +12/+12, f3 0/0, f4 -15/-30, f5 -25/-50, f6 -10/-60, f7 +10/-20, f8 +22/+10; near upper arm f1..f8 -30,-15,0,+18,+30,+15,0,-15 (forearm +22 forward of upper arm); far limbs = near limbs shifted by 4 frames. Awaiting the generated sheet; inspect all 8 frames and measure every transition (incl. 8->1) before verdict.

- **P1 REGEN 4 (2026-12-03 18:46): `assets/art/incoming/pass7/player/p1_early_walk_regen4_candidate.png` + `_report.md` (+ contact, 12 fps GIF). PENDING HUMAN REVIEW; inspector verdict REJECT.** Delivered 2172x724 with 7x2 = 14 figures (cells ~310x362, figure ~345 px), not 1536x1024 / 4x2 / 8 frames. Design, arm sides and alpha fine. Arm phase still flips in blocks: near arm back only frames 1-3, far arm in front frames 1-3 then behind; jumps at 3>4 (~90 px far arm) and 14>1 (near hand -37 px, 3x typical). Owner decision needed: re-prompt with format enforcement, or accept a 14-frame layout.

- **P1 REGEN 5 (2026-12-03 18:52): `assets/art/incoming/pass7/player/p1_early_walk_regen5_candidate.png` + `_report.md` (+ contact, arms zoom, white check, 8 fps GIF). First sheet in the required format (1536x1024, 4x2, 8). PENDING HUMAN REVIEW; inspector: ACCEPT FOR HUMAN REVIEW (usable, with a known far-arm snap at 3>4 and 8>1, lead-leg alternation unproven, and size/margins to normalise at ingest).** Owner decision: accept as the P1 pilot with this limitation and move to P2, or one targeted retry.

- **P2 prep (2026-12-03):** owner supplied the P2 Mid walk prompt and referred to P1 as the approved Early walk (regen 5 candidate `p1_early_walk_regen5_candidate.png`; known far-arm snap and unproven lead-leg alternation accepted; ingest to normalise size/baseline). P2 reference board: `~/Downloads/BORROWED_SECONDS_P2_REFERENCES.png` (1536x3356: top = Mid front/side/back turnarounds, middle = P1 Early walk sheet as identity reference, bottom = 8-frame walk silhouettes as choreography reference). Awaiting the generated P2 sheet.

- **P2 Mid walk candidate (2026-12-03 18:59): `assets/art/incoming/pass7/player/p2_mid_walk_candidate.png` + `_report.md` (+ contact, arms zoom, white check, 8 fps GIF). Format correct (1536x1024, 4x2, 8). PENDING HUMAN REVIEW; inspector against the P2 checklist: REJECT (far arm changes depth frames 1-3), usable only under an owner waiver as for P1.** Mid design faithful (scarf, plate, canister, medium cyber far arm); near arm correct 8/8. Far arm is in FRONT of the torso in frames 1-3 (explicit rule violated; snaps at 3>4 and 8>1), near-arm hitch at 8>1, toe tips touch the cell edge in frames 1 and 5, size +18%. Lead-leg alternation plausible (frame 1 vs 5 differ 65%), unproven.

- **DECISION (owner, 2026-12-03): P1 Early walk (regen5) and P2 Mid walk accepted as pilot assets; shared far-arm depth snap waived; no regeneration, no further audits. Next: P3 Early sword_light, P4 Mid sword_light, P5 Late sword_light (2 images each, 1536x1024, 2x2 of 768x512). Boards `~/Downloads/BORROWED_SECONDS_P{3,4,5}_REFERENCES.png`; prompts `~/Downloads/BORROWED_SECONDS_PROMPTS/P{3,4,5}_*_sword_light_part{A,B}.txt`. Light check only on arrival; fix problems at integration.**

## Frame-body integration (2026-12-04): PLAYABLE ART PASS 1 (uncommitted, not deployed)
- New: `scripts/frame_body.gd` (painted frame body, visual only), hook in `scripts/player.gd` (`fbody`, `_update_frame_body`, trail follows the painted blade), `tools/frame_test.gd` (suite `frame`, in `test.sh`), `tools/pass7/build_game_frames.py` -> `assets/art/player_frames/` (89 frames, 5 MB, ~256 px stand height, displayed at 100 world px) + `frames.json` (pivots, blade anchors).
- Tier = abilities found (0-1 early, 2-3 mid, 4 late): Early/Mid use the accepted P1/P2 walk sheets (idle + run); Late uses the cleaned Late walk. Every other state uses the existing Late frames: jump/fall = jump, dodge = roll, light = sword_light, heavy = sword_heavy, downstrike = sword_down, hitstun = hit_light, dead = death. Attack frame follows state_time/attack length; hitbox, damage, timing untouched. Puppet is hidden but still runs (fallback: `FrameBody.enabled = false`).
- Tests: frame 18/0, smoke 35/0, region 40/0, combat 79/0, run 107/1 (same pre-existing EXIT HALL failure), economy 4/0, view 9/0, feel 69/0, move 24/0, forgive 35/0, abil 12/0, net 48/0. In-game preview: `docs/art_contact/game_frames_preview.png`.
- Known visual limits (not blockers): Late sword/jump/roll/hit frames are low-res upscales; Early/Mid look only in idle/run (other states show the Late outfit); no landing/pistol/heal frames; sprite hurtbox/hitbox reach not re-tuned to the art.
- Asset utilisation (usable now vs reference): INTEGRATED already = Pass-4 enemy rigs (9), tiles/props/backgrounds/UI/VFX in assets/art/*. READY TO USE next = Enforcer boss/mech frames (14, 33), drone strip (75), scavenger strip (35), operative combat sheet (40), VFX sheets (26, 46, 60 static), backgrounds 38-39/49-54/61/74 (parallax/room bg; need upscale), platform/tileset sheets (11, 13, 17, 43, 55, 83; need cutting), HUD sheet 45 (matte). REFERENCE ONLY = turnarounds/concept/spec boards (9, 40-41 turnarounds, 56-58, 78-80, 81, 1, 0).

## PROTOTYPE 0.1 (2026-12-04): slice build
- Loop verified headless: Safehouse -> RUN DOOR -> expedition (Neon Slums: apartment ... alley ... market ... arena boss) -> combat -> stasis/time drag -> boss -> GRID UPLINK -> mod choice -> EXIT HALL ("PROTOTYPE 0.1 COMPLETE" message from Mara) -> exit door -> Safehouse (cells banked at a terminal) -> run again. Death -> Safehouse "Signal lost", run restarts from the door.
- Bots walked every Slums node (3 seeds) both ways: no stall (alley both directions OK with and without enemies). The 'alley invisible wall' could NOT be reproduced; needs the exact spot/steps from a real play.
- Tests: all suites green except the pre-existing RUN check 'choosing a mod leads to the EXIT HALL' (test taps the panel; the game itself goes boss -> mod -> exit_hall correctly, verified by a direct script). Smoke can fail when run alongside heavy jobs (timing); alone 35/0. Feel breathing check made frame-rate independent (150 samples).
- Web: local export + headless touch test 23/26 (3 fails = foundry.pck not built locally, out of slice scope). Android: release APK 42 MB signed, uploaded: https://drive.google.com/file/d/1nwkAjRovEU5FFqz337Acr59AzbIwdjFW/view (local copy build/borrowed-seconds-release.apk). No phone connected, so no on-device run. Web not published (preview/ship needs owner say-so).
- Frame art preloaded at startup (5 MB). Phase 3 WIP still uncommitted; nothing committed or deployed.

## Prototype 0.1 web preview (2026-12-04)
- Published to `/preview/` only: https://rai515515.github.io/borrowed-seconds-web/preview/ (pages repo commit "Prototype 0.1 web preview"; root untouched, 11 files all under preview/).
- Web saves in /preview/ use localStorage keys `<key>_preview` (read-only fallback to the live save for the first load) - `game.gd::_is_preview`.
- Tests: local export 26/0, live preview 26/0 (touch, joystick, attack/jump/roll/gun buttons, reload persistence, no console errors, foundry.pck mounts).
- Not committed in the game repo. iPhone Safari is untested by me (no device); landscape-only game (portrait shows rotate prompt).

## Gameplay recovery (2026-12-04) — UNCOMMITTED, NOT DEPLOYED
- Root cause (jump): touch taps (60–100 ms) triggered the variable-jump cut (x0.6) -> 38–66 px hop vs 60 px ledge. Physics itself fine (full jump 93 px, ~247 px travel).
- Fix: `scripts/controls.gd` JUMP button + joystick flick use `press_jump(true)` (full jump). Keyboard stays variable. No tuning values changed.
- Animation: `scripts/player.gd` `_update_frame_body` — rise frames 2-5 by upward velocity, fall 6-9, landing crouch 10-11 (0.12 s, visual only). Physics body untouched.
- Web (iPhone landscape, touch): tap 30/60/100 ms -> peak 92/92/93 px (was 38). Jump from x~620 lands on top of the 60 px ledge.
- Known asset limits: early/mid tiers show late-tier costume for jump/attack/roll; idle is one painted frame.

## Jump v2 (branch movement/jump-unify, UNCOMMITTED, undeployed) - 2026-12-04
- Checkpoint commit 591ed82, tag pre-delegation-checkpoint; external backup ~/bs-backups/2026-12-04-155328 (verified).
- Change: keyboard SPACE and touch JUMP button now share one hold-based jump; a tap is floored at ~80 px (Feel.JUMP_MIN_PX = 64
  before cut), hold = 93 px (unchanged, NavCheck-safe). Swipe-up / joystick-flick jumps stay full. Wall/double jump untouched.
- Tests: ./test.sh = same single failure as baseline (run suite: "choosing a mod leads to the EXIT HALL", Phase 3, not touched);
  new suite `jump` 12/12 (fails 4/12 on the old code); move suite assertion updated (min hop 70 px); webtest 26/26 local.
- NOT validated on a real phone yet. Builds: build/borrowed-seconds-debug.apk, build/web (local only).
