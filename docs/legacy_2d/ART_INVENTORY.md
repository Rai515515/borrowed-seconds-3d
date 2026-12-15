# ART INVENTORY (authoritative record, started 2026-12-03)

Source: `~/Downloads/` (originals stay there, never edited or deleted). 84 PNGs dated 12-01..12-03 scanned; Deep Catch / Boxfish ignored.
Already integrated in Pass 3/4 (not re-scanned): `bs_01_style`, `bs3_bg_*` (6), `bs4_*` (17) -> `assets/art/incoming/pass3|pass4`.
Index `#` = row id used in the contact sheets (`docs/art_contact/*.jpg`, label under each image).
**Integration status for every row: NOT INTEGRATED** (nothing copied into the repo yet) unless stated.
All sheets are AI-generated, painted "pixel-mosaic watercolor". Art direction is stated on sheet 57: NEON WATERCOLOR CYBERPUNK.
Verified by viewing: yes for all rows (contact sheets). Frame boxes verified by alpha connected-components only where marked BBOX.

## Duplicates (byte-identical, md5 matched)
8 = 9 (Faction Roster), 43 = 44 (Environment Sprite Sheet), 65 = 66 (Enemy Lineup), 67 = 68 (Energy Effects Pack), 72 = 73 (VFX Attack Sheet).
Use the file without `(1)`. Net unique files: 79. (6 vs 7 "Character Reference Sheet" are different images.)

## Transparency
- Real alpha, subject on transparent: most character/enemy/prop/VFX sheets (alpha mean 0.2-0.6).
- Mostly opaque reference boards (alpha 0.82-0.95, text baked in, reference only): 33, 56, 78, 79, 80.
- Opaque RGB, legit (full backgrounds / UI boards): 0, 1, 38, 39, 45, 48*, 49, 50, 51, 53, 54, 57, 58, 61, 74. (*48 = frame with a flat lavender window that must be keyed out.)
- **Fake background, need matting**: 20 (white), 42 (white checkerboard), 62 (white).
- Baked-in text labels / dark label plates inside the art: 2, 16, 28, 29, 30, 33, 52, 78-80 (animation sheets with labels). Must be cropped per frame, never sliced as-is.

## 1. Protagonist (turnarounds) - 31, 63, 62, 23, 7, 6, 15, 32, 59
| # | File | Content | Notes |
|---|---|---|---|
| 31 | Elias Venn Cyberpunk Character Turnaround | front/side/back, open coat, no scarf, light cyber forearm, bandaged other arm | **REBEL** (early) |
| 63 | Neon Wasteland Protagonist Turnaround | 4 views, same as 31 + 3/4 | REBEL |
| 23 | Cyberpunk Trenchcoat Character Turnaround | Rebel + scarf + small shoulder plates + backpack canister | MID |
| 62 | Neon Wastelander Cyberpunk Turnaround | scarf, pauldrons, full cyber arm, glowing boots | **AUGMENTED** (late). White bg, needs matte |
| 7 | Cyberpunk Character Reference Sheet | Rebel 3/4 + back + cyber arm + head | REBEL detail |
| 6 | Cyberpunk Character Reference Sheet(1) | 20 head angles, expressions, mask / hood / goggles variants, hair | face/hair canon |
| 15 | Cyberpunk Prosthetic Arm Reference Sheet | arm in 3 upgrade tiers, hands, gauntlet parts | upgrade overlay source |
| 59 | Neon Time Gauntlet Concept Sheet | gauntlet activation stages, exploded parts, circular details | time-power FX/UI source |
| 32 | Elias Venn Cyberpunk Consistency Sheet | **EARLY (Act I) / MID (Act II-IV) / LATE (Act V-VI)** turnarounds, silhouettes, palette, proportions | the progression spec |

**Canonical protagonist (proposal, needs your OK):** face, hair, scar, ear-implant from 6/32; body = 32's three tiers.
Tier 1 = Rebel (31/63/7), tier 2 = Mid (23, 32 middle), tier 3 = Augmented (62, 32 late, arm tiers from 15, gauntlet from 59).
Name stays "Elias Venn" (temporary).
**Finding:** every gameplay animation sheet below is drawn in the Augmented/late outfit (scarf + pauldrons + cyber arm). Tier 1 and 2 animations do not exist. Options: regenerate sheets per tier, or composite tier looks as overlays on a base. Needs a decision.

