# Player feedback pass: web load, comfort and performance

## Changes
- The genuine Godot progress bar and playback errors are retained. The opening card is now a wide two-column landscape composition with a compact short-landscape variant and a readable portrait fallback (including rotate guidance); fonts remain local and the estimated first download comes from the actual exported PCK/WASM sizes.
- The streaming loader keeps only one response ahead of the current chunk; it validates every part's byte count, retries one transient HTTP/network failure before reading bytes, and cancels the speculative request when the consumer aborts. It never retries a partially consumed chunk blindly. This addresses initial transfer delays separately from frame-rate problems.
- Web preset excludes duplicate offline animation-authoring sources and archived old assets. The runtime `ual1.glb` remains; Godot verified consolidated `ual_library.res`, `ual2_library.res` and `b3_library.res` have no external dependencies. No source art is deleted. The raw duplicate source trees occupy about 91 MiB before import (download savings need actual export measurement).
- A local graphics preset chooses Balanced (default), Performance, or Quality. Browser Balanced starts at 80% 3D resolution, and reduces/increases it in discrete steps only for sustained slow/fast frame windows, with cooldown and 62% floor. Performance uses 65%; Quality uses 100%. HUD/text/input resolution is unchanged. Native Balanced keeps its current renderer and 4x MSAA; browser still uses Compatibility. In lower-cost modes, fewer decorative sparks/rain layers and darkened glow reduce fill work. Browser-only light distance fade, fewer point lights per object, and disabling reflection-probe rendering reduce GPU work, with no change to enemies, hitboxes, projectile caps or physics.
- Neon comfort: lower exposure (1.35 → 1.04), glow (0.75 → 0.28), contrast and saturation, with slightly stronger neutral ambient fill to keep the path readable. Environmental point lights are capped at 1.35, and rain strength plus screen-edge hit/debt flashes are softened. Authored cinematic lighting lives in separate subviewports and is not modified by the world helper.

## Primary engine references
- [Godot resolution scaling](https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html): adjusting the 3D resolution separately from 2D controls; pixel area scales quadratically.
- [Godot web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html): Compatibility/WebGL2 requirements and mobile constraints.
- [Godot optimizing 3D performance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html): light cost and transparency/fill-rate savings.
- [Godot environment and post-processing](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html): exposure/glow controls and Compatibility-specific limitations.
- [Godot jitter and stutter](https://docs.godotengine.org/en/stable/tutorials/rendering/jitter_stutter.html): distinguish CPU/GPU stalls and first-use shader compilation from streaming delays.

## Verification
Godot 4.7.2 unit tests verify graphics mode defaults, sustained threshold/cooldown logic's step function, scale bounds, light cap, and restoration of rain/glow after selecting Quality without mutating the shared environment. Browser packaging tests verify preserved IDs, landscape/portrait rules, actual packaged size, chunk splitting, ordered streamed data, bounded lookahead, transient retry and fail-fast on permanent or short response. Headless title/mission boot and combined playtesting are still necessary; headless dummy graphics cannot verify real device FPS or subjective visual comfort.

## Optional lossless web-pack compaction
A real compatibility pack exported from the isolated performance branch contained 2,325 PCK entries and 67 groups of byte-identical payloads, predominantly repeated citizen and prop atlases and hub/mission textures. The raw Web PCK was 207,642,068 bytes (versus 209,202,076 bytes for v5); optional compaction yielded 156,516,180 bytes, saving a further 48.76 MiB with no texture resampling, path deletion or altered resource bytes.

```bash
python3 tools/web/compact_web_export.py RAW_EXPORT NEW_COMPACT_RAW
python3 tools/web/package_godot_web.py NEW_COMPACT_RAW --output NEW_DIST
```

The tool only accepts standalone plaintext Godot 4.7 format-4 packs, validates original content MD5, preserves every padded path and metadata record, groups equal data by SHA-256 and exact byte equality, and independently verifies every result entry byte-for-byte before making the output directory available. The engine's actual HTML download-size configuration is patched to the exact new size. Unknown, encrypted, sparse, overlapping, malformed or inconsistent packs fail closed, leaving the original export untouched; no partially transformed pack is published. The offset handling follows the open-source [Godot PCK writer](https://github.com/godotengine/godot/blob/master/core/io/pck_packer.cpp) and [reader](https://github.com/godotengine/godot/blob/master/core/io/file_access_pack.cpp).

Three compactor regressions pass (duplicate bytes with equal-sized distinct content, corruption/encryption rejection, mismatched HTML size). Actual isolated compact PCK was booted with exact Godot 4.7.2 from an otherwise empty directory: title and Mission 1 exited 0 without runtime errors, and all nine production film scenes with 79 captions passed normal playback, finite cameras, completion, and cleanup. These numbers establish the optional tool on the isolated branch; any newly integrated export must run its own pack/scene checks before publishing.

Mission loading also retains the exact enemy PackedScene resources used by its waves, hold arena and authored ambushes. Browser missions load that roster during their covered scene transition rather than decoding those resources at the first swing. Optional boss/overtime types are cached lazily when used; no enemies are instantiated merely to prewarm, no caps or combat settings change, and the cache is naturally freed with the mission. First-use GPU shader stalls remain possible.

### V7 web recovery
The versioned download stream now recovers once from a truncated response or a
connection loss after part of an immutable chunk has already reached Godot.
It refetches only that part, bypasses the cache, and discards exactly the
already-emitted prefix (no duplicate data or full-pack restart). One-part
lookahead and low-memory streaming are preserved; a repeated short response
still fails clearly. Eight packaging/compaction regression tests passed,
including successful partial response recovery, a mid-stream disconnect,
permanent missing assets and bounded failure.
