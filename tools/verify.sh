#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp)
trap 'rm -f "$out"' EXIT
check_godot() {
    if ! ./tools/godot.sh --headless --path game "$@" > "$out" 2>&1; then
        cat "$out"
        exit 1
    fi
    if grep -Eq 'SCRIPT ERROR|ERROR:|Assertion failed|Parse Error|Failed to load' "$out"; then
        cat "$out"
        exit 1
    fi
}
case "${1:-all}" in
    import) check_godot --editor --quit; echo "Asset import OK";;
    types)
        if [ ! -d game/.godot/imported ]; then check_godot --editor --quit; fi
        check_godot --script res://check.gd
        cat "$out"
        ;;
    test)
        if [ ! -d game/.godot/imported ]; then check_godot --editor --quit; fi
        check_godot --script ../tests/run.gd
        cat "$out"
        grep -q '^PASS' "$out"
        check_godot --script ../tests/network.gd
        cat "$out"
        grep -q '^PASS network' "$out"
        check_godot --script ../tests/app.gd
        cat "$out"
        grep -q '^PASS app' "$out"
        ;;
    all) "$0" types; "$0" test ;;
    *) echo "Usage: $0 [import|types|test|all]"; exit 1 ;;
esac
