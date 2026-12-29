"""Summarize strategy probes from tests/field.gd in one or more files."""
from collections import defaultdict
import csv
from statistics import mean
import sys

for arg in sys.argv[1:]:
    groups = defaultdict(list)
    with open(arg) as file:
        for record in csv.DictReader(line[6:] for line in file if line.startswith("PROBE,")):
            groups[(record["game"], record["seats"], record["strategy"])].append(record)
    print(arg)
    print("Game Seats Strategy   n  Win% Rank   Score   Margin Time  Hits Changes")
    for (game,seats,style), rows in groups.items():
        def avg(key):
            return mean(float(row[key]) for row in rows)
        pct = mean(int(row['place'])==1 for row in rows)*100
        print(f"{game} {seats:>5} {style:8} {len(rows):>3} {pct:5.1f} {avg('place'):4.2f} {avg('score'):7.2f} {avg('margin'):7.2f} {avg('seconds'):4.1f} {avg('groups'):5.1f} {avg('lead_changes'):4.1f}")
