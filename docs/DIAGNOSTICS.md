# Diagnostics (debug builds only)

On by default in an Android debug build; on desktop add `-- --fps`. Off with `-- --no-diag` or the export feature `no_diag`.
Code: `ui/fps_counter.gd` (attached by the HUD and hub UI, so title and films are not sampled). Record a phone run with `tools/phone_perf.sh`.

`BS3D_SCENE from=<place> to=<place> t=<s since start> errors=<n>`: one per change of place.

`BS3D_PERF`: one per 5 s spent in a place.

| field | meaning |
|---|---|
| place | hub, arena_NN, street, or scene name |
| avg / low | mean FPS / FPS of the single slowest frame |
| p50_ms, p95_ms, p99_ms | frame-time percentiles in ms |
| draws | most draw calls in one frame |
| enemies | living enemies when the line was printed |
| tex_mb, vid_mb, static_mb | texture, video and static memory |
| errors | engine errors since the counter first appeared (warnings not counted) |
