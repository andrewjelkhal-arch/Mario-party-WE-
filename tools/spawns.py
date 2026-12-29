#!/usr/bin/env python3
"""Measure starting-side effects with matched pairs of ordinary rooftop duels."""
import argparse
import csv
from pathlib import Path
from statistics import mean, stdev
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]


def credit(margin):
    return 1 if margin > 0 else 0 if margin < 0 else 0.5


def compare(text, n, layout):
    assert f"PASS opposite starts / {n} pairs on {layout}" in text
    pairs = list(csv.DictReader(line[6:] for line in text.splitlines() if line.startswith("SPAWN,")))
    assert len(pairs) == n and len({row['world'] for row in pairs}) == n
    players = [dict((k, int(v)) for k, v in row.items()) for row in pairs]
    assert all(row['right_player'] in (row['owner'], row['guest']) and row['course'] == layout for row in players)
    right = [r["right_player"] == r["owner"] for r in players]
    first = [r["owner_score"] for r in players]
    second = [r["opposite_score"] for r in players]
    at_right = [a if side else b for a,b,side in zip(first,second,right)]
    at_left = [b if side else a for a,b,side in zip(first,second,right)]
    # Keep both outcomes together as one observation per arena.
    scores = [(credit(a) + 1 - credit(b)) / 2 for a,b in zip(at_right,at_left)]
    return dict(layout=layout, pairs=n, owner_started_right=sum(right),
                opposite_winners=sum(a*b < 0 for a,b in zip(first,second)),
                owner_wins_if_right=sum(a>0 for a in at_right),
                owner_ties_if_right=at_right.count(0),
                owner_wins_if_left=sum(a>0 for a in at_left),
                owner_ties_if_left=at_left.count(0),
                owner_wins=sum(a>0 for a in first), owner_ties=first.count(0),
                right_credit_pct=f"{mean(scores)*100:.2f}",
                se_points=f"{stdev(scores)*100/n**0.5:.2f}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--read', type=Path, help='Use existing logs named 0.log through 3.log')
    parser.add_argument('--count', type=int, default=1500)
    parser.add_argument('--seed', type=int, default=71300941)
    args = parser.parse_args()
    for layout in range(4):
        if args.read:
            text = (args.read / f"{layout}.log").read_text()
        else:
            run = subprocess.run(["./tools/godot.sh", "--headless", "--path", "game", "--script",
                                  "../tests/spawns.gd", "--", str(layout), str(args.count), str(args.seed)],
                                 cwd=ROOT, text=True, capture_output=True, check=True)
            assert not run.stderr, run.stderr
            text = run.stdout
        record = compare(text,args.count,layout)
        if layout == 0:
            writer = csv.DictWriter(sys.stdout, list(record), lineterminator='\n')
            writer.writeheader()
        writer.writerow(record)


if __name__ == '__main__':
    main()
