# The Debtor — hero v2 (detail pass, 2026-12-15)
File: `bs3d_hero_debtor.glb` (+ `.blend`, `debtor_atlas.png`, `debtor_clock.png`, rigged turntable MP4). v1 files are in `v1/`.
Build: `bs3d/scripts/build_debtor.py` → `rig_debtor.py` → `verify_debtor_rig.py --turntable` (also `--lunge`, `--no-coat`).

| Item | v1 | v2 |
|---|---|---|
| Triangles | 3,088 | **4,575** (limit 8,000) |
| Materials (3) | same | `debtor_body`, `debtor_neon` (emissive), `telegraph_glow` (chest clock) |
| Texture | 256² flat colours | **1024² detail atlas** (fabric seams, leather stitching, metal panels + bolts, skin, hair strands, top-light/bottom-dark shading baked in) + 256² clock |
| Bones | 53 UAL | **57 = 53 UAL (unchanged, checked) + 4 coat bones** |

## What changed
- **Hands:** real fingers. Palm + 4 fingers with 3 joints each + 3-joint thumb, each skinned to its own UAL finger bone, so grip/open-hand poses now show.
- **Face:** visible eyes with glowing cyan irises, brows, lower lid line, nose bridge, ears. The magenta visor is pushed up onto the forehead; the half mask still covers mouth/nose.
- **Gear:** leather suspender straps with metal rings, two belt pouches, pocket-watch chain + watch (magenta face), right-thigh holster with the Tick pistol grip, left-wrist time device (cyan screen), lapel buttons, boot straps.
- **Coat bones:** `coat.F.L`, `coat.F.R`, `coat.B.L`, `coat.B.R` (children of `DEF-hips`). The coat skirt is skinned to them. In Godot a small `CoatFollow` script drives them (below). Result: the coat swings with the legs and stops cutting through them in the deep sword lunge (checked in Blender, `Sword_Attack` frames 8–20, with and without).

## Skeleton check
Exported skin compared with `ual1.glb`: all 53 UAL joints present, translation + rotation equal within 1e-4. Extra joints: the 4 coat bones only. Every UAL clip plays unchanged.

## Godot hand-off
- Node path stays `Rig/Skeleton3D/bs3d_hero_debtor` (same pattern as the mannequin's `Rig/Skeleton3D/Mannequin`).
- Sword: `BoneAttachment3D` (bone `DEF-hand.R`) → blade with position `(-0.0088, 0.0611, 0.0004)`, rotation_degrees `(90, 0, 0)`.
- **CoatFollow** (a `SkeletonModifier3D` child of the Skeleton3D), each frame for each coat bone:
  `D = pose_rot(thigh) * rest_rot(thigh).inverse()` then `pose_rot(coat) = Quaternion.IDENTITY.slerp(D, k) * rest_rot(coat)`.
  Pairs and k: `coat.F.L`→`DEF-thigh.L` 0.9, `coat.B.L`→`DEF-thigh.L` 0.75, `coat.F.R`→`DEF-thigh.R` 0.9, `coat.B.R`→`DEF-thigh.R` 0.75.
  Without it the coat hangs from the hips (v1 look; legs poke through in lunges).
- `telegraph_glow` = chest clock (code can pulse it, e.g. charged attack).

## Rough spots
- Fingers are straight and a bit long (UAL hand proportions); fine at game-camera distance.
- Coat follow is rigid (no spring lag). A spring/jiggle later would look nicer.
- Face is simple low-poly; at game-camera distance it reads as eyes + brows + mask.