## 2. Player animation sheets (frame-based plan)
| # | File | Size | Frames (visual) | BBOX check | Verdict |
|---|---|---|---|---|---|
| 10 | Cyberpunk Idle Animation Sprite Sheet | 1774x887 | 16 = 2 rows x 8, **front-facing** | 16 blobs, cells ~221x443, regular grid | usable as "settle/idle fidgets", but front view; the game needs a SIDE idle |
| 24 | Cyberpunk Walker_ Neon Purple Walk Cycle | 2172x724 | 8, side | 7 blobs (frames 1+2 merged by cape) | usable; frames drift, needs foot anchoring |
| 18 | Cyberpunk Runner Animation Sprite Sheet | 2172x724 | 12 = 2 x 6, side | 12 blobs, ~300-400 x 330-360 | usable; irregular bounds |
| 4 | Cloaked Warrior Jump Animation Sprite Sheet | 2172x724 | 12 = 2 x 6: crouch, launch, rise, apex, fall, brace | 12 blobs | usable; split into jump_up / fall / land-brace |
| 25 | Cyberpunk Warrior Landing Animation Sprite Sheet | 2172x724 | 8 incl. dust | blobs merge (dust/cape) -> **fixed cells + trim**, verify per frame | usable with care |
| 16 | Cyberpunk Roll Animation Sprite Sheet | 2172x724 | 12 labelled poses + 12 afterimage VFX (separate row) | labels baked in | crop labels; VFX row = separate layer |
| 2 | Chrono Blade Attack Animation Sheet | 2172x724 | light 8, heavy 8, upward 8, downward strike 8, charged 10, + attack VFX column | labelled rows | covers light/heavy/up/down/charge |
| 52 | Neon Pistol and Scattergun Combat Sprite Sheet | 2172x724 | pistol 8, scattergun 8, + muzzle/shell VFX | labelled | pistol yes; scattergun = future weapon |
| 29 | Elias Impact and Recovery Sprite Sheet | 2172x724 | light hit 9, heavy hit 9, knockback 9, ground recovery 9 (with i-frame ghost) | labelled | covers hurt/knockdown/get-up |
| 30 | Elias Timebound Defeat and Respawn Sheet | 2172x724 | death 8, time disintegration 6 (VFX), respawn 8 | labelled | covers death + respawn |
| 28 | Elias Cyberpunk Animation Reference Sheet | 1774x887 | coat motion strip (idle/walk/run/jump/fall/land/attack/recover), straps, hair, arm, gauntlet-charge 6 | reference | **side idle pose** here; gauntlet charge for time power |

**Grid verdict:** frame boxes are NOT uniform. Each sheet needs its own manifest: per-frame source rect (blob bbox), pivot at the feet, common canvas, a verified foot baseline. No uniform-grid slicing.
**Missing for the ability set** (see ART_REQUESTS.md, rewrite prompts for watercolor not pixel art): wall-slide, wall-jump, air-dash, double-jump, heal channel, time-freeze cast, mantle/ledge, side idle loop, scattergun is optional.

## 3. Enemies and boss
Existing 9 enemies (collector, runner, guard, sniper, bomber, riveter, drone, enforcer, clockmaker) use Pass 4 cut-out rigs. New Region-1 roster has 6 + boss. Mapping to existing ids is an ASSUMPTION: Operative~sniper/guard, Street Fighter~runner, Scavenger~riveter, Drone~drone, Heavy Enforcement Machine~guard/enforcer elite, Time-Corrupted Human~collector/clockmaker.
| # | File | Content | Verdict |
|---|---|---|---|
| 9 | Cyberpunk Faction Roster | all 6 enemies side by side | reference |
| 65 | Neon Watercolor Cyberpunk Enemy Lineup | same, alt poses | reference |
| 47 | Neon Enemy Archetypes Concept Sheet | stagger / recoil / damaged / defeat poses per enemy | hit-reaction frames source |
| 56 | Neon Slums Enemy Asset Reference Sheet | production inventory: required animations per enemy, gaps list | **spec** (opaque, text) |
| 41, 40 | Meridian Operative turnaround / combat sheet (8 poses incl. alert, aim, fire, turn) | frames source |
| 19, 5 | Street Fighter turnaround+parts / animation poses (6 views, 2 attack poses) | poses, not a clean strip |
| 36, 35 | Scavenger turnaround+parts / pose strip (hammer idle, walk, swing...) | strip, 8 poses |
| 21, 75 | Drone concept parts / action strip (hover, bank, fire, dash trail, death) | strip |
| 81 | Time-Corrupted Human concept | reference only, no animation |
| 37, 34 | Industrial Mech concept + modular parts (37 = separable parts, good rig source) / Enforcer Mech Concept | parts |
| 14 | Cyberpunk Mech Attack Animation Sheet | heavy mech: wind-up, lunge, ground impact, recover, stagger, exposed core (6) | mini-boss frames |
| 33 | Enforcer Boss Animation Pose Reference | 8 states: idle, advance, lock-on, anticipation, attack, recover, stagger, defeat | boss spec (text boards, opaque) |
| 78 | Enforcer Combat Design Sheet | **3 phases**: ranged suppression, heavy close-range slam, area-control pulse; telegraphs + punish windows | boss design |
| 79, 80 | Enforcer Construction / Production Reference | weak points (exposed chrono-core, shield, joints), damage states | boss design |
No enemy has a full loop set (walk/attack/hurt/death) yet; Operative, Scavenger, Drone, Mech have partial strips.

