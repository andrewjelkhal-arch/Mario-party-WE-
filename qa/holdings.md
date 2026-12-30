# City permits

A wallet can invest before its first roll in rounds 3, 8 and 13. Permits offer affordable floors and at most one vacant lot at full price. Roll without buying to keep the cash.

* For a first deed, a table of four or more favors vacancies that the most rivals can reach on their next roll. Ties and smaller tables use the nearest vacancy ahead. Only current public positions count.
* Existing landlords get first chance to expand where they are the only owner. Completing a district takes priority. From round 8, if there is no such expansion but there is an eligible floor, a wallet still waiting for a first house choice can instead buy a vacancy within one roll of at least two rivals. Either partner can qualify the team.
* A gold outline marks the selected site. Use left and right or pick a lot marked with a plus. Previewing never spends chips. Only the separate Buy & roll or Build & roll command places an order.

## Did more people get to own a block?

We ran 720 complete 12-round bot games. Each rule used the same 48 starting seeds per table, beginning at 143294. Each cell below compares **floor-only permits → the new permit**. The first two columns count games. A propertyless finish means at least one wallet had no lot when the bell rang. A complete district means one wallet owned all three lots at the end. The next three columns show average purchases per match made with a permit.

| Mode | Propertyless finishes | Complete districts | First deeds | Other lot purchases | Set completions |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 0 → 0 | 3 → 42 | 0.00 → 0.15 | 0.00 → 1.81 | 0.00 → 1.17 |
| 4 FFA | 2 → 0 | 10 → 33 | 0.00 → 0.75 | 0.00 → 1.65 | 0.00 → 0.92 |
| 4 Duos | 0 → 0 | 26 → 47 | 0.00 → 0.04 | 0.00 → 1.08 | 0.00 → 1.40 |
| 8 FFA | 16 → 0 | 6 → 7 | 0.00 → 2.83 | 0.00 → 2.08 | 0.00 → 0.12 |
| 8 Duos | 1 → 0 | 24 → 34 | 0.00 → 0.42 | 0.00 → 1.50 | 0.00 → 0.75 |

At eight individual seats, propertyless finishes fell from 16 to 0 of 48. This includes both luck on the board and bots willing to buy. Players can still decline. Completed districts in this format were 6 and 7 respectively. A permit is a route to ownership, with no guarantee of a complete district.

## What did those choices cost?

Each cell now compares **no permits → floor-only permits → the new permit**. Landing at home and random renovation events can add floors under all three rules. The bots keep 220 chips in reserve when using a permit. A second or third deed competes with a new floor. Watch what friends prefer, especially at two seats, where bots build fewer towers.

| Mode | Extra floors | Wallets with floors | Games with a max tower | Rent paid | House fees |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 1.38 → 5.12 → 2.52 | 1.15 → 1.94 → 1.54 | 0 → 23 → 3 | 261 → 293 → 338 | 55 → 70 → 59 |
| 4 FFA | 2.62 → 9.56 → 7.90 | 2.06 → 3.83 → 3.67 | 0 → 26 → 11 | 958 → 1103 → 1256 | 155 → 180 → 185 |
| 4 Duos | 6.52 → 10.15 → 8.50 | 1.98 → 2.00 → 2.00 | 2 → 29 → 17 | 668 → 767 → 834 | 154 → 170 → 172 |
| 8 FFA | 3.88 → 16.04 → 15.65 | 3.06 → 7.40 → 7.56 | 1 → 33 → 29 | 2869 → 3628 → 3775 | 361 → 447 → 428 |
| 8 Duos | 9.54 → 16.67 → 15.15 | 3.67 → 3.96 → 3.94 | 9 → 38 → 30 | 2690 → 3205 → 3269 | 415 → 480 → 476 |

## Can a late player still catch up?

The lead column counts games in which the unique halfway leader shared or took first place, divided by games with a unique halfway leader. The spread is average final net worth of the richest wallet less that of the poorest. The last column is the mean number of wallets ending below the bots’ 220-chip reserve. The order of choices affects subsequent dice, opponents and venues. These samples alone cannot isolate the influence of a set or establish human win rates.

| Mode | Halfway leader won | Spread in chips | Low cash wallets |
|---|---:|---:|---:|
| 2 FFA | 34/48 → 32/48 → 33/48 | 594 → 553 → 610 | 0.02 → 0.02 → 0.04 |
| 4 FFA | 19/48 → 23/48 → 19/48 | 1138 → 1192 → 1140 | 0.10 → 0.15 → 0.12 |
| 4 Duos | 32/48 → 31/48 → 30/48 | 988 → 1005 → 955 | 0.06 → 0.15 → 0.06 |
| 8 FFA | 18/47 → 18/48 → 18/48 | 1610 → 1694 → 1700 | 0.02 → 0.12 → 0.12 |
| 8 Duos | 21/48 → 20/48 → 17/48 | 1722 → 1883 → 1906 | 0.02 → 0.06 → 0.12 |

## Reproduce

The comparisons use the same 60 Hz arena simulation and 100 ms board updates. The [timing study](pacing.md) uses 60 Hz throughout. The raw records cover [no permits](holdings-before.csv), [floor only](holdings-floors.csv) and [city permits](holdings-after.csv).

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 floors | grep '^BOOK,' | cut -c 6- > qa/holdings-floors.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 current | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
