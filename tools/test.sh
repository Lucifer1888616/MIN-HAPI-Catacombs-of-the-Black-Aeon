#!/usr/bin/env bash
# Headless checks: rules, data, 1000 generated floors, a scripted playthrough and class balance.
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$(command -v godot4 || command -v godot)}"
"$GODOT" --headless --path . --import >/dev/null
"$GODOT" --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
"$GODOT" --headless --fixed-fps 60 --path . res://tests/audit.tscn
"$GODOT" --headless --fixed-fps 60 --path . res://tests/animation_audit.tscn
python3 tools/check_sheets.py
"$GODOT" --headless --fixed-fps 60 --path . res://tests/input_and_balance.tscn -- balance
echo "Input check (needs a display): $GODOT --path . res://tests/input_and_balance.tscn"
