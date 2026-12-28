# BORROWED SECONDS 3D

Devil May Cry–style cyberpunk action game (Godot 4.7, GDScript). Playable campaign draft: four acts, 12 missions, three towns, side jobs and bosses. Chrono Blade combos, Tick energy beam, style ranks and local Debt glitches. See docs/COMPLETION_STATUS.md for the actual test gate status.

## Play in your browser
[Play the full campaign](https://borrowed-seconds-3d-playtest.umbersun32.chatgpt.site). Public playtest, no sign-in required; WebGL2 hardware acceleration required, initial download size appears on the loading screen. This is a review build, not a certified Play Store release.

## Play on a PC (Windows / Linux / Mac)
1. Install [Godot 4.7](https://godotengine.org/download) (the standard build, not .NET).
2. Download or clone this repo, open Godot, click **Import**, pick `project.godot`, then press **F5** (or run `godot --path .`).

## Controls
| Action | Keyboard | Pad |
|---|---|---|
| Move / camera | WASD / arrow keys or mouse (click window) | stick / right stick |
| Jump (again in air) | Space | A |
| Attack | J (tap x4 string; hold = heavy) | X |
| Dodge | Shift | B |
| Lock-on | Q | RB |
| Launcher / Stinger | Q + S + J / Q + W + J | RB + stick back/forward + X |
| Helm breaker | in air, Q + S + J | in air, RB + stick back + X |
| Continuous Tick energy beam | hold K | hold Y |
| Borrow time | hold E | hold LT |
| Clock Break / Gaunt Shock | hold E + J | hold LT + X |
| Training arena | F2 | – |
After the clear screen: R restart, T training.

Aim assist is enabled by default (toggle in pause settings); turn it off for manual body-facing sword attacks and camera-centered Tick aim. The compact touch layout keeps quick actions visible, with additional controls under MORE. Graphics quality is selectable in pause settings; Performance lowers only 3D resolution.

## Android
An older signed ARM64 debug playtest APK was delivered separately; it does not contain this browser review update. Touch controls are implemented; real Android installation, thumb comfort and frame rate remain unverified. Do not treat the debug build as a release.

Docs: `docs/GDD.md`, `docs/PROGRESS.md`. Art is original or CC0 (`assets/third_party/LICENSES.md`).
