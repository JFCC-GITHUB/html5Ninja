# Stack Lab

Source of the game's sprite-stack art, and a test page at <https://jfcc-github.github.io/html5Ninja/lab/>. `build.sh` copies `art/`, `StackSet.gd` and `StackScene.gd` into `godot_project/`; edit them here, not there.

- `tools/models.gd`: every model as code: the cast (ninja 15×11×30, five enemies, shuriken, tower) in the colours of the original 2D art, and the scenery (bamboo, sakura, pine, lantern, torii, rock).
- `tools/bake.gd` + `scripts/StackModel.gd`: run at build time. The cast is baked into 48 rotations seen from 40° above with a standing pose and an 8-pose walk (`GAITS` in `tools/models.gd`; the bake stops if a planted foot would slide), scenery into 8, all into `art/<name>.png`. `tools/backdrop.gd` writes the flat parts (mountains, sun, moon, clouds, ground) as `art/bg_*.png`. Nothing is baked on the phone.
- `scripts/StackSet.gd` (draws a model) and `scripts/StackScene.gd` (draws the scene from the view size and ground line, portrait or landscape) know nothing about the lab: the game uses the same two files.
- `scripts/Lab.gd`: the page. `LANE` plays a mock of the game's lane, `SHOW`/`NEXT` look at one model, `MOON` toggles the boss sky, `BREAK` shows the death effect, `BENCH` measures fps with 1/25/100/250/500 mixed characters on top of the scene.

Build: `./stack_lab/build.sh` (Godot 4.7, same as the game) re-bakes `art/` and writes `lab/stack.pck`. `lab/index.html` loads the main game's engine (`../index.js`, `../index.wasm`); if the game's engine is upgraded, rebuild the pck with the same Godot version.

Phase 0 result (iPhone Safari, 2026-12-22, one 24-slice ninja): baked atlases held 60 fps with 500 objects; drawing every slice live dropped to 55, so only the baked way was kept.

Technique after [RayFernando1337/sprite-stack-kit](https://github.com/RayFernando1337/sprite-stack-kit) (MIT, which credits Dash, @creativedash); this is an independent GDScript implementation and copies none of its code.
