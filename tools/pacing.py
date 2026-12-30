#!/usr/bin/env python3
"""Reprice the same match traces at alternative decision times, in seconds."""
from csv import DictReader
from math import ceil
from pathlib import Path
from statistics import mean

SOURCE = Path(__file__).resolve().parents[1] / "qa" / "season.csv"
PROFILES = {
    "Bot clocks": None,
    "2 / 5 / 7": (2, 5, 7),
    "3 / 6 / 8": (3, 6, 8),
    "4 / 7 / 10": (4, 7, 10),
    "Auto / 7 / 10": (1.0, 7, 10),
    "6 / 10 / 10": (6, 10, 10),
    "30 / 30 / 30": (30, 30, 30),
}


def seconds(row, profile):
    if profile is None:
        return row["seconds"]
    roll, choice, order = profile
    # Each permit is a choice made in lieu of the ordinary roll.
    return (row["fixed_ms"] / 1000 + (row["rolls"] - row["permits"]) * roll
            + (row["permits"] + row["choices"]) * choice
            + (row["main_orders"] + row["auctions"] + row["prop_orders"]) * order)


def clock(sec):
    minutes, remainder = divmod(round(sec), 60)
    return f"{minutes}:{remainder:02}"


def read(path):
    with path.open() as file:
        rows = [{k: int(v) for k, v in row.items()} for row in DictReader(file)]
    assert rows, f"Missing simulation output in {path}"
    assert len(set((r["seats"], r["duo"], r["seed"]) for r in rows)) == len(rows)
    for r in rows:
        assert r["rolls"] == 12 * r["seats"]
        assert r["fast_rolls"] == r["short_choices"] == 0
        assert r["choice_ms"] == 30000
        assert r["paired_finishes"] <= 4
        assert 0 <= r["sold"] <= r["auctions"] <= 6
        assert 0 <= r["short_choices"] <= r["choices"]
        assert r["commission"] >= 0
        assert r["markets"] == r["main_orders"] == r["roof"] + r["mine"] + r["ride"]
        assert abs(r["seconds"] - (r["fixed_seconds"] + r["action_seconds"])) <= 1
        assert r["rig"] + r["cut"] == r["duels"] and 1 <= r["duels"] <= 12
    return rows


