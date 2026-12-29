"""Create a compact calibration report from the paired Godot duel trials."""
import csv
import sys
from collections import defaultdict
from statistics import mean

groups = defaultdict(list)
trials = (line[len("DUEL,"):] for line in sys.stdin if line.startswith("DUEL,"))
for row in csv.DictReader(trials):
    groups[row["game"]].append(row)
assert set(groups) == {"roof", "mine", "ride"}
out = csv.writer(sys.stdout, lineterminator="\n")
out.writerow(["game", "pairs", "standard_wins", "rigged_wins", "loss_to_win",
              "win_to_loss", "standard_seconds", "rigged_seconds"])
for game, rows in groups.items():
    def wins(kind):
        return sum(int(row[kind + "_win"]) for row in rows)

    def seconds(kind):
        return round(mean(float(row[kind + "_seconds"]) for row in rows), 3)

    def flips(start):
        return sum(row["standard_win"] == start and row["rigged_win"] != start for row in rows)

    out.writerow([game, len(rows), wins("standard"), wins("rigged"),
                  flips("0"), flips("1"), seconds("standard"), seconds("rigged")])
