#!/usr/bin/env bash
# Run from source with an installed Godot 4.
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$(command -v godot4 || command -v godot)}"
[ -d .godot ] || "$GODOT" --headless --path . --import
exec "$GODOT" --path . "$@"
