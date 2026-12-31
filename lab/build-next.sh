#!/usr/bin/env bash
# Exports the unreleased game as a trial page: lab/next/, or lab/<name>/ when given a name. Reuses the live page's
# engine (../../index.*) and never touches the root index.* files. Needs the same Godot (4.7) as the main game.
set -euo pipefail
cd "$(dirname "$0")/.."
out=lab/${1:-next}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -r godot_project "$tmp/game"
# Another project name keeps the trial's best score apart from the live game's; both pages share one site.
sed -i 's/^config\/name=.*/config\/name="Pixel Ninja Defense Trial'"${1:+ $1}"'"/' "$tmp/game/project.godot"
sed -i -E 's/SHURIKEN HERO v[0-9.]+( \(Godot Port\))?/SHURIKEN HERO - TRIAL/' "$tmp/game/scenes/Main.tscn" "$tmp/game/scripts/Config.gd"
godot --headless --path "$tmp/game" --import
godot --headless --path "$tmp/game" --export-pack Web "$tmp/game.pck"
cp "$tmp/game.pck" $out/game.pck
h=$(md5sum $out/game.pck | cut -c1-8)
sed -i -E "s|game.pck\?v=[A-Za-z0-9_]+|game.pck?v=$h|" $out/index.html
echo "$out/game.pck $(stat -c %s $out/game.pck) bytes, v=$h"
