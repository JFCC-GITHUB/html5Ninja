# Stack Lab (phase 0)

A throw-away test bed for the sprite-stacking idea; it is **not** part of the game (`godot_project/` does not load anything from here).

- One ninja built as a 13×9×24 stack (`scripts/NinjaModel.gd`), baked at startup into 32 rotations seen from 30/40/50° above (`scripts/StackModel.gd`, ~170 ms in wasm).
- `BAKED` draws one atlas region per object; `LIVE` draws all 24 slices rotated every frame (cost comparison only: at the 1:1 pixel scale it looks gappy at 40°, a real version would draw into a low-res viewport).
- `BENCH` runs 1/25/100/250/500 objects for 3 s each in both modes and prints fps, worst frame and the script-side `_draw` time on screen and in the browser console.

Build: `./stack_lab/build.sh` (Godot 4.7, same as the game) writes `lab/stack.pck`. `lab/index.html` loads the main game's engine (`../index.js`, `../index.wasm`), so the lab adds ~13 KB. If the game's engine is ever upgraded, rebuild the pck with the same Godot version.

Technique after [RayFernando1337/sprite-stack-kit](https://github.com/RayFernando1337/sprite-stack-kit) (MIT, which credits Dash, @creativedash); this is an independent GDScript implementation and copies none of its code.
