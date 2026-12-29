#!/usr/bin/env python3
"""Compare ordinary and landlord runs pairwise, holding world and players fixed."""
from concurrent.futures import ThreadPoolExecutor
from csv import DictReader, DictWriter
from pathlib import Path
from statistics import mean
from subprocess import run
import argparse
import sys

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ("roof", "mine", "ride")
COUNT = 1500
SEED = 71300941


def collect(source, course, logs):
    game = SOURCES.index(source)
    name = f"{game}-{course}.txt"
    path = logs / name if logs else None
    cmd = ["./tools/godot.sh", "--headless", "--path", "game", "--script", "../tests/balance.gd", "--",
           str(COUNT), str(game), str(SEED), str(course)]
    result = run(cmd, cwd=ROOT, text=True, capture_output=True, check=True)
    if result.stderr or "ERROR" in result.stdout:
        raise RuntimeError(f"{name} {result.stderr} {result.stdout[-500:]}")
    if path:
        path.write_text(result.stdout)
    data = [line[5:] for line in result.stdout.splitlines() if line.startswith("DUEL,")]
    pairs = list(DictReader(data))
    assert len(pairs) == COUNT
    assert all(r['game'] == source and r['owner'] != r['attacker'] for r in pairs)
    ids = [(r['seed'], r['owner'], r['attacker']) for r in pairs]
    assert len(set(ids)) == len(ids)

    def sum_int(key):
        return sum(int(r[key]) for r in pairs)

    def seconds(key):
        return f"{mean(float(r[key]) for r in pairs):.3f}"

    row = dict(game=source, course=course, pairs=len(pairs), ordinary_wins=sum_int("standard_win"),
               rigged_wins=sum_int("rigged_win"), ordinary_ties=sum_int("standard_tie"),
               rigged_ties=sum_int("rigged_tie"), ordinary_seconds=seconds("standard_seconds"),
               rigged_seconds=seconds("rigged_seconds"))
    for before in ("loss", "tie", "win"):
        for after in ("loss", "tie", "win"):
            row[before + "_to_" + after] = 0
    for r in pairs:
        def outcome(kind):
            return "tie" if int(r[kind+"_tie"]) else ("win" if int(r[kind+"_win"]) else "loss")
        row[outcome("standard") + "_to_" + outcome("rigged")] += 1
    return ids, row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--logs", type=Path, help="Write raw runs into a new directory")
    parser.add_argument("--jobs", type=int, choices=(1, 2, 3, 4), default=3)
    args = parser.parse_args()
    if args.logs:
        args.logs.mkdir()
    with ThreadPoolExecutor(args.jobs) as pool:
        runs = [pool.submit(collect, name, course, args.logs) for course in range(4) for name in SOURCES]
        rows = [task.result() for task in runs]
    assert all(run[0] == rows[0][0] for run in rows)
    writer = DictWriter(sys.stdout, fieldnames=list(rows[0][1]), lineterminator="\n")
    writer.writeheader()
    for _, record in sorted(rows, key=lambda item: (SOURCES.index(item[1]["game"]), item[1]["course"])):
        writer.writerow(record)


if __name__ == "__main__":
    main()
