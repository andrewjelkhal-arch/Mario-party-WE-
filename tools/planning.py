#!/usr/bin/env python3
"""Check the room estimates and print the comparison used for qa/setup.md."""
from ast import literal_eval
from collections import defaultdict
from csv import DictReader
from math import ceil
from statistics import mean

from pacing import SOURCE, clock, read, seconds


def plans():
    text = (SOURCE.parents[1] / "game" / "core" / "config.gd").read_text()
    matrix = literal_eval(text.partition("const PLAN_MINUTES = ")[2].partition("\n}")[0] + "\n}")
    groups = defaultdict(list)
    with SOURCE.with_name("presets.csv").open() as file:
        for line in DictReader(file):
            groups[int(line["rounds"]), int(line["seats"])].append({k: int(v) for k, v in line.items()})
    for row in read(SOURCE):
        groups[12, row["seats"]].append(row)
    assert len(groups) == 28 and sum(map(len, groups.values())) == 1020
    for (rounds, size), rows in sorted(groups.items()):
        formats = [0, 1] if size in (4, 6, 8) else [0]
        samples = 48 if rounds == 12 else 18
        assert len(rows) == samples * len(formats)
        assert len(set((r["duo"], r["seed"]) for r in rows)) == len(rows)
        assert all(r["duo"] in formats and r["rolls"] == rounds * size for r in rows)
        assert all(r["markets"] == r["duels"] + rounds == r["main_orders"] for r in rows)
        # The menu offers one range that covers both formats. Combine
        # their intervals, keeping the faster bot baseline for the low end.
        fast = min(mean(r["seconds"] for r in rows if r["duo"] == d) for d in formats)
        medium = mean(seconds(r, (3, 6, 8)) for r in rows)
        late = max(seconds(r, (6, 10, 10)) for r in rows)
        low, high = matrix[rounds][size - 2]
        assert [low, high] == [max(1, round(fast / 300)) * 5, ceil(late / 300) * 5]
        assert low * 60 <= medium <= high * 60
        yield (rounds, size, len(rows), clock(fast), clock(medium), clock(late), f"{low}–{high}")


if __name__ == "__main__":
    print("| Rounds | Seats | Matches | Faster bot mean | Mean at 3 / 6 / 8 | Longest at 6 / 10 / 10 | Menu minutes |")
    print("|---:|---:|---:|---:|---:|---:|---:|")
    for values in plans():
        print("| " + " | ".join(map(str, values)) + " |")
