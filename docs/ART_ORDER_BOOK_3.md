# BORROWED SECONDS 3D: ART ORDER BOOK 3, "PEOPLE" (25 Dec 2026)

**For:** Claude Duet. **Owner:** Rahul. Models only: no game code, no story, no UI.
**In one line:** the machines are fine, the humans are not. Rebuild the humans on a real human body, starting with one test: Mara.
Rules of Order Book 1 still count (scale, 53/57-bone skeleton, export, file names). **Where this book differs, this book wins.**

## 1. What is wrong (checked close up in the game)
| Fault | Where | Why it happens |
|---|---|---|
| Pointed spikes on both shoulders | Every human | The arm is a separate tube. It fits in T-pose, but in the game the arms hang down and its open end turns up |
| Chest is a barrel, no waist, no collarbone, neck is a pipe | Every human | Body built from stacked rings |
| Hands: thin fingers pinched into a ring | Mara, Ilse, Oru, Tansy, Marrow | No palm, no thumb base |
| Face: two dots, a wedge nose, no eyelids or lips | Everybody except Dexter | Painted on, not modelled |
| Cloth looks like grey felt, with a stripe down the middle | Everybody | Noise in the normal map, seam in front |
| Hair is a helmet | Mara, Ito, Orin, Oru | One shell |

The old limit of 5,000 triangles caused part of this. **That limit was my mistake and is gone.**

## 2. How to build a person now
**2.1 Start from a finished human, never from tubes.** Use **Quaternius "Universal Base Characters" [Standard]**: free, CC0, about 13,000 triangles each, made for the same animation library as our clips. Rahul puts the zip into the Drive folder "2 Art packs (from Duet)". The free version holds 2 bodies and 5 hairstyles: that is enough, **buy nothing**. Broad, old, thin and child builds are made from these two by moving points. If the zip is missing or the bodies cannot be used, stop and tell Rahul; do not go back to tubes.
**2.2 Do not remodel** its shoulders, torso, hands, eyes or face topology. Change people only by moving existing points (proportions, nose, jaw, cheeks, age).
**2.3 Our skeleton stays.** Final file: our `Rig`, 53 bones (57 where the old file has coat bones), same names, same rest pose. If the pack's bones have other names, make one name map, rename the vertex groups, move the mesh into our rest pose, then bind. Fingers go to our finger bones. Do this once and reuse the map for everybody.
**2.4 Clothes grow out of the body.** Copy the body surface under the garment, push it out 1 to 2.5 cm, then shape it. It keeps the body's weights, so sleeves stay on shoulders. Sleeve and chest are **one connected piece**. Model the real folds (armpit, elbow, waist, knee). Delete skin that is fully covered.
**2.5 Hair:** take the nearest of the 5 styles and reshape it, or build new clumps the same way. Clear direction, no helmet.
**2.6 Surfaces:** no noise in normal maps. Cloth = big folds plus a fine weave you only see up close. Seams at the sides, not down the middle. Skin: warm cheeks, nose and knuckles, lips a little darker, soft shadow under the brow.
**2.7 Look:** a good modern action game on a phone. Stylised, adult, attractive proportions, clean shapes. Not photoreal, not a toy. **Keep each person's clothes, colours, gear and height (2 cm either way) from the old file.** Players must recognise them.
**2.8 Two materials for people:** `<name>_skin` (skin, eyes, hair) and the old clothes material, name unchanged. The game now paints coat colours on the clothes only.

| Who | Triangles, at most | Textures |
|---|---|---|
| Dexter | 22,000 | 2048 |
| Mara, Orin, Frank | 20,000 | 2048 |
| Ito | 16,000 | 1024 |
| Other named people | 12,000 | 1024 |
| Citizens | 9,000 | 1024, shared by all four |

## 3. THE TEST: Mara only. Do this now, then STOP
**File:** `assets/models/npc_mara_real/bs3d_npc_mara_real.glb` · 53 bones · materials `mara_real_body`, `mara_real_skin` · height as now.
**Why her:** bare shoulders, bare hands, close-ups in every cutscene. If she works, everybody works.
- Woman, mid 20s, slim and strong, female base. Quick, amused look: one corner of the mouth up, awake eyes.
- Chin-length black bob with a fringe, 10 to 16 clumps, a few loose strands.
- White sleeveless work top that follows the body, small folds at the waist. Blue overalls with the sleeves tied round the hips: a real knot, cloth with weight. Magenta scarf at the neck. Tool belt with two pouches and a spanner. Brown work boots. Small wrist clock on the left wrist. Oil smudges on both forearms.

**She passes only if all six are true.** Look at your own pictures before you send them:
1. Arms hanging down (`Idle_Loop`, first frame): shoulders are round from front, side and back. No spike, gap or step.
2. Collarbone, waist and shoulder blades can be seen in plain grey, without textures.
3. Hands: palm, thumb base, four separate fingers. Relaxed in `Idle_Loop`, not a ring.
4. Eyes are balls behind eyelids, with iris and highlight. Lips and nostrils are modelled.
5. No felt, no stripe down the front, no hair helmet.
6. In `Idle_Loop`, `Idle_Talking_Loop`, `Walk_Loop`, `Jog_Fwd_Loop` nothing pokes through.

**Send exactly this, nothing more (saves usage):** the `.glb`, the checker line, and **one** picture with four views, all with arms down: face at 0.6 m, both hands, full front, full back.
No turntable, no old/new comparison, no long report, no other character.
**STOP. Wait for Rahul's OK.** One round of fixes is planned, not more: if check 1 or 4 fails twice, write down why and stop.

## 4. After the OK, one wave at a time. ON HOLD until Rahul pastes the wave
| Wave | Who | Saves work because |
|---|---|---|
| 1 | Dexter (`bs3d_hero_debtor`, keep all 69 bones, coat, visor, mask, chest clock), Frank (`bs3d_boss_pawnbroker`), Orin, Ito | Same base map and same skin texture method as Mara. Then **Echo = the new Dexter with other textures**, and the girl of the roof memory = Mara, younger |
| 2 | Wen, Nilo, Oru, Ilse, Marrow, Tansy, the clerk | Each is a base plus one outfit |
| 3 | Four citizens (one body each, one shared texture), Harbourmaster | - |
| 4 | Machines, only if Rahul still wants it: Deckhand and Winder first (they look like toys) | The rest stays |

**Frank's secret:** his face shows Dexter's nose, jaw and brow, aged. Never write why, in any file name, texture or report.

## 5. Lines for the checker
```python
 "bs3d_npc_mara_real": ch(20000, ["mara_real_body", "mara_real_skin"], UAL, (1.65, 1.85)),
```
Texture limit: replace `lim = 2048 if im.startswith("env_facade") else 1024` with
```python
lim = 2048 if im.startswith(("env_facade", "mara_real", "debtor", "orin", "pawnbroker", "echo")) else 1024
```
