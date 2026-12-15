# Chrono Blade — weapon (M0)
File: `bs3d_weapon_chrono_blade.glb` (+ `.blend`, turntable MP4). Build script: `bs3d/scripts/build_chrono_blade.py`.

| Item | Value |
|---|---|
| Triangles | 490 (prop limit 1,500) |
| Materials (3) | `chrono_metal`, `chrono_neon` (emissive), `telegraph_glow` (blade edge, emissive) |
| Textures | `chrono_palette.png` 256² (packed) |
| Size | 1.185 m total (0.88 m blade), gear guard 13.6 cm across |
| Origin | grip point (top of the grip, just under the guard) — attach this to the hand bone |
| Orientation | blade points +Z in Blender (= +Y up in Godot), cutting edge toward −X, flats face ±Y |
| Turntable render | 71 s for 120 frames |

Design: slightly curved single-edge blade with a clip point, cyan fuller line on both flats, 10-tooth gear guard with cyan rings, black grip with 3 cyan bands, magenta-capped pommel.

Rough spots:
- Seen edge-on the blade is very thin (by design); on a phone it reads mainly as the glowing edge line.
- Attach offset/rotation in the hand gets fine-tuned once the hero is rigged.
