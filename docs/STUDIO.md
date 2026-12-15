# Studio organisation & resource allocation

| Role | Who | Does | Never does |
|---|---|---|---|
| Creative Director + Producer | **Rahul** | approves each gate, playtests on phone, picks art direction | writes code |
| Technical Director | **Claude Duet channel** | gate reviews, playtest-note triage, writes every next handoff, keeps GDD/TECH_SPEC/DECISIONS current | bulk game coding |
| Setup Engineer | **Claude Code** | M0 setup + phone test only; later only laptop-only problems Antigravity failed twice | anything else (save Claude Code usage) |
| Lead Programmer | **Antigravity** (Google AI Pro) | M1–M3 core code | change architecture without Rahul's OK |
| Reviewer / Polish | **Codex** (ChatGPT Go — limited) | review at each gate; M6 polish pass | daily coding (usage is limited) |
| Content Programmers | **free terminal agents** (OpenCode, Kilo — free models) | M4: arenas, wave data, enemy variants from templates | touch core systems |
| Concept + 2D art | **ChatGPT** image gen | concept sheets, textures, UI icons, mood boards | — |
| Design second opinion | **Grok** | critique of design docs, "does this feel like DMC" cross-check | — |
| 3D Artist | **Claude Duet channel** (Blender 5.3, cloud) | hero/enemy/prop/arena models on the Quaternius rig, .glb exports, turntables, animation fixes — one asset ahead of the code | — |
| 3D placeholders | Quaternius / Kenney CC0 | stand-ins until the artist's models land | paid assets |
| Animation | Quaternius Universal Animation Library 1+2 (CC0), Mixamo (free Adobe account) | — | — |
| Audio | Kenney / freesound CC0 SFX; music in M5 | — | — |
| QA | `tools/run_tests.sh` on every commit + Rahul phone playtests at gates | — | — |

## Rahul's time budget
- ≤ 3 hours/week on this game. Weekends or after postings. **Never during postings.** Medicine first (1 h project : 2 h study rule).
- Per gate: one 20–30 min phone playtest + a short notes list.

## Gate process (every milestone)
1. Lead agent finishes → `tools/run_tests.sh` green → updates `docs/PROGRESS.md`.
2. Codex reviews the milestone diff → bug list → lead agent fixes.
3. `tools/build_apk.sh` → install on phone.
4. Rahul plays with the milestone's checklist and writes notes in `docs/playtests/M<n>.md`.
5. The Duet channel (Technical Director) reads the notes + PROGRESS + Codex bug list and writes `docs/handoffs/M<n+1>_*.md`.
6. Rahul says GO → next milestone. No GO = no next milestone.

## Files every agent uses
`AGENTS.md` (rules) · `docs/GDD.md` (what) · `docs/TECH_SPEC.md` (how) · `docs/PROGRESS.md` (ledger) · `docs/DECISIONS.md` (settled choices) · `docs/handoffs/` (current task).
