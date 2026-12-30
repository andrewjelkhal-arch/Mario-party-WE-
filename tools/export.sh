#!/bin/sh
# Export the four private playtest targets. Use matching Godot 4.8 templates.
# No network downloads or publishing. Rebuilds only the project's build tree.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/Mac build/Windows build/Linux build/Web build/logs
./tools/verify.sh import
./tools/verify.sh types
if [ "${1:-}" = "--with-link" ] || { [ "$#" -eq 0 ] && [ -f game/web/local-host.json ]; }; then
    set -- Browser Link Mac Windows Linux
elif [ "$#" = 0 ]; then
    set -- Mac Windows Linux Browser
fi
for target in "$@"; do
    if [ "$target" = Link ]; then
        python3 tools/link.py
        continue
    fi
    case "$target" in Mac|Windows|Linux|Browser) :;; *) echo "Unknown target $target"; exit 1;; esac
    log="build/logs/$target.log"
    echo "Exporting $target"
    if ! ./tools/godot.sh --headless --path game --export-release "$target" > "$log" 2>&1; then
        tail -40 "$log"; exit 1
    fi
    if grep -Ei 'SCRIPT ERROR|ERROR:|Failed to (load|export)' "$log"; then exit 1; fi
done
./tools/godot.sh --headless --path game --script ../tools/notices.gd -- "$PWD/build/Notices.txt"
test -s build/Notices.txt
echo 'Exports complete'