## 4. Environments
| # | File | Size | Use |
|---|---|---|---|
| 38 | Meridian Checkpoint in the Neon Slums | 2172x724 | room bg (gate / security) |
| 39, 51, 61 | Meridian Neon Cityscape / Megacity in the Mist / Neon-Washed Skyline | 2172x724 | far parallax (no ground) |
| 49 | Neon Industrial Runway Alley | 2172x724 | room bg |
| 50, 74 | Market Slum Cityscape / Rainy Neon Market Street | 2172x724 | room bg (market) |
| 53 | Neon Reactor Tunnel in the Rain | 2172x724 | room bg (Foundry-like) |
| 48 | Neon Industrial Frame with Magenta Glow | 2172x724 | foreground frame, **window area must be keyed out** |
| 54 | Neon Slums Beneath Meridian | 1774x887 | hub / safehouse candidate |
| 57 | Neon Slums Environment Consistency Sheet | 1536x1024 | **art bible source**: colour split, materials, layering L1-L5 |
| 58 | Neon Slums Material Reference Board | 1536x1024 | reference |
Problem: 3:1 (2172x724) vs the game's wide rooms (ART_REQUESTS wants 3840x1800); needs upscale (and tiling or seam extension). Most have no separate layers: far layers (39,51,61) are fine for parallax, ground-level ones must be split by hand or painted over.

## 5. Tiles, platforms, props, interactables
11 Industrial Platform Asset Sheet (rails, stairs, ladders, pipes), 83 Platform Asset Sheet, 13 Industrial Tileset Sheet, 17 Rooftop Asset Collection, 43 Environment Sprite Sheet (big mixed kit), 55 Slums Asset Sheet (safehouse interior set, bed, terminals, posters), 82 Machinery Asset Sheet, 20 Street Props (signs, awnings, lamps; **white bg**), 12 / 22 Terminal sheets (maintenance, locked door, power switch, grid panel, time console, broken; each inactive+active), 77 Hazard Devices (saw, crusher, piston, spikes, arm, electrical; each 2 states), 76 Pickups (health, time capsule, ammo, chip, crystal).
Use: hub props (rest terminal ~ 22 time console), traps (77), run props, pickups (76). Alpha present, all need per-object cutting (manifest of rects).

## 6. VFX
3 Chrono Blade Concept (weapon variants), 26 Combat VFX (parry, dodge, crit, temporal), 27 Weather (rain, fog, smoke, light shafts, embers), 42 Chrono Blade Effect (**checkerboard bg**), 46 Temporal VFX, 60 Time Magic VFX, 64 Chrono VFX (small icons/slashes), 67 Energy Effects, 69 Impact VFX, 70 Sci-Fi VFX (muzzle, shotgun), 71 Time Transfer (time-chest open/close, drain beam), 72 VFX Attack Sheet.
Static sprites per effect, not frame strips. Animate in Godot (scale/fade/rotate), do not expect frame sequences.

## 7. UI
0 Combat Art Reference & Asset Inventory (spec of what is missing), 1 Gameplay UI Concept (mobile landscape layout), 45 HUD Asset Sheet (health, time bar, ammo, ability icons, interact, boss bar; opaque, dark bg -> needs matte/cut), 59 gauntlet (above).

