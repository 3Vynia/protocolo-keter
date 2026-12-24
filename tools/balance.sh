#!/bin/sh
# Simulates complete runs and summarises the balance per encounter.
# Usage: tools/balance.sh [number of runs] [character] [threat level]
set -e
cd "$(dirname "$0")/../game"
"${GODOT:-godot}" --headless --path . --script res://tests/balance.gd -- "${1:-400}" "${2:-field_agent}" "${3:-0}"
