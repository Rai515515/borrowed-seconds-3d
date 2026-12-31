# Asset contract: technical art and engineering

Engineering (stabilisation/s6-engineering) changed no texture or model. Art may replace them freely if these hold.

## Names and structure code depends on
| what | rule | used by |
|---|---|---|
| level meshes `zone_*` | prefix kept; "sky" in the name marks sky | camera overhead rays, camera meter |
| level bodies `props_*` | prefix = does not block the camera | camera collision |
| level materials | `StandardMaterial3D`, opaque if it should near-fade | camera near fade |
| material names `dr_signs_atlas`, `dr_vsigns_atlas`, `dr_print_atlas`, `dr_glow_pal`, `env_glow` | fade sooner (signs) | camera near fade, market_materials.gd |
| material names `env_asphalt`, `env_paving`, `env_sidewalk`, `env_wet`, `dr_grime` | floors, never fade | camera near fade |
| character meshes | `material_overlay` belongs to code (hit flash): leave it empty | PlayerVisual |
| files under assets/models/_old_v1 | not exported | export_presets.cfg |

## Budgets (starting point, to agree with art; measure with docs/DIAGNOSTICS.md)
S5 measured on desktop: 475 MB texture, 493 MB video memory, 241 MB APK. Texture memory is the main phone risk.
Proposal: texture memory under 300 MB in any place; no new 2048+ textures without a measurement before and after.

## Hand-over
Art branch merges after its own run of `tools/run_tests.sh` (camera gates included) and one `BS3D_PERF` comparison, same place, before and after.
