#!/usr/bin/env bash
# Run Ember & Fang with the Godot 4.7 build vendored in this folder.
# Extra arguments are passed through to Godot, e.g.:
#   ./run.sh --headless res://tests/test_runner.tscn
#   ./run.sh res://scenes/main.tscn -- --auto-start --capture=/tmp/shot.png
set -euo pipefail
cd "$(dirname "$0")"

LOCAL="tools/Godot.app/Contents/MacOS/Godot"

if [[ -x "$LOCAL" ]]; then
	exec "$LOCAL" --path "$PWD" "$@"
elif command -v godot >/dev/null 2>&1; then
	exec godot --path "$PWD" "$@"
else
	echo "Godot 4.7 not found." >&2
	echo "Expected $PWD/$LOCAL, or a 'godot' executable on PATH." >&2
	echo "Install Godot 4.7 or restore tools/Godot.app." >&2
	exit 127
fi
