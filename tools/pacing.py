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
}


def seconds(row, profile):
    if profile is None:
        return row["seconds"]
    roll, choice, order = profile
    permits = row['permits']
    return (row["fixed_seconds"] + (row["rolls"] - permits) * roll + permits * min(choice, 6)
            + row["choices"] * choice + row["main_orders"] * order
            + row["prop_orders"] * min(7, order))


def clock(sec):
    minutes, remainder = divmod(round(sec), 60)
    return f"{minutes}:{remainder:02}"


def main():
    with SOURCE.open() as file:
        rows = [{k: int(v) for k, v in row.items()} for row in DictReader(file)]
    assert len(set((r["seats"], r["duo"], r["seed"]) for r in rows)) == len(rows)
    for r in rows:
        assert r["rolls"] == 12 * r["seats"]
        assert r["markets"] == r["main_orders"] == r["roof"] + r["mine"] + r["ride"]
        assert abs(r["seconds"] - (r["fixed_seconds"] + r["action_seconds"])) <= 1
        assert r["rig"] + r["cut"] == r["duels"] and 1 <= r["duels"] <= 12
    print("# What fits inside 45 minutes?\n")
    print(f"These {len(rows)} complete 12-round bot matches use the playable simulation. "
          "The action games run at 60 Hz. Board time advances in 0.1-second steps. "
          "Match time excludes loading, lobby, pauses and postgame replays.\n")
    print("Each row after the bot baseline substitutes a fixed number of seconds to roll, "
          "make one buying, rent or owner decision and close a betting window. "
          "A three-dice window is capped at seven seconds. A group of simultaneous "
          "bets counts once. Permit rolls use the decision time, capped at six seconds. "
          "Auto assumes one second on ordinary rolls. The orders of choices, "
          "rolls, contests and outcomes stay fixed. These are sensitivity estimates. "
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
    print("\nThe upper tail matters more than the mean for an eight-person stream. "
          "Track the actual wall clock from launch to the standings in five real sessions. "
          "Log a pause separately. Ask observers to write down long waits before suggesting changes.")
    print("\nReproduce the data from the repository root.\n")
    print("```sh\n./tools/godot.sh --headless --path game --script ../tests/season.gd -- 40 "
          "| grep '^SEASON,' | cut -c 8- > qa/season.csv\npython3 tools/pacing.py > qa/pacing.md\n```")


if __name__ == "__main__":
    main()
