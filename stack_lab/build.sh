#!/usr/bin/env bash
# Bakes the atlases, exports the lab's pck and writes lab/index.html's cache-busting hash. Needs the same Godot (4.7)
# as the main game, because the page reuses the main game's ../index.wasm.
set -euo pipefail
cd "$(dirname "$0")/.."
out=$(mktemp -d)
godot --headless --path stack_lab --script res://tools/bake.gd
godot --headless --path stack_lab --import
# The game uses the same art and drawing code: stack_lab is the source, these are copies.
cp stack_lab/art/*.png stack_lab/art/stacks.json godot_project/art/
cp stack_lab/scripts/StackSet.gd stack_lab/scripts/StackScene.gd godot_project/scripts/
godot --headless --path stack_lab --export-release Web "$out/stack.html"
cp "$out/stack.pck" lab/stack.pck
h=$(md5sum lab/stack.pck | cut -c1-8)
sed -i -E "s|stack.pck\?v=[A-Za-z0-9_]+|stack.pck?v=$h|" lab/index.html
echo "lab/stack.pck $(stat -c %s lab/stack.pck) bytes, v=$h"
