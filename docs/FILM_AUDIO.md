# Adaptive film soundtrack

December 28, 2026 playtest response. The previous release used the same "memory" loop for every flashback, and one "morning" loop for all endings. The original game soundtrack, synthesised in `tools/music/make_music.py`, remains intact. The new original two-stem scores reuse its synthesiser vocabulary and the game's own Mother leitmotif in the hospital and homecoming films; no external samples or commercial game music were used.

| Film | Musical identity | Major dynamic beat |
|---|---|---|
| Prologue | Dark mechanical pulse; minor tension | Rooftop pursuit surges, memory wipe drops to near silence |
| Hospital memory | Fragile low notes and soft bells | Mother's sharing lesson swells gently |
| Rooftop memory | Bright plucked melody | Orange catch / childhood warmth |
| Contract memory | Restrained ticking / dissonant ledger | Silence on signing; tension as debt network appears |
| Workshop memory | Playful mallets and soft harmony | Family laughter, then settle |
| Plan memory | Suspenseful pulses and answering motif | Central chamber grows urgent, then wipe drops |
| Restored city | Dawn-coloured warm pads | Giving time builds, grief quietens, hope returns |
| Homecoming table | Intimate major version of Mother theme | Final exchange of words and meal |
| Extra scene | Ambiguous minor/major mercy | Frank gives time, quiet acknowledgement, gentle release |

The game's `Music.film(id)` starts phase-aligned calm and lift stems. `Music.film_beat(i)` changes their gains at the original caption indices even when an action caption is hidden. `Music.film_over()` restores the exact preceding act and combat state; the next film can start immediately. No extra autoload or runtime synthesis. Film skip and fast transitions preserve the latest player only, with bounded retiring players. Dialogue ducks both base and fight music while preserving user's volume settings. Gameplay combat track assets are untouched.

Regenerate: `python3 tools/music/make_film_scores.py assets/audio/music` (NumPy, SciPy, ffmpeg; existing generator helpers). Verify decoded OGGs: `python3 tools/music/verify_film_scores.py`. Targeted Godot regression: `godot --headless --path . tests/sim/sim_film_music.tscn`.

Verification: all 18 decoded OGG stems have unique hashes and exact per-film sample count alignment; 20–33 s loops, approximately 3.4 MiB total. Actual decoded cue mixes have 6.0–24.3 dB differences between quiet and peak moments, peak amplitude no higher than 0.451, with circular endpoints checked. Minimal imported Godot 4.7.2 project using actual Music implementation passed the full interface/retirement regression. Full in-game device audio listening, browser audio unlock behavior, and a subjective loudness pass remain to be tested on a real device.

Incremental full-project Godot 4.7.2 import then completed without new import errors. The actual game's `sim_film_music.tscn` passed (including all existing score paths), and the existing `sim_music_switch.tscn` passed. This is a focused audio gate, not a claim that the entire game's QA is green.
