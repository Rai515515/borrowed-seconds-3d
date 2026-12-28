# Combat refresh — 28 Dec 2026

## Direction and references

Rai requested more fluid stylish combat, continuous laser-like Tick, automatic focus with a hard/manual option, multi-enemy strikes, special attacks and shorter enemy health bars. The reference is an original time-debt system, not a reproduction of another game's content. Capcom's Matt Edwards explains the broad design principles of varied move choices, rapid weapon/style transitions and resource-gated powerful techniques in [Capcom Shares the Secrets to Success in Devil May Cry 5](https://news.xbox.com/en-us/2019/03/20/capcom-shares-secrets-devil-may-cry-5/). Capcom's [demo introduction](https://news.xbox.com/en-us/2018/12/06/eradicate-demons-devil-may-cry-5-demo-out-now-exclusively-on-xbox-one/) also links combo variety and player rewards. This pass keeps Borrowed Seconds' original resource and moves, original character clips, enemies, story and campaign.

## What changes

- Hold **K / Tick / gun** for a continuous fictional energy stream. There is one reusable beam mesh per player, not a succession of allocated tracers. Damage is limited to one pulse every 120 ms (4 HP base, one half-power pulse at the end of each charge cycle) and the grounded victim is not stunlockable by this move. Tick Mag extends the charge cycle and retains its damage upgrade. Spare Battery absorbs one weakened pulse. No forced reload interruption.
- **Aim assist on by default**: automatic body focus chooses visible, reachable enemies, follows the current energy target and reacquires another if it dies. Each sword beat refocuses independently; the camera stays under the player's control. Aim assist off means manual sword facing and camera-center Tick aiming. Explicit lock remains independent. A physical wall blocks both the ray and sword sweep, including under explicit lock.
- Four-beat light attack chain: tolerates early input presses during hit-stop, allows links after their active windows, and retains the outgoing animation pose for the crossfade. Blade sweeps cover a wider arc, power strikes are wider again; overlap and arc fallback share one hit registry so one attack damages a target once, while still striking several enemies.
- Hold **Borrow + Attack** for a short charge to unlock **Clock Break** (blade) or **Gaunt Shock** (gauntlets): a local crowd shockwave, costing 1.5 Seconds and limited to once per Borrow hold. Tapping while borrowing doesn't spend the extra cost. Existing heavy hold, launcher, air strings, Second Hand, Overtime, dodges and explicit lock combos remain.
- HP tuning: Clocker 100→75, Rusher 80→60, Winder 140→100, Bailiff 260→180 and Pinger 50→40. Other regular foes reduced roughly one quarter; full bosses reduced 25% (Collector 1000→750, Regent 3200→2400). Mission-specific multipliers and phase thresholds remain. Enemy attacks, shield rules, spawn counts, economy reward amounts, story and recovery conditions do not change. Beam and special ripple avoid high emissive brightness.

## Verification

Godot 4.7.2 headless through the real test arena/missions; deterministic input-driven simulations, not a rendered human playthrough.

- New sim_combat_refresh: normal swing hits 2 creatures once each, no camera lock; manual blade & gun do not auto-seek; sword/laser cannot hit through a wall even on lock; four early taps form all four chain links; stream reacquires after death; uninterrupted pulses and pooled beam; release hides beam; special crowd hit and once per Borrow hold.
- Existing sim_combat, sim_economy, sim_clocker, sim_bailiff, sim_collector, sim_input_timing and sim_fluid all pass gameplay assertions, exit 0. The existing Bailiff dummy-renderer shutdown resource diagnostic remains and is not a clean full-suite gate. HP and charge assertions updated to new intended values, not relaxed behavior. The full campaign and real visuals/audio need integrated/game-device testing.
