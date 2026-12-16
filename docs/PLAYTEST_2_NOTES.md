# BORROWED SECONDS 3D — Playtest 2 notes (16 Dec)

## What Rahul reported (Draft 1, browser twin, laptop)
- Good mechanics.
- Camera continuously blocked by background objects.
- Enemies move the same, repetitive patterns; no bosses.
- Locations look too simple.
- No attributes, power-ups or upgrades.
- Browser twin laggy and getting stuck a lot.

## What the Duet channel measured and built in the cloud (Godot 4.7, lavapipe/llvmpipe CPU rendering)

### Camera blocking (bot plays 150 s, ray camera -> player chest every frame, `tools/camera_check/occl.gd`)
| Setup | Blocked | Arm pulled in |
|---|---|---|
| Draft 1 level + Draft 1 camera | 6.1 % | 22.4 % |
| Level v2 + Draft 1 camera | 3.5 % | 15.6 % |
| Level v3 + camera v2 (CAMERA_BLOCK layer, props split, near-fade 0.8–2.2 m, lock max 6.2, crowd 5.0) | **1.0 %** | **9.1 %** |
`tools/run_tests.sh`: ALL TESTS PASSED with camera v2 + both bug fixes + new level.

### Browser-renderer cost (`tools/perf/rstats.gd`, 1280x720, Compatibility = what the browser twin uses)
| View | Level v2 | Level v3 (sign atlases) | v3 + zone streaming |
|---|---|---|---|
| Arena 1 draw calls / primitives | 213 / 69.9k | 121 / 69.9k | **67 / 29.1k** |
| Arena 2 | 122 / 46.9k | 68 / 46.9k | 49 / 24.4k |
| Arena 3 | 55 / 26.7k | 30 / 26.7k | 30 / 26.7k |
Reading: the browser twin drew the whole street every frame (all six zones visible through the open gates) and paid one draw
per surface per light. Each zone mesh had ~45 surfaces; now ~19. Zone streaming hides zones that can't be seen.
Mobile renderer (main project) at the same views: 9–19 draw calls (it batches better), so the phone build was never the problem.

### Likely causes of "getting stuck"
1. Draft 1 bug: an arena sometimes never starts when you walk in (gates stay shut) — fixed in the verified diff.
2. Arena 1 entrance barrier blocked the way — moved in the level.
3. First-time shader compile stalls in the browser when a new enemy/effect appears — fix: warm-up during loading.
4. Slow frames + several physics steps per frame snowball — fix: max 4 physics steps per frame + physics interpolation.
5. Clockers sometimes stand still (bot saw it) — fix: re-pick a spot after 2 s without progress.

### New art in this pack (all Blender-built, original, on the UAL rig)
Riot Bailiff 2,318 tris · Pinger drone 606 · The Collector (boss) 2,666 · Debtor v3 5,319 · Mission 1 level v3 75k (19.8k of it dressing).
All import cleanly in Godot 4.7 (bones 53 / 0 / 53 / 57, 3 materials each incl. telegraph_glow).
