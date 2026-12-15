# Rules for every AI agent on BORROWED SECONDS 3D

1. Read `docs/GDD.md`, `docs/TECH_SPEC.md`, `docs/DECISIONS.md` and your handoff in `docs/handoffs/` before coding.
2. Do only your handoff's scope. Extra ideas go in `docs/BACKLOG.md`, not in code.
3. Architecture changes (new autoload, new folder layout, renderer, physics engine, plugins) need Rahul's OK. Write the proposal in `docs/DECISIONS.md` and stop.
4. `tools/run_tests.sh` must pass before you call anything done. Paste the output into `docs/PROGRESS.md`.
5. If something fails twice: stop, write `docs/HANDOFF.md` (error, what you tried, next idea).
6. Never: delete files without asking, use paid assets/APIs, commit keystores or secrets, touch the 2D BORROWED SECONDS project or its live site, use `Engine.time_scale`.
7. Laptop RAM is tight (~5.6 GB): don't keep the Godot editor and a phone build or other heavy app running at the same time. Prefer headless commands.
8. Report to Rahul in plain words: what runs now, what's next, what he must do. No jargon walls.
