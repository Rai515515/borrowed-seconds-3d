# Borrowed Seconds 3D • Night Run
This is an independent browser adaptation of recovery/s8-vertical-slice at 06cd50a, written for the 1 January 2027 owner brief. No Godot scripts, engine settings, S8-R saves or 2D files were replaced. The canonical story is still docs/STORY.md on the parent branch. This experiment condenses all twelve jobs to a short combat campaign. It leaves out towns, shop upgrades, side quests, free camera, jumping, aerial strings and Overtime. The HTML game is the editable source and also the build.

## Run and test
Serve this directory as static files, for example with python3 -m http.server 8000, then open /r9/ in a current landscape browser. Gzip decompression uses DecompressionStream. The default renderer is WebGL2. A 2D canvas fallback skins the same meshes and uses a software depth buffer with simplified scenery when WebGL2 is disabled. Three.js r150 is vendored under the adjacent MIT license. No CDN or tracker. The game stores one local encounter checkpoint and the best job records under bs3d_nightrun_09. Do not share this key with Godot.

Run from this directory with Node 22+ and sharp installed locally.

- node qa/run.cjs qa/checks.js validates the opening, controls handing off, pause, chase checkpoint, lost runner, debt arithmetic, defeat and retry, encounter loads, skeletal transforms and dialogue pairs.
- node qa/run.cjs runs a simulated player through the 12 jobs. It uses the game input state, skips dialogue and chooses movement, weapons and counter windows. It starts each job separately. It can retry twice. The harness stubs DOM, GPU and audio and loads the actual models, animation clips and textures. It does not test browser events, WebGL, sound, or phone performance.
- The Godot test suite does not exercise this edition and has not been rerun. S8-R remains the last tested Godot baseline.

## Controls and combat tuning
Move with the left thumb or WASD. Hold Blade (J) for four strikes. Tick (K) tags Pip, shoots drones and strips a shield in three shots. Dodge (Space or Shift) when the gold ring reaches the red edge. The 205 ms counter window refunds a second and arms a lunging Blade counter for 1.42 s. Borrow (E) trades three seconds for 2.65 s of slow enemies and extra damage. At five seconds owed, enemies accelerate. Strikes outside Overclock repay debt. Retry guarantees at least 76 health and four seconds. Assist widens the dodge window to 310 ms and roughly halves incoming damage. Pause for audio, assist, resolution and DIAG. Changing jobs overwrites the checkpoint. It preserves best results.

## Files and production
- jobs.js contains the compressed screenplay and 34 encounters. The array index follows Campaign.ORDER, not the original file number. Both Collector battles are playable. Keep the Regent's identity secret until his mask falls. The bonus ending checks all twelve best grades or total best debt of 30 seconds or less.
- play.js runs 90 Hz simulation steps. It handles the state machine, local time, targeting, spawns, HUD, camera, input, cut timing, FX, audio, retries and saves.
- rig.js loads the six binary packs, rebuilds the source joint hierarchy and binds the P5 animations. Pack inputs are from the parent project's assets/models. The hero, blade, Clocker, Collector and Regent use their project GLBs. P5 includes edits to Quaternius UAL motion, CC0. Some minor characters and enemy roles share rigs or appear only as captions. The source story and music are project material.
- city.js builds the street, signs, skyline, floor shader and rain. software.js is a CPU rendering fallback with simplified lighting and props.
- qa/pack.py builds the six .bin files when run from this directory with the parent project's assets in place. It drops unused texture and mesh attributes. Music is the original market, tide, row and tower calm/fight stems mixed into four AAC loops at 96 kbps with FFmpeg. Only the current act's loop is requested. SFX are synthesized by Web Audio on input.
- Publish only r9/ to the same path on gh-pages. Preserve all other paths. Keep the separate review branch until the owner's phone test. No native build was made.

## Manual checks still needed
On iPhone Safari, test first touch audio in both silent switch states, resume after switching apps, the notch and toolbar at both landscape orientations, and a five-minute fight session with DIAG. Check blade timing under frame drops and verify the job checkpoint after fully closing Safari. The automated timing is not a human playthrough.

## QA record • 1 January 2027
- Node simulation cleared 12/12 individual jobs with no deaths using timed dodges, Blade, Tick, movement and Borrow. A separate Blade-focused combat policy struggled on the final act. Timing windows and grades remain provisional.
- Opening pass to player input in 19.1 simulated seconds, excluding the title and asset load. Encounter startup 34/34, plus pause, recovery and debt checks passed.
- node qa/run.cjs qa/projection.js compares CPU-skinned screen positions against Three’s bone transforms. It checks idle and moving placements across fights, including the Mirror that shares Dexter’s mesh. Result after the alignment fix was 8,896 samples, max difference below 0.015 pixels. This is a math check, not a graphics driver test.
- Live Chrome on the test host disabled WebGL. Use a phone or another device with WebGL2 to check the primary renderer. No claim of iPhone certification.
- Pages release commit 12501624c958554913cba311a611b70247c1b66e.
