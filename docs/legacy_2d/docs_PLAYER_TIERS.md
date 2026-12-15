# Player visual tiers: investigation (Pass 7 art, 2026-12-03)

Tiers (from `Elias Venn Cyberpunk Consistency Sheet`): 1 EARLY / REBEL (open coat, light cybernetic forearm), 2 MID (scarf, light plates, intermediate arm), 3 LATE / AUGMENTED (scarf, pauldrons, full cybernetic arm, advanced Time Gauntlet, glowing boots).
Real turnaround art for all three: `assets/art/incoming/pass7/player/tiers/{rebel,mid,late}_{front,side,back}.png` (late matted from white).

## Question: can the supplied (Late-only) animation sheets be split into equipment layers?
Tested on idle, walk and sword frames.

| Candidate layer | Result |
|---|---|
| Amber emissive (gauntlet ring, vials, blade glow) | **Separable by colour class.** 1.6-3.6% of the pixels. Works as a runtime shader (gallery "Amber" toggle). Removing it changes the look only slightly. |
| Cyan implants (arm tubes, boot lights, temple implant) | **Separable by colour class.** 0.1-0.4% of the pixels. Same: subtle. |
| Scarf | NOT separable. Same pink-magenta family as the coat/cape and drawn over neck and jaw; nothing is painted underneath. |
| Pauldrons + chest straps | NOT separable. They are painted over the shoulders, upper arms and torso; the anatomy underneath (shirt, bare shoulder in the Rebel) does not exist in these sprites. |
| Full cybernetic arm | NOT separable. It replaces the arm; the Rebel has a bandaged organic arm plus a light vambrace. Different silhouette. |
| Coat / cape | NOT separable. Late coat is more tattered and flares differently from the Rebel open coat. |

Conclusion: colour layers do **not** make the tiers distinguishable (silhouette and costume stay identical, see gallery "tier compare").
Cutting equipment out of these sprites would leave holes where the occluded body is missing.

## Reconstruction required (no extra full animation sets generated)
1. **Shared base body:** one bare "Rebel" body per animation clip, redrawn for the same frames (idle_side, walk, run, jump, landing, roll, sword x5, pistol, hit, knockback, get-up, death, respawn). Same poses, pivots and frame counts as the extracted Late frames, so manifests carry over unchanged. This is the one unavoidable big job.
2. **Equipment overlay layers drawn per frame on a transparent canvas, same rect as the base frame:** forearm tier 1/2/3 (+ gauntlet glow), scarf, pauldrons + straps, boots detail, coat variants (open / tattered). Tier look = base + the set of layers for that tier.
3. Cheapest alternative that still shows progression: keep the Late frames as the only animated look, show tier progression as the arm/gauntlet overlays + pauldron/scarf pop-in on a shared base, and use the three turnarounds only in menus/hub. Needs your decision before any generation.
4. Missing animations (wall-slide, wall-jump, air-dash, double-jump, heal, time-freeze cast, side idle loop) should be requested once, on the shared base, with overlay layers.

Status: NOT started (no art generated). Gallery shows Early/Mid as "derived, approximate"; only the turnaround references are real tier art.