## Gaps (need generating or deciding)
Tier 1/2 player animation sets; side idle; wall-slide/wall-jump/air-dash/double-jump/heal/time-freeze cast; enemy full loops; boss phase frames; ability icons (45 has 4: dodge, time slow, chrono blade, pistol); backgrounds for the 3 placeholder biomes and 10 hub rooms.

## Integration plan (no changes made yet)
1. You confirm: canonical protagonist + tier handling, and that I may copy the chosen sheets into `assets/art/incoming/pass7/`.
2. Per sheet: matte if needed, extract frames (manifest with source rect, pivot, trim), common canvas, save as WebP/PNG atlas + `.json` manifest.
3. Dedicated animation gallery scene first (`scenes/anim_gallery.tscn` + test): plays every animation, checks foot baseline jitter, size consistency, and that hitboxes (`player_tuning.tres`) are unchanged. Only then swap the player presentation.

## Pass 7 Phase 1 status (2026-12-03)
Everything below lives in `assets/art/incoming/pass7/player/` (Godot ignores it via `incoming/.gdignore`; dev tools load the files directly).
Pipeline: `tools/pass7/extract.py` (cut + clean + manifests), `finalize.py` (scale, defects, index, source-sheet copies), `tiers.py` (tier turnarounds), `verify.py` (acceptance checks). Originals in `~/Downloads` were only read.

