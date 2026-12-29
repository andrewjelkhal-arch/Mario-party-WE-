#!/usr/bin/env python3
"""Compare paired seeds across the two investment policies."""
import csv
from statistics import mean
from pathlib import Path

qa = Path(__file__).resolve().parents[1] / 'qa'


def table(name):
    scans = {}
    with (qa / f'holdings-{name}.csv').open() as raw:
        for row in csv.DictReader(raw):
            row = {k: int(v) for k, v in row.items()}
            key = row['seats'], row['duo'], row['seed']
            assert key not in scans
            scans[key] = row
    return scans


a, b = table('before'), table('after')
assert a.keys() == b.keys()
full = [row for key, row in a.items() if key[:2] == (8, 0)]
offers = mean(row['opportunities'] for row in full)
print("# Building permits\n")
print("The first version offered an upgrade only on landing at home. "
      f"Across {len(full)} eight-player free-for-alls, the bots averaged {offers:.2f} "
      "upgrade decisions across the whole table. A few properties also grew through event cards.\n")
print("In the revised game each wallet gets a permit with its first turn of rounds 3 and 8. "
      "The player can pick an eligible holding, pay the normal upgrade price and roll, "
      "or simply roll. Either option uses the existing six-second window. "
      "The regular land-on-your-own-lot upgrades still work. "
      "A fifteen-round game adds a permit in round 13.\n")
print("Each configuration uses 24 seeds twice. Within each cell, the older rule is on the left "
      "and the revised rule on the right. Except for the last two columns, the values are table-wide averages per match.\n")
print("| Mode | Upgrade offers | Wallets ending with upgrades | Extra floors | House income | Rent paid | Games with a max tower | Halfway leader won |")
print("|---|---:|---:|---:|---:|---:|---:|---:|")
for seats, duo in sorted({k[:2] for k in a}):
    keys = [k for k in a if k[:2] == (seats, duo)]
    assert len(keys) == 24
    cells = [f"{seats} {'Duos' if duo else 'FFA'}"]
    for column in ['opportunities','improving_teams','floors','fees','rent','tallest','leading_at_half']:
        values = []
        for source in (a, b):
            if column == 'tallest':
                value = str(sum(source[k][column] == 3 for k in keys))
            elif column == 'leading_at_half':
                value = str(sum(source[k][column] == source[k]['won'] for k in keys))
            else:
                value = f"{mean(source[k][column] for k in keys):.2f}"
            values.append(value)
        cells.append(" → ".join(values))
    print("| " + " | ".join(cells) + " |")
print("\nThe permits give more owners a chance to influence traffic and house income. "
      "The bots favor lots with rivals within one roll. They buy a floor only if they can keep a cash reserve. "
      "Diverging choices change later events. The order of finish is noisy, particularly in eight-player Duos. "
      "Watch for players running out of liquid cash and for stronger early leads during real play. "
      "Full three-lot districts remain rare in large individual games.\n")
print("These simulations measure bot decisions. Repeat the comparison after changes to the rules.\n")
print("""```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```""")
