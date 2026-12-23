# Where every story line lives (P6.1)

All story text is in two files. Change wording there; no code changes. Everything is PROVISIONAL.

| File | Key | What it is |
|---|---|---|
| `data/story/mission_01_story.tres` | `title` | Mission 1 name (start banner) |
| | `lines` | Subtitles: intro, arena starts/clears, Courier, enemy tips, Collector, phases, debt cap, boss dead |
| | `objectives` | Yellow objective line |
| | `texts` | Boss name (banner + health bar), retry and defeated banners, "MASK CRACKED", final-clear banner |
| `data/story/hub_story.tres` | `lines` | Mara (first visit, before/after Mission 1, debt, tips, Overtime opens) and Ito |
| | `objectives.head_out` | Objective after "Head out" |
| | `texts` | Mission names 1-5 (board cards, title card), Overtime panel |

Still in code on purpose (interface, not story): button and menu labels, HUD numbers and wave counter, "YOU DIED",
"ARENA n", "WAVE n / m", "ARENA CLEAR - GO", pickup / combat pop-ups, shop item names (`data/shop/shop_data.gd`),
the speaker tag "MARA"/"ITO" inside each line, and the training arena help text.
