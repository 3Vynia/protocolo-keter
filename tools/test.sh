#!/usr/bin/env sh
# Imports the project and runs every test without UI.
set -eu
GODOT="${GODOT:-godot}"
GAME="$(cd "$(dirname "$0")/../game" && pwd)"
"$GODOT" --headless --path "$GAME" --import
"$GODOT" --headless --path "$GAME" --script res://tests/run_tests.gd
