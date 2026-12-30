#!/usr/bin/env python3
"""Compare paired seeds across three investment policies."""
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


original, floors, current = table('before'), table('floors'), table('after')
assert original.keys() == current.keys() == floors.keys()
modes = sorted({k[:2] for k in current})


def lookup(cfg, mode):
    rows = [row for key, row in cfg.items() if key[:2] == mode]
    assert len(rows) == 48
    return rows


def label(mode):
    seats, duo = mode
    return f"{seats} {'Duos' if duo else 'FFA'}"


def compare(mode, policies, metrics):
    groups = [lookup(policy, mode) for policy in policies]
    values = [" → ".join(str(metric(group)) for group in groups) for metric in metrics]
    print("| " + " | ".join([label(mode)] + values) + " |")


def average(field, precision=2):
    return lambda rows: f"{mean(row[field] for row in rows):.{precision}f}"


def missing(rows):
    return sum(row['funded_teams'] < row['seats'] // (1 + row['duo']) for row in rows)


def districts(rows):
    return sum(row['sets'] > 0 for row in rows)


def front(rows):
    return str(sum(row['half_won'] for row in rows)) + "/" + str(sum(row['leader_hold'] for row in rows))


def towers(rows):
    return sum(row['tallest'] == 3 for row in rows)


print("""# City permits

A wallet can invest before its first roll in rounds 3, 8 and 13. Permits offer affordable floors and at most one vacant lot at full price. Roll without buying to keep the cash.

* For a first deed, a table of four or more favors vacancies that the most rivals can reach on their next roll. Ties and smaller tables use the nearest vacancy ahead. Only current public positions count.
* Existing landlords get first chance to expand where they are the only owner. Completing a district takes priority. From round 8, if there is no such expansion but there is an eligible floor, a wallet still waiting for a first house choice can instead buy a vacancy within one roll of at least two rivals. Either partner can qualify the team.
* A gold outline marks the selected site. Use left and right or pick a lot marked with a plus. Previewing never spends chips. Only the separate Buy & roll or Build & roll command places an order.

## Did more people get to own a block?

We ran 720 complete 12-round bot games. Each rule used the same 48 starting seeds per table, beginning at 143294. Each cell below compares **floor-only permits → the new permit**. The first two columns count games. A propertyless finish means at least one wallet had no lot when the bell rang. A complete district means one wallet owned all three lots at the end. The next three columns show average purchases per match made with a permit.

| Mode | Propertyless finishes | Complete districts | First deeds | Other lot purchases | Set completions |
|---|---:|---:|---:|---:|---:|""")
for mode in modes:
    compare(mode, (floors, current), [missing, districts, average('first_deeds'), average('expansions'), average('set_completions')])

full = (8, 0)
print(f"""
At eight individual seats, propertyless finishes fell from {missing(lookup(floors, full))} to {missing(lookup(current, full))} of 48. This includes both luck on the board and bots willing to buy. Players can still decline. Completed districts in this format were {districts(lookup(floors, full))} and {districts(lookup(current, full))} respectively. A permit is a route to ownership, with no guarantee of a complete district.

## What did those choices cost?

Each cell now compares **no permits → floor-only permits → the new permit**. Landing at home and random renovation events can add floors under all three rules. The bots keep 220 chips in reserve when using a permit. A second or third deed competes with a new floor. Watch what friends prefer, especially at two seats, where bots build fewer towers.

| Mode | Extra floors | Wallets with floors | Games with a max tower | Rent paid | House fees |
|---|---:|---:|---:|---:|---:|""")
for mode in modes:
    compare(mode, (original, floors, current), [average('floors'), average('improving_teams'), towers, average('rent', 0), average('fees', 0)])
print("""
## Can a late player still catch up?

The lead column counts games in which the unique halfway leader shared or took first place, divided by games with a unique halfway leader. The spread is average final net worth of the richest wallet less that of the poorest. The last column is the mean number of wallets ending below the bots’ 220-chip reserve. The order of choices affects subsequent dice, opponents and venues. These samples alone cannot isolate the influence of a set or establish human win rates.

| Mode | Halfway leader won | Spread in chips | Low cash wallets |
|---|---:|---:|---:|""")
for mode in modes:
    compare(mode, (original, floors, current), [front, average('spread', 0), average('cash_poor')])
print("""
## Reproduce

The comparisons use the same 60 Hz arena simulation and 100 ms board updates. The [timing study](pacing.md) uses 60 Hz throughout. The raw records cover [no permits](holdings-before.csv), [floor only](holdings-floors.csv) and [city permits](holdings-after.csv).

```sh""")
for policy, suffix in [('baseline', 'before'), ('floors', 'floors'), ('current', 'after')]:
    print(f"./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 {policy} "
          f"| grep '^BOOK,' | cut -c 6- > qa/holdings-{suffix}.csv")
print("python3 tools/holdings.py > qa/holdings.md\n```")
