#!/usr/bin/env sh
# Launcher for the portable build. Extra arguments are passed to the game.
cd "$(dirname "$(readlink -f "$0")")" || exit 1
exec ./MinHapi.x86_64 "$@"
