class_name CombatConsts
extends RefCounted
## Shared combat numbers (starting values — tune in playtests). See docs/TECH_SPEC.md.
const GRAVITY := 24.0
const JUGGLE_GRAVITY_SCALE := 0.35
const JUGGLE_TIME_S := 0.6
const INPUT_BUFFER_S := 0.15
const DODGE_INVULN_S := 0.25
const PERFECT_DODGE_S := 0.15
const HEAVY_HOLD_S := 0.35
const RUSH_PAUSE_S := 0.4
const CHAIN_GRACE_S := 0.6
## Physics layer bits (project has no named layers; keep this list in sync with scenes)
const L_WORLD := 1
const L_PLAYER_BODY := 2
const L_ENEMY_BODY := 4
const L_PLAYER_HURT := 8
const L_ENEMY_HURT := 16
