#!/bin/sh
# Exportiert das Spiel nach docs/ (wird von GitHub Pages ausgeliefert).
# GODOT muss auf die Godot-4.7-Programmdatei zeigen.
set -e
cd "$(dirname "$0")"
"${GODOT:-godot}" --headless --path . --import
"${GODOT:-godot}" --headless --path . --export-release Web docs/index.html
cp web/*.js web/peerjs-LICENSE.txt docs/
