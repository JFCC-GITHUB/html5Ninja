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
