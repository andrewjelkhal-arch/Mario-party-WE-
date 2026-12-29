#!/bin/sh
set -eu
if [ -n "${GODOT_BIN:-}" ]; then
    exec "$GODOT_BIN" "$@"
elif command -v godot4 >/dev/null; then
    exec godot4 "$@"
elif command -v godot >/dev/null; then
    exec godot "$@"
elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
    exec /Applications/Godot.app/Contents/MacOS/Godot "$@"
fi
echo 'Install Godot 4.8 and set GODOT_BIN to the executable.' >&2
exit 1
