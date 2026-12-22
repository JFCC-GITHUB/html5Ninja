# Stack Lab

Test bed for the sprite-stacking look, published at <https://jfcc-github.github.io/html5Ninja/lab/>. It is **not** part of the game: `godot_project/` loads nothing from here.

- `tools/models.gd`: every phase-1 character as code (ninja 15×11×30, five enemies, shuriken, tower). Colours follow the 2D art.
- `tools/bake.gd` + `scripts/StackModel.gd`: run at build time. Each model is baked into 48 rotations seen from 40° above, with standing and two walking poses, into `art/<name>.png`. Nothing is baked on the phone.
- `scripts/Lab.gd`: the page. `LANE` plays a mock of the game's lane, `NEXT` changes model, `BREAK` shows the death effect (the slices fly apart), `BENCH` measures fps with 1/25/100/250/500 mixed characters.

Build: `./stack_lab/build.sh` (Godot 4.7, same as the game) re-bakes `art/` and writes `lab/stack.pck`. `lab/index.html` loads the main game's engine (`../index.js`, `../index.wasm`); if the game's engine is upgraded, rebuild the pck with the same Godot version.

Phase 0 result (iPhone Safari, 2026-12-22, one 24-slice ninja): baked atlases held 60 fps with 500 objects; drawing every slice live dropped to 55, so only the baked way was kept.

Technique after [RayFernando1337/sprite-stack-kit](https://github.com/RayFernando1337/sprite-stack-kit) (MIT, which credits Dash, @creativedash); this is an independent GDScript implementation and copies none of its code.
