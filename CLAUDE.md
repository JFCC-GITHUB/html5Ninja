# Project notes for Claude

Godot 4.7 game (`godot_project/`), exported to web, Windows and Linux by `.github/workflows/build.yml`.
The web game on GitHub Pages is served from the `index.*` files committed at the root of `main`.

## Pushing to `main` (the owner allowed this, 2026-12-22)

- Small changes (docs, the test page under `lab/`) may be pushed directly to `main`.
- Game code still goes through a pull request. Claude Code may merge it itself once CI passes.

## Releasing (the owner allowed Claude Code to merge its release PR, 2026-12-17)

When the owner asks for a release, Claude Code does every step itself:

1. Bump `config/version` in `godot_project/project.godot` on a short-lived `claude/release-<version>` branch.
2. Open a pull request into `main`, wait for the `export` check to pass, and squash-merge it without asking first. The owner approved this on 2026-12-17.
3. The merge starts `Build`, which creates tag `v<version>` and the GitHub release with the three zips, then commits the new web build to `main` and asks Pages to rebuild. Do not push tags: the cloud git proxy refuses them, and the workflow makes the tag.
4. Check that the run succeeded and the release exists, then report the live URL `https://jfcc-github.github.io/html5Ninja/`. If a run fails, fix it in a new PR.

## Shared skills (in the owner's Claude account)

Load the one that fits before starting. If a session does not have them, carry on without. They add no permission: where a skill and this file differ, this file wins, above all on merging and releasing.

- `pixel-art-pipeline`: making, changing or checking pixel art, effects, icons or pixel text.
- `web-game-tuning`: feel, difficulty, touch controls, portrait / landscape layout, frame rate, adding a new way to play.
- `game-trial-release`: before putting up a trial page, merging, releasing or reporting to the owner.

## Settled choices (do not change unless the owner asks)

- Art: sprite stacks seen from 40 degrees, the cast baked into 48 angles and scenery into 8, at build time, never on the phone. Edit the models in `stack_lab/` and re-bake; `godot_project/art/` gets copies. Dusk courtyard, with a red moon for bosses.
- Draw scales in `GameRenderer.gd` are whole numbers chosen to match the hitboxes in `Config.gd`. An art change must not change collision, speed, damage or spawning.
- 經典防守 and 箭塔防禦 play as in v2.3.0. Telegraphed dashes, perfect slashes and combos belong only to 瞬斬挑戰 (Flash Slash), which keeps its own high score file; the old record file stays as it is.
- The first page picks the difficulty, the second page picks the mode.
- Speed to hold, measured on the owner's iPhone in Safari (portrait, 2026-12-22): 60 fps with 250 mixed characters on the test page. Landscape was not measured.
- Known gap: `godot_project/export_presets.cfg` still says 2.2.0.0, so the Windows exe shows the old version.
