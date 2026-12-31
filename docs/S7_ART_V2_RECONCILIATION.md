# S7: art polish V2 reconciliation

## Source and status
| Item | Finding |
|---|---|
| Package | Google Drive folder `bs3d_art_polish_v2` (id `1jb1JOm99CbtbLMi5hGg9S8RsfvWJAzHu`), created 30 Dec 2026. No newer package found. |
| Integrity | Parts .01-.11 joined; zip test passed. |
| Content | 39 GLB models + 41 JPG pictures. 80 files overwritten, 0 new paths. |
| Approval | **No separate written sign-off from Rahul was found** (memory, Project, past chats). Treated as the successor because the S7 order names it. |
| Base | Made on commit e9816b4; asset files did not change between it and the S7 baseline. |
| Its own limits | Not tested on a real phone or browser (package notes). |
| Supersedes | V1. V1 was not integrated. |

## Compatibility
| Check | Result |
|---|---|
| Node names, skeletons, materials, animation names (39 models) | 0 differences |
| Triangles | 518,311 -> 520,487 (largest single change +512, mender) |
| Godot import | 0 errors |
| `tools/art/mobile_textures.py` | 131 import files updated; `--check` 0 rule breaks |
| Reflection probe budget | unchanged (atlas count 8) |
| Collision, gameplay | full headless suite passes |

## Changes to the build
- 79 older `.png` pictures are no longer referenced (checked with `tools/review/s7_unused.gd`). Files stay in git; excluded from the APK and web exports.
- Cost: the APK grew by about 42 MB of texture data (167.5 -> 210.5 MB). The new texture sheets are packed much more densely, so they compress less. Memory at run time stays within target.

## Undo
Revert **both**, newest first: `git revert c0de10f 6f1fb02`. Reverting only the art commit leaves the old PNGs excluded and the build would be missing pictures. c0de10f also carries the version bump (0.0.7 / 3); set it again after reverting.
