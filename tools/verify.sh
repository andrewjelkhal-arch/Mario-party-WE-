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
check_graphics() {
    if ! ./tools/godot.sh --path game --audio-driver Dummy "$@" > "$out" 2>&1; then
        cat "$out"
        exit 1
    fi
    cat "$out"
    if grep -Eq 'SCRIPT ERROR|ERROR:|Assertion failed|Parse Error|Failed to load' "$out"; then exit 1; fi
}
case "${1:-all}" in
    import) check_godot --editor --quit; echo "Asset import OK";;
    models)
        check_graphics --resolution 864x486 --script ../tools/table_art.gd
        grep -q '^Verified ' "$out"
        ;;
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
        check_godot --script ../tests/debuts.gd
        cat "$out"
        grep -q '^PASS debuts' "$out"
        check_godot --script ../tests/standby.gd
        cat "$out"
        grep -q '^PASS standby' "$out"
        check_godot --script ../tests/mixed.gd
        cat "$out"
        grep -q '^PASS mixed' "$out"
        check_godot --script ../tests/claims.gd
        cat "$out"
        grep -q '^PASS claims' "$out"
        check_godot --script ../tests/partner.gd
        cat "$out"
        grep -q '^PASS partner' "$out"
        check_godot --script ../tests/matching.gd
        cat "$out"
        grep -q '^PASS matching' "$out"
        check_godot --script ../tests/terms.gd
        cat "$out"
        grep -q '^PASS terms' "$out"
        check_godot --script ../tests/auction.gd
        cat "$out"
        grep -q '^PASS auctions' "$out"
        check_godot --script ../tests/actions.gd
        cat "$out"
        grep -q '^PASS actions' "$out"
        check_godot --script ../tests/drills.gd
        cat "$out"
        grep -q '^PASS drills' "$out"
        check_godot --script ../tests/practice_book.gd
        cat "$out"
        grep -q '^PASS practice book' "$out"
        check_godot --script ../tests/trial_paths.gd
        cat "$out"
        grep -q '^PASS trial paths' "$out"
        check_godot --script ../tests/variants.gd
        cat "$out"
        grep -q '^PASS objectives' "$out"
        check_godot --script ../tests/roll_off.gd
        cat "$out"
        grep -q '^PASS roll-off' "$out"
        check_godot --script ../tests/ledger.gd
        cat "$out"
        grep -q '^PASS ledger' "$out"
        check_godot --script ../tests/recap.gd
        cat "$out"
        grep -q '^PASS recap' "$out"
        check_godot --script ../tests/saves.gd
        cat "$out"
        grep -q '^PASS saves' "$out"
        check_godot --script ../tests/snapshots.gd --quit-after 120
        cat "$out"
        grep -q '^PASS snapshots' "$out"
        check_godot --script ../tests/course_order.gd
        cat "$out"
        grep -q '^PASS course order' "$out"
        check_godot --script ../tests/rotation.gd
        cat "$out"
        grep -q '^PASS rotation' "$out"
        check_godot --script ../tests/pad.gd
        cat "$out"
        grep -q '^PASS input' "$out"
        check_godot --script ../tests/seats.gd --quit-after 350
        cat "$out"
        grep -q '^PASS seats' "$out"
        check_godot --script ../tests/tablet.gd --quit-after 350
        cat "$out"
        grep -q '^PASS tablet' "$out"
        check_godot --script ../tests/surface.gd --quit-after 360
        cat "$out"
        grep -q '^PASS surface' "$out"
        check_godot --script ../tests/lesson.gd
        cat "$out"
        grep -q '^PASS lesson' "$out"
        check_godot --script ../tests/untimed.gd
        cat "$out"
        grep -q '^PASS untimed' "$out"
        check_godot --script ../tests/options.gd
        cat "$out"
        grep -q '^PASS options' "$out"
        check_godot --script ../tests/netinput.gd
        cat "$out"
        grep -q '^PASS guest input' "$out"
        check_godot --script ../tests/deadline.gd
        cat "$out"
        grep -q '^PASS deadline' "$out"
        check_godot --script ../tests/sending.gd --quit-after 600
        cat "$out"
        grep -q '^PASS sending' "$out"
        check_godot --script ../tests/touch_layout.gd --quit-after 600
        cat "$out"
        grep -q '^PASS touch layout' "$out"
        check_godot --script ../tests/permit_map.gd --quit-after 600
        cat "$out"
        grep -q '^PASS permit map' "$out"
        check_godot --script ../tests/network.gd --quit-after 240
        cat "$out"
        grep -q '^PASS network' "$out"
        check_godot --script ../tests/hosted.gd --quit-after 240
        cat "$out"
        grep -q '^PASS hosted' "$out"
        check_godot --script ../tests/wire.gd --quit-after 60
        cat "$out"
        grep -q '^PASS wire' "$out"
        check_godot --script ../tests/motion.gd --quit-after 120
        cat "$out"
        grep -q '^PASS motion' "$out"
        check_godot --script ../tests/watch.gd --quit-after 360
        cat "$out"
        grep -q '^PASS watch' "$out"
        check_godot --script ../tests/highlights.gd
        cat "$out"
        grep -q '^PASS highlights' "$out"
        check_godot --script ../tests/kept.gd --quit-after 360
        cat "$out"
        grep -q '^PASS kept' "$out"
        check_godot --script ../tests/library.gd --quit-after 1250
        cat "$out"
        grep -q '^PASS replay browser' "$out"
        check_godot --script ../tests/announcer.gd
        cat "$out"
        grep -q '^PASS booth' "$out"
        check_godot --script ../tests/parts.gd
        cat "$out"
        grep -q '^PASS parts' "$out"
        check_godot --script ../tests/showtime.gd
        cat "$out"
        grep -q '^PASS showtime' "$out"
        check_godot --script ../tests/shove.gd
        cat "$out"
        grep -q '^PASS shove' "$out"
        check_godot --script ../tests/house.gd --quit-after 1200
        cat "$out"
        grep -q '^PASS house' "$out"
        check_godot --script ../tests/challenges.gd --quit-after 1200
        cat "$out"
        grep -q '^PASS challenges' "$out"
        check_godot --script ../tests/app.gd
        cat "$out"
        grep -q '^PASS app' "$out"
        node tests/recording.mjs
        # Replay both sides of the promotional duel with the real match,
        # billing, staging and mix. The final encode is a separate release job.
        check_godot --quit-after 2200 --script ../tools/reel.gd -- --booth
        grep -E '^REEL 1326 frames  /  0 errors' "$out"
        ;;
    link)
        python3 tools/link.py --check-local
        check_godot --script ../tests/share.gd --quit-after 6000
        cat "$out"
        grep -q '^PASS share' "$out"
        ;;
    network)
        check_godot --script ../tests/soak.gd --quit-after 60
        cat "$out"
        grep -q '^PASS soak' "$out"
        check_godot --script ../tests/soak.gd --quit-after 60 -- eight solo
        cat "$out"
        grep -q '^PASS soak' "$out"
        ;;
    table)
        check_godot --script ../tests/fulltable.gd --quit-after 60
        cat "$out"
        grep -q '^PASS full table / 7 guest closures' "$out"
        check_godot --script ../tests/fulltable.gd --quit-after 60 -- duo extended
        cat "$out"
        grep -q '^PASS full table / 7 guest closures' "$out"
        ;;
    tracking)
        check_godot --script ../tests/tracking.gd
        cat "$out"
        grep -q '^PASS tracking' "$out"
        check_godot --script ../tests/duel_lens.gd
        cat "$out"
        grep -q '^PASS duel lens' "$out"
        check_godot --script ../tests/sightlines.gd
        cat "$out"
        grep -q '^PASS sightlines' "$out"
        check_godot --script ../tests/signs.gd
        cat "$out"
        grep -q '^PASS signs' "$out"
        check_godot --script ../tests/treasure.gd
        cat "$out"
        grep -q '^PASS treasure' "$out"
        check_godot --script ../tests/orbit.gd
        cat "$out"
        grep -q '^PASS orbit' "$out"
        ;;
    graphics)
        check_graphics --resolution 864x486 --script ../tools/table_art.gd -- --compare
        grep -q '^Verified ' "$out"
        check_graphics --resolution 864x486 --script ../tests/parts.gd
        grep -q '^PASS parts' "$out"
        check_graphics --resolution 864x486 --script ../tests/travel.gd
        grep -q '^PASS travel' "$out"
        check_graphics --resolution 864x486 --script ../tests/cutaway.gd
        grep -q '^PASS cutaway' "$out"
        check_graphics --resolution 960x540 --script ../tests/house.gd --quit-after 1200
        grep -q '^PASS house' "$out"
        check_graphics --resolution 960x540 --script ../tests/challenges.gd --quit-after 1200
        grep -q '^PASS challenges' "$out"
        check_graphics --resolution 1280x720 --script ../tests/app.gd -- step=45 readability
        grep -q '^PASS app' "$out"
        check_graphics --resolution 576x326 --script ../tests/rivals.gd --quit-after 3000
        grep -q '^PASS rivals' "$out"
        ;;
    all) "$0" types; "$0" test ;;
    *) echo "Usage: $0 [import|models|types|test|link|network|table|tracking|graphics|all]"; exit 1 ;;
esac
