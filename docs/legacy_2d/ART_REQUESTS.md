# ART REQUESTS (Pass 7)

Everything below is currently a clean code-drawn placeholder. To swap one in: generate the image, save it with the file name
shown into `assets/art/...`, and the existing art pipeline (`RunProps._paint`, `EnemyRig`, `RoomArt`) picks files up by name.
Style for ALL prompts: **original cyberpunk, dark teal / magenta / amber neon on near-black, painterly pixel-art look, chunky readable
silhouettes, the same look as the existing Borrowed Seconds packs, no text in the image, transparent background (PNG) unless stated.**
Palette: #0b0f1a, #27e0ff (cyan), #ff2fb4 (magenta), #ffb347 (amber), #7dff9a (lime), #8c4a3c (rust).

## Hub props (each one PNG, 1 frame unless stated)
| File | Size | Frames / sheet | Prompt |
|---|---|---|---|
| `ui/rest_terminal.png` | 256x320 | 4 frames, 1024x320 sheet, idle glow loop | "Side-view pixel-art cyberpunk rest terminal: a waist-high booth with a green glowing screen and a small bench, rain-wet metal, lime #7dff9a glow pulsing across 4 frames, transparent background, no text." |
| `ui/shrine_pedestal.png` | 256x320 | 4 frames, 1024x320, idle float loop | "Pixel-art cyberpunk ability shrine: a squat stone-and-circuit pedestal with an amber #ffb347 holographic orb floating above it, orb bobbing over 4 frames, transparent background, no text." |
| `ui/lift.png` | 256x360 | 2 frames (online / offline), 512x360 | "Pixel-art cyberpunk freight lift cabin seen from the side, open doors, cyan #27e0ff light strip when online, dark and rust-streaked when offline, 2 frames, transparent background." |
| `ui/expedition_gate.png` | 256x440 | 4 frames, 1024x440 | "Pixel-art cyberpunk expedition gate: a tall frame filled with scrolling cyan data stripes, hazard markings at the base, 4-frame scroll loop, transparent background, no text." |
| `ui/biome_exit_open.png`, `ui/biome_exit_sealed.png` | 256x440 | 1 frame each | "Same exit door as the expedition gate: once glowing cyan (open) and once shut with a magenta #ff2fb4 force-field and a padlock glyph (sealed). No text." |
| `ui/stasis_gate.png` | 128x700 | 4 frames, 512x700 | "Pixel-art vertical magenta energy barrier, 36 px wide core with a soft glow, crackling over 4 frames, transparent background. Tileable vertically." |

## Hub rooms (backgrounds, 3840x1800 JPG, parallax pairs: `_far.jpg` and `_near.png` with transparency)
One per room, named `bg_hub_<room>`: `dock`, `span`, `market`, `plaza`, `shaft`, `roof`, `yard`, `hall`, `vault`, `walk`.
Prompt template: "Wide side-view cyberpunk background for a <place> in the central district of a rain-soaked city, layered depth, neon signs, no characters, no text, dark foreground silhouettes so a player sprite stays readable, palette as above." Places: dock = flooded coolant dock with cranes; span = broken maintenance gantry over a coolant canal; market = night market stalls under tarps; plaza = plaza with a huge stopped clock tower; shaft = bare concrete ventilation shaft; roof = overgrown rooftop garden with solar panels and a view of the skyline; yard = foundry loading yard with furnace glow; hall = hall of frozen machinery with magenta stasis fields; vault = deep vault with a single golden pedestal; walk = high walkway between towers.

## New biomes (3 placeholders reuse existing chunks; each needs a tileset + 2 backgrounds + music)
| Biome | Tileset (512x512, 4x4 of 128 px) | Background | Prompt flavour |
|---|---|---|---|
| Drowned Coolant | `tiles/coolant/tiles.png` | `bg_coolant.jpg` 3840x1800 | "flooded industrial coolant tunnels, teal water, pipes, steam, dim cyan work lights" |
| Signal Spire | `tiles/spire/tiles.png` | `bg_spire.jpg` | "windy antenna spire rooftops above the cloud layer, red aviation lights, magenta sky" |
| Zero Hour | `tiles/zero/tiles.png` | `bg_zero.jpg` | "a vast frozen clock mechanism, brass gears stopped mid-turn, amber light, gold dust" |

## Ability icons (HUD / map, 96x96, 4 files `ui/ability_walljump.png`, `_airdash`, `_timefreeze`, `_doublejump`)
"Flat glowing cyberpunk icon on a dark rounded square, 96x96: (walljump) two vertical walls with an arrow zig-zagging up between them; (airdash) a figure silhouette with three horizontal speed lines; (timefreeze) an hourglass frozen in a cyan ice crystal; (doublejump) two stacked upward chevrons. Cyan lines, amber highlight, no text."

## Player animations for the abilities (same rig/size as the existing Borrower sheets, 8-direction not needed, right-facing only)
| Sheet | Frames | Prompt |
|---|---|---|
| `player/wallslide.png` | 4 (loop) | "The Borrower character sliding down a wall, back against it, one hand trailing, pixel art, same style and scale as the run sheet, transparent." |
| `player/walljump.png` | 3 | "Same character kicking off a wall: crouch, push, leap, motion streak, transparent." |
| `player/airdash.png` | 3 | "Same character dashing horizontally, body stretched, cyan afterimages, transparent." |
| `player/doublejump.png` | 4 | "Same character spinning in a tuck in mid-air with a cyan ring burst under the feet, transparent." |
| `player/downstrike.png` | 3 | "Same character diving head-down with the blade pointed straight down, motion lines, transparent." |
| `player/heal.png` | 6 (loop) | "Same character kneeling, one hand on the chest, green #7dff9a light flowing upward, transparent." |
