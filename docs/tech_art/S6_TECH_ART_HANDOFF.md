# Sprint S6-A: mobile technical art (31 Dec 2026)

Branch `stabilisation/s6-technical-art`, from `5bec284bc6e71e2a07a28b0cc3d2efd7419de531`. Not merged. main untouched.

## Result
| | before | after | how measured |
|---|---|---|---|
| Texture memory, profiler scene (Mission 1, arena 3, 6 enemies) | 561.4 MB | **159.0 MB** | engine counter, Mobile renderer |
| Same scene, Compatibility renderer (the one that gave S5's 475) | 494.6 MB | **138.7 MB** | engine counter |
| Total video memory, profiler scene, Mobile | 655.0 MB | 252.6 MB | engine counter |
| Debug APK | 251.7 MB | **167.5 MB** | real exports (arm64, signed), not estimates |
| All 622 textures at once (no place loads all) | 1305.7 MB | 312.6 MB | size of each imported image |

Targets: under 300 (minimum), 250 (preferred), 180 (stretch): **all met in every location measured**.

All runtime figures come from a desktop software GPU (llvmpipe). **Nothing was run on a phone.**

## Texture memory by location (MB, Mobile renderer, 1280x720)
| place | before | after | place | before | after |
|---|---|---|---|---|---|
| hub | 385.5 | 118.1 | m06 | 288.8 | 121.8 |
| low_tide | 295.0 | 115.2 | m07 | 232.2 | 108.2 |
| winders_row | 316.9 | 117.1 | m08 | 302.8 | 120.3 |
| overtime | 165.0 | 96.5 | m09 | 294.5 | 123.0 |
| m01 | 561.4 | 159.0 | m10 | 286.2 | 117.9 |
| m02 | 254.5 | 117.0 | m11 | 282.5 | 113.0 |
| m03 | 312.5 | 123.7 | m12 | 237.8 | 108.8 |
| m04 | 270.2 | 119.0 | | | |
| m05 | 243.8 | 109.3 | | | |

Places were measured at their first arena with 6 enemies spawned. Boss fights were not measured separately.

## What caused it
1. **No texture was GPU-compressed.** All 622 were imported "lossless", which unpacks to full RGB(A) on the GPU.
2. **The reflection cache was sized for 64 probes.** The game has at most 6 (all in Mission 1). This alone held about 210 MB.

Measured one at a time in the profiler scene: cache change only 561 -> 351 MB; compression only 561 -> 369 MB; both 159 MB.

## What changed
| change | detail |
|---|---|
| 390 `.import` files | Basis Universal (small in the APK, unpacks to a GPU format), mipmaps on, `_normal` files flagged as normal maps |
| 159 of them | imported at 256 or 512 px where shrinking changes no channel by more than 4/255 RMS. Dexter and sign/print atlases kept full size |
| `project.godot` | `reflections/reflection_atlas/reflection_count=8` |
| `tools/art/mobile_textures.py` | applies these rules; `--check` fails if a new texture breaks them |
| `tools/perf/art_audit.*` | memory per place and fixed-camera pictures (not exported) |

No image, model, mesh, material, skeleton, animation, collision, script or test criterion changed. `assets/ui` and
textures of 128 px or less (and flat dials/palettes up to 256 px) stay lossless. Original art is the files already in git.

## Pictures
`compare/*.jpg`, before on the left. Dexter, enemies, bosses, Mission 5 boss, hub signage, streets, combat effects, HUD.
Each pair was also scored pixel by pixel: 39.9 to 48.5 dB PSNR (higher is closer; about 40 and up is hard to see).

`dexter_front` can render in two lighting variants of the coat, also on the **untouched** game (28 dB between two
runs of the same build). The pair shown is same variant against same variant (45.8 dB). Cause not found.

## Load time (desktop, 3 runs each, scene instantiate, ms)
| scene | before | after |
|---|---|---|
| hub | 2417 to 2615 | 1175 to 1462 |
| Mission 1 (profiler) | 1315 to 1443 | 882 to 1088 |
| Mission 5 | 1024 to 1114 | 723 to 821 |

A phone unpacks to ASTC instead of the desktop format, so check load time there.

## Compatibility report
| check | result |
|---|---|
| `tools/run_tests.sh` | 72 cases PASS, camera meter and both camera scans within limits. 1 FAIL: `sim_missions` "material is null", the known failure from S5, fixed on `stabilisation/s6-engineering` |
| Asset contract (engineering) | names, material names, mesh hierarchy, `material_overlay`, `_old_v1` exclusion unchanged; no new 2048+ textures; under 300 MB |
| APK | exports with no errors; zipalign 4-byte check and signature pass. 16 KB page check not run (its script is on the engineering branch) |
| Packed files | hub and missions launch from the APK's assets on desktop with no resource errors |
| Merge with engineering | only `docs/PROGRESS.md` should need a manual merge |
| Phone, web build, real GPU | **NOT TESTED** |

## Audit findings not acted on
| finding | size | why left |
|---|---|---|
| 76 groups of identical textures (citizens, props, Dexter and Mara variants) | about 31 MB of the APK | needs per-model import scripts and an export exclude list; worth its own pass |
| `ual2.glb`, `mannequin_f.glb` loaded by no game code | about 2 MB of the APK | tools use them; excluding means editing `export_presets.cfg`, which engineering also edits |
| Meshes | GPU buffers 26 MB | small; LODs already generated |
| Separate high-quality profile | none | one profile meets every target and the device picks its own GPU format |

## Rules for new art
- Run `python3 tools/art/mobile_textures.py` after adding textures, then re-import.
- Keep at most 8 reflection probes loaded at once, or raise `reflection_count` with them.
- The starting commit does **not** include art polish pass v2. When it goes in, run the script and compare again.

## Files
`texture_inventory.csv` (every texture: size, format, memory, mipmaps, use, duplicates, importance, before and after),
`model_inventory.csv`, `ranked_contributors.md`, `compare/`.
