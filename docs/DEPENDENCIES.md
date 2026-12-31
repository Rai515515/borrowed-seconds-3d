# Third-party register, S8-R (31 Dec 2026)

**Added to the game: nothing.** No code or asset below was copied in, so there is nothing to roll back.

Method: each repository was cloned (latest commit) and its licence and version files read. None was run or prototyped.

| Candidate | Commit | Licence | Decision and reason |
|---|---|---|---|
| ramokz/phantom-camera 0.12.1.1 | 83f3b1a | MIT | Not used. It would replace the whole camera rig, including our wall handling and lock-on, which pass the camera checks. Worth a prototype only if the owner still finds the camera bad. |
| gdquest-demos/godot-4-3d-third-person-controller | b3bd6e8 | code MIT (assets separate) | Reference only. |
| godotengine/tps-demo | a82f154 | assets CC-BY 3.0 | Reference only. |
| selgesel/godot4-third-person-controller | c809ec2 | MIT | Reference only; made for Godot 4.2. |
| nathanhoad/godot_sound_manager 2.7.0 | 55d611f | MIT | Not used. Project declares Godot 4.8 (we are 4.7.2); `combat/sfx.gd` already pools and varies sounds. |
| nathanhoad/godot_dialogue_manager 4.3.0 | 4a6d170 | MIT | Not used. Declares Godot 4.8; the S8 audit found scene staging, not dialogue data, is the problem. |
| limbonaut/limboai | fb3ff80 | MIT | Not used. Native code would need matching Android and web builds; encounter waves were changed instead. |
| EliasPTK/ProceduralAnimation | 900d3ef | MIT | Not used. Declares C#; our build is GDScript only. |