| Animation | Source rows (#) | Frames | Max frame px | Scale to idle | Status |
|---|---|---|---|---|---|
| idle_front | 10 | 16 | 209x427 | 1.0 | extracted, front-facing only |
| walk | 24 | 8 | 346x604 | 0.72 | extracted |
| run | 18 | 12 | 370x333 | 1.03 (provisional) | extracted |
| jump | 4 | 12 | 350x345 | 1.0 (provisional) | extracted |
| landing | 25 | 8 | 311x458 | 0.93 | extracted (dust baked in) |
| roll | 16 | 12 | 194x364 | 1.17 | extracted, labels erased |
| roll_afterimage_vfx | 16 | 12 | 199x234 | 1.17 | extracted, frames 1-2 seam-clipped |
| sword_light / heavy / up / down | 2 | 8 each | ~190x127 | 3.08 (low-res source) | extracted; heavy[4] feet cut by row edge |
| sword_charged | 2 | 10 | 145x115 | 3.08 | extracted, slash arc merged into body |
| pistol | 52 | 8 | 209x299 | 1.43 | extracted, labels erased |
| hit_light / hit_heavy | 29 | 9 + 9 | 193x185 | 2.35 | extracted |
| knockback, getup | 29 | 9 + 9 | 243x166 / 179x173 | 2.35 / 2.47 | extracted (getup has cyan i-frame ghost baked in) |
| death | 30 | 8 | 297x222 | 1.92 | extracted; time-disintegration VFX row NOT extracted |
| respawn | 30 | 8 | 215x204 | 2.09 | extracted; frames 0-3 are materialise VFX with the body inside |

Per-animation manifests: `manifests/<name>.json` (source image, frame count, per-frame src rect / size / pivot / duration, direction, loop, proposed fps, scale, defects, integration status) + `manifests/index.json` (all animations + missing registry).
Missing (NOT provided, not fabricated): wall_slide, wall_jump, air_dash, double_jump, heal, time_freeze_cast, idle_side (side idle loop).
Not extracted on purpose (separate VFX layers, not requested): sword attack VFX column, pistol/scattergun muzzle VFX, scattergun sequence (sheet 52), death time-disintegration row.
Copied source sheets (`sheets/`): 10 animation sheets + 3 tier turnaround sheets (31, 23, 62). Tier crops: `tiers/*.png` (9 files). Tier investigation: `docs/PLAYER_TIERS.md`.
Rows 6, 7, 15, 32, 59 etc. (head, arm, gauntlet references) stay in Downloads: reference only, not copied.
All other inventory rows (enemies, boss, environments, props, VFX, UI): NOT integrated, not copied yet.
Integration status of every animation: **not integrated into the production player** (awaiting your approval after gallery review).

## Pass 7 Phase 2 status (2026-12-03): protagonist reconstruction
Decisions: shared Rebel base + modular equipment layers; sword regenerated at higher resolution.
**No new art exists yet.** Claude cannot paint frames; route chosen = you generate from `docs/PASS7_PHASE2_PROMPTS.md`.
Built and tested (on synthetic stand-in data only, nothing synthetic is kept in the repo):
- `tools/pass7/layers.py` ingest / verify: regular-grid cutting, keyed-silhouette registration (recovered a deliberate 9x7 px off-register to +-1 px), shared canvas + pivot per animation, checks for continuity, ground contact, alignment, tier silhouette difference (caught identical Early/Mid silhouettes), haze, edge touching.
- Gallery: tier selector, per-layer toggles, three-tier compare on the SAME animation, loads `layers/` when present (`--layers-root=` for tests). Phase-1 gallery and manifests backed up in `docs/backup_phase1/`.
Pending your art: checkpoint A (13 turnaround images), then pilot walk + sword_light, then the other 16 animations.

## Pass 7 Phase 2 preparation status (prompt pack + pose references)
- `docs/PASS7_PHASE2_PROMPTS.md` completed: 12 checkpoint prompts (section 4), pilot prompts for `walk` and `sword_light`, 12 sheet prompts each (section 6), exact repo-relative reference paths. Regenerable via `tools/pass7/promptgen.py`. Previous version: `docs/backup_phase1/PASS7_PHASE2_PROMPTS.v1.md`.
- Checkpoint count corrected 13 -> 12 (1 shared base `cpA_base.png` + 11 keyed layers). One image per checkpoint, no grids.
- Pose references: `assets/art/incoming/pass7/player/pose_refs/pose_<anim>.png` (18 strips, built by `tools/pass7/poserefs.py` from the cleaned Phase-1 frames; flat #0b0f1a background, no text). Pose only: old Late outfit; sword rows low-res; `pose_sword_heavy.png` frame 5 has the known cut-off feet (prompt tells the generator to show both feet).
- Keyed-colour risk found: `layers.py` strips anything within colour distance 110 of #ff00ff, which includes the style block's magenta accent #ff2fb4. Keyed prompts therefore forbid magenta/hot pink in the piece (the Late coat uses crimson/rose instead of pink-magenta). Glow layers (fx_t*) may still blend with the key: first pilot test.
- Still no generated art. No production, combat or movement changes. Nothing committed.

## Pass 7 Phase 2 architecture change (approved) and pilot preparation
- Architecture: complete per-tier animation sheets (Early new, Mid new, Late existing; sword regenerated). The 12-layer modular plan and ALL chroma keying are dropped. Old packs kept: `docs/backup_phase1/PASS7_PHASE2_PROMPTS.v1.md`, `...v2_modular_12layer.md`. `tools/pass7/layers.py`, `tools/pass7/promptgen.py` dormant, unchanged.
- `docs/PASS7_PHASE2_PROMPTS.md` rewritten: locked designs, 5 pilot prompts (Early/Mid walk; Early/Mid/Late sword_light, sword as two 1536x1024 2x2 images), exact references, acceptance criteria, bulk plan (~39 sheet-sets).
- New references: `assets/art/incoming/pass7/player/pose_refs/silhouette/pose_{walk,sword_light}_sil.png` (built by `tools/pass7/pilotrefs.py`).
- Audit data point: signature magenta is #ff2fb4 (palette/scripts); the old #ff00ff key sat 88 units from it. No art generated yet.

## P1 Early walk candidate (2026-12-03): PENDING HUMAN REVIEW
- Source (untouched): `~/Downloads/Watercolor Cyberpunk Walking Sprite Sheet.png`; candidate copy `assets/art/incoming/pass7/player/p1_early_walk_candidate.png` (+ `_contact.png`, `_white_check.png`, `_report.md`). 1536x1024 sRGB RGBA, genuine alpha, 4x2 cells of 384x512, 8 frames, faces right.
- Defects: near/far arms swapped vs the locked design (metal vambrace on near arm; bandaged glove on far arm); figure 455-479 px vs ~400; feet baseline drift 8 px; head/foot/left margins <24 px in 3 frames; alpha haze 1-13 on 18% of pixels. Inspector verdict REJECT AS-IS; not approved, not integrated.

## P1 Early walk REGEN candidate (2026-12-03 18:20): PENDING HUMAN REVIEW (inspector: REJECT)
- Source (untouched): `~/Downloads/Watercolor Cyberpunk Walk Cycle Sprite Sheet.png`; candidate `assets/art/incoming/pass7/player/p1_early_walk_regen_candidate.png` (+ `_contact`, `_arms_zoom_3x`, `_white_check`, `_preview_raw.gif`, `_report.md`). 1536x1024 sRGB RGBA, genuine alpha (64.7% zero, 7.7% haze 1-13, max 254), 4x2 of 384x512, 8 frames, faces right.
- Arm sides now correct in 8/8 frames. Defects: near wrap reads as metal plates; far cyan = blocks; far arm hidden in frames 7-8; single-step cycle, one-sided arm swing; height 454-466 (spec ~400), feet y 482-489 (spec 440), margins <24 in 6 frames. Previous rejected candidate retained.

## P1 Early walk REGEN 2 candidate (2026-12-03 18:27): PENDING HUMAN REVIEW (inspector: REJECT, closest so far)
- Source (untouched): `~/Downloads/Elias Venn Rebel Walk Cycle.png` (+ identical duplicate `(1)`); candidate `assets/art/incoming/pass7/player/p1_early_walk_regen2_candidate.png` (+ `_contact`, `_arms_zoom`, `_white_check`, `_preview_raw.gif`, `_report.md`). 1536x1024 RGBA, genuine alpha (68.4% zero, haze 4.4%, max 254), 4x2 of 384x512, 8 frames, faces right.
- Defects: far hand organic fingertips; near wrap plate-like (borderline); one-sided arm swing; leg alternation unverified; height 453-460, feet y 480-488; margins <24 in frames 1 and 5.

## P1 Early walk REGEN 3 candidate (2026-12-03 18:33): PENDING HUMAN REVIEW (inspector: ACCEPT FOR HUMAN REVIEW, conditional)
- Source (untouched): `~/Downloads/Watercolor Cyberpunk Walking Cycle.png`; candidate `assets/art/incoming/pass7/player/p1_early_walk_regen3_candidate.png` (+ `_contact`, `_arms_zoom`, `_white_check`, `_preview_raw.gif`, `_report.md`). 1536x1024 RGBA, genuine alpha (50.1% zero, haze 19.2%, max 254), 4x2 of 384x512, 8 frames, faces right.
- Arms correct in 8/8 frames (far hand partly hidden in 3, 4, 7); Early design intact; #ff2fb4 retained. Open: playback check, arm-swing flips, height 467-474, feet y 485-491, margins <24, haze clamp at ingest.

## P1 Early walk REGEN 4 candidate (2026-12-03 18:46): PENDING HUMAN REVIEW (inspector: REJECT)
- Source (untouched): `~/Downloads/Watercolor Cyberpunk Walk Cycle Sprite Sheet(1).png`; candidate `assets/art/incoming/pass7/player/p1_early_walk_regen4_candidate.png` (+ `_contact`, `_preview_raw_12fps.gif`, `_report.md`). 2172x724 RGBA genuine alpha, 7x2 = 14 figures (spec was 1536x1024, 4x2, 8). Arm-phase pops at 3>4 and 14>1 remain.

## P1 Early walk REGEN 5 candidate (2026-12-03 18:52): PENDING HUMAN REVIEW (inspector: ACCEPT FOR HUMAN REVIEW, usable with known defect)
- Source (untouched): `~/Downloads/Elias’s Cyberpunk Walk Cycle.png`; candidate `assets/art/incoming/pass7/player/p1_early_walk_regen5_candidate.png` (+ `_contact`, `_arms_zoom`, `_white_check`, `_preview_8fps.gif`, `_report.md`). 1536x1024 RGBA genuine alpha, 4x2 of 384x512, 8 frames, faces right.
- Known: far arm snaps front/back at 3>4 and 8>1; lead-leg alternation unproven; figure 467-479 px, feet y 484-494, side margins 4-9 px in frames 4, 5, 8; haze 5.8%.

## P2 Mid walk candidate (2026-12-03 18:59): PENDING HUMAN REVIEW (inspector: REJECT against the P2 checklist; usable only under owner waiver of the far-arm rule)
- Source (untouched): `~/Downloads/Cyber-Steampunk Wanderer Walk Cycle Sprite Sheet.png`; candidate `assets/art/incoming/pass7/player/p2_mid_walk_candidate.png` (+ `_contact`, `_arms_zoom`, `_white_check`, `_preview_8fps.gif`, `_report.md`). 1536x1024 RGBA genuine alpha, 4x2 of 384x512, 8 frames, faces right.
- Known: far arm in front of the torso in frames 1-3 (snap at 3>4, 8>1); near-arm hitch at frame 8; toe tips at cell edge in frames 1, 5; figure 472-475 px, feet y 489-492; haze 7.0%.
