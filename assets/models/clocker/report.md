# The Clocker — Region 1 melee grunt (2026-12-15)
File: `bs3d_enemy_clocker.glb` (+ `.blend`, `clocker_atlas.png`, `clocker_screen.png`, turntable MP4, `preview_swipe.png`).
Build: `bs3d/scripts/build_clocker.py [--stills|--turntable]` (builds the mesh and skins it in one go).

| Item | Value |
|---|---|
| Triangles | 1,716 (limit 5,000) |
| Materials (3) | `clocker_body` (1024² detail atlas), `clocker_neon` (cyan accents), `telegraph_glow` (CRT screen + claw blade edges) |
| Rig | Quaternius UAL1 skeleton, 53 bones, identical to `ual1.glb` (checked: 53/53 joints match, no extras). Max 4 bones per vertex |
| Pose / size | T-pose, origin at feet, faces −Y in Blender (= +Z in Godot), 1.79 m tall |
| Node path | `Rig/Skeleton3D/bs3d_enemy_clocker` (same pattern as the mannequin) |

Design (original): a hunched debt-collector drone. Boxy CRT head whose screen shows a red countdown clock (the last seconds wedge in amber), rust work jacket under a gunmetal vest with hazard stripes and a coin slot, coin canister on its back with cyan rings, oversized 3-blade claw on the **right** arm (so the UAL right-hand attack clips swing it), piston shins, hazard toe caps.

Telegraph: everything that should flash before an attack uses `telegraph_glow` — the face screen and the cutting edges of the 3 claw blades. In Godot, give each Clocker its own copy of that material (surface override) and raise `emission_energy_multiplier` (e.g. 1 → 6) and shift emission toward bright red during the 0.6 s swipe / 0.9 s lunge wind-up.

Suggested clips from `ual1.glb`: Idle_Loop (idle), Walk_Loop / Jog_Fwd_Loop (circle / chase), Sword_Attack (swipe; play faster with a forward dash for the lunge), Hit_Chest / Hit_Head (hitstun), Jump_Loop (airborne / juggle), Death01 (death).

Rough spots: thin limbs (stylised); the left hand is a simple fist block; no unique lunge animation (re-uses Sword_Attack).