def main():
    rows = read(SOURCE)
    stress = read(SOURCE.with_name('clock-stress.csv'))
    assert len(rows) == 480 and len(stress) == 192
    assert all(r['seats'] == 8 and r['cut'] == 0 for r in stress)
    print("# What fits inside 45 minutes?\n")
    print(f"These {len(rows)} complete 12-round bot matches use the playable simulation. "
          "Both board and action games run at 60 Hz. "
          "Match time excludes loading, lobby, pauses and postgame replays.\n")
    print("Each row after the bot baseline substitutes a fixed number of seconds to roll, "
          "make one buying, rent or owner decision and close a betting window. "
          "All decisions now allow 30 seconds by default, including bids, dice predictions and permits. "
          "Simultaneous bets count once. Auto assumes one second for each ordinary roll. "
          "The last row each time models taking every timer to its limit. "
          "These estimates keep the same rolls, choices, contests and results. "
          "No people took part.\n")
    print("| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |")
    print("|---|---|---:|---:|---:|---:|---:|")
    for seats, duo in sorted(set((r["seats"], r["duo"]) for r in rows)):
        subset = [r for r in rows if (r["seats"], r["duo"]) == (seats, duo)]
        for title, profile in PROFILES.items():
            values = sorted(seconds(r, profile) for r in subset)
            p95 = values[ceil(0.95 * len(values)) - 1]
            over = sum(v > 45 * 60 for v in values)
            print(f"| {seats} {'Duos' if duo else 'FFA'} | {title} | {len(values)} "
                  f"| {clock(mean(values))} | {clock(p95)} | {clock(values[-1])} | {over} |")
    full = [r for r in rows if r['seats'] == 8]
    profile = PROFILES["4 / 7 / 10"]
    before = [seconds(r, profile) for r in full]
    after = [seconds(r, PROFILES["Auto / 7 / 10"]) for r in full]
    count = sum(t > 2700 for t in before)
    print(f"\nAt 4 / 7 / 10, {count} of {len(full)} eight-seat matches with manual rolls "
          f"would go over 45 minutes. Switching on Auto roll on every device brings that figure "
          f"to {sum(t>2700 for t in after)}. The average saving is {clock(mean(before)-mean(after))}.")
    paired = [r for r in full if not r["duo"]]
    print(f"\nThe eight-seat free-for-all games included {sum(r['paired_finishes'] for r in paired)} "
          f"temporary crew races in {len(paired)*4} race finales. "
          "The other races used solo cars. Pending rent disputes can require solo assignments.")
    print(f"\nThe full tables offered {sum(r['auctions'] for r in full)} auctions. "
          f"{sum(r['sold'] for r in full)} sold. Sellers received a combined "
          f"{sum(r['commission'] for r in full):,} chips.")
    print("\n## What if everyone waits?\n")
    print("An independent stress run uses actual 60 Hz clocks with eight scripted seats. "
          "Each seat waits until the last tick. The script builds when possible, lists every eligible "
          "lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting "
          "window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, "
          "34 seconds and a shorter course in the mine. Duels and finales share course history "
          "and reserve all four layouts for the full table. Full finales stay at 39, 48 and 42 seconds. "
          "From round three, eight-seat tables spend 25% less time on ordinary move animations. "
          "A permit purchase keeps its full reveal. Subsequent rent claims show both faces and "
          "the double-rent risk in a 1.3-second card. All decisions keep their clocks. "
          "The first 64 matches were used for timing comparisons. The remaining 128 use separate "
          "seeds. These runs exercise high load. Different rolls and decisions could take longer.\n")
    print("| Mode | Stress matches | Mean | Longest | Over 45 min |")
    print("|---|---:|---:|---:|---:|")
    for d in (0, 1):
        times = [r['seconds'] for r in stress if r['duo'] == d]
        print(f"| {'Duos' if d else 'FFA'} | {len(times)} | {clock(mean(times))} "
              f"| {clock(max(times))} | {sum(t>2700 for t in times)} |")
    print("\nThe upper tail matters more than the mean for an eight-person stream. "
          "Track the actual wall clock from launch to the standings in five real sessions. "
          "Log a pause separately. Ask observers to write down long waits before suggesting changes.")
    print("\nReproduce the data from the repository root.\n")
    print("```sh\n./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 "
          "| grep '^SEASON,' | cut -c 8- > qa/season.csv\n"
          "./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress "
          "| grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv\n"
          "./tools/godot.sh --headless --path game --script ../tests/season.gd -- 64 8 728917 stress "
          "| grep '^SEASON,8,' | cut -c 8- >> qa/clock-stress.csv\n"
          "python3 tools/pacing.py > qa/pacing.md\npython3 tools/pacing.py --embed\n```")


def render_dashboard():
    """Store just the numeric simulation fields in a standalone offline page."""
    import json
    path = SOURCE.parents[1] / "design" / "pacing.html"
    keys = ("seats", "duo", "seed", "seconds", "duels", "queued", "matched", "rolls",
            "choices", "main_orders", "prop_orders", "permits", "auctions", "fixed_ms", "play_ms")
    normal = read(SOURCE)
    stress = read(SOURCE.with_name("clock-stress.csv"))
    assert len(normal) == 480 and len(stress) == 192
    traces = [[r[k] for k in keys] for r in normal]
    late = [[r["duo"], r["seconds"]] for r in stress]
    payload = json.dumps(dict(keys=keys, matches=traces, stress=late), separators=(",", ":"))
    html = path.read_text()
    start = html.index('>', html.index('<script id="traces"')) + 1
    finish = html.index("</script>", start)
    return path, html[:start] + payload + html[finish:]


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--embed", action="store_true", help="Refresh design/pacing.html")
    group.add_argument("--check", action="store_true", help="Verify embedded traces")
    args = parser.parse_args()
    if args.embed or args.check:
        target, html = render_dashboard()
        if args.embed:
            target.write_text(html)
        elif html != target.read_text():
            raise SystemExit("Stale pacing data. Run python3 tools/pacing.py --embed")
    else:
        main()
