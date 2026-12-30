# City permits

A wallet can invest before its first roll in rounds 3, 8 and 13. A permit offers normal floor upgrades and at most one full-price vacant lot. A player without deeds sees the next affordable vacancy ahead. Other players can expand only where their wallet is the sole landlord. Completing a district takes priority. No rival loses a lot. The player can always roll and keep the cash.

## Did more people get to own a block?

We ran 720 complete 12-round bot games. Each rule used the same 48 starting seeds per table, beginning at 143294. Each cell below compares **floor-only permits → the new permit**. The first two columns count games. A propertyless finish means at least one wallet had no lot when the bell rang. A complete district means one wallet owned all three lots at the end. The next three columns show average purchases per match made with a permit.

| Mode | Propertyless finishes | Complete districts | First deeds | Second deeds | Set completions |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 0 → 0 | 3 → 42 | 0.00 → 0.15 | 0.00 → 1.81 | 0.00 → 1.17 |
| 4 FFA | 2 → 0 | 5 → 32 | 0.00 → 0.75 | 0.00 → 0.96 | 0.00 → 0.88 |
| 4 Duos | 0 → 0 | 28 → 47 | 0.00 → 0.04 | 0.00 → 0.94 | 0.00 → 1.42 |
| 8 FFA | 20 → 0 | 6 → 16 | 0.00 → 2.83 | 0.00 → 0.08 | 0.00 → 0.29 |
| 8 Duos | 1 → 0 | 22 → 33 | 0.00 → 0.42 | 0.00 → 0.17 | 0.00 → 0.88 |

At eight individual seats, propertyless finishes fell from 20 to 0 of 48. This includes both luck on the board and bots willing to buy. Players can still decline. Completed districts in this format were 6 and 16 respectively. A permit is a route to ownership, with no guarantee of a complete district.

## What did those choices cost?

Each cell now compares **no permits → floor-only permits → the new permit**. Landing at home and random renovation events can add floors under all three rules. The bots keep 220 chips in reserve when using a permit. A second or third deed competes with a new floor. Watch what friends prefer, especially at two seats, where bots build fewer towers.

| Mode | Extra floors | Wallets with floors | Games with a max tower | Rent paid | House fees |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 1.38 → 5.12 → 2.52 | 1.15 → 1.94 → 1.54 | 0 → 23 → 3 | 261 → 293 → 338 | 55 → 70 → 59 |
| 4 FFA | 2.46 → 9.27 → 8.38 | 2.15 → 3.85 → 3.88 | 0 → 23 → 18 | 950 → 1193 → 1269 | 160 → 186 → 189 |
| 4 Duos | 6.46 → 9.96 → 8.56 | 1.98 → 2.00 → 2.00 | 2 → 28 → 17 | 674 → 776 → 824 | 156 → 174 → 173 |
| 8 FFA | 3.54 → 15.92 → 17.17 | 2.94 → 7.29 → 7.75 | 0 → 34 → 33 | 2870 → 3615 → 3771 | 380 → 453 → 435 |
| 8 Duos | 10.06 → 16.90 → 16.17 | 3.67 → 3.96 → 4.00 | 10 → 37 → 31 | 2716 → 3256 → 3422 | 417 → 474 → 470 |

## Can a late player still catch up?

The lead column counts games in which the unique halfway leader shared or took first place, divided by games with a unique halfway leader. The spread is average final net worth of the richest wallet less that of the poorest. The last column is the mean number of wallets ending below the bots’ 220-chip reserve. The order of choices affects subsequent dice, opponents and venues. These samples alone cannot isolate the influence of a set or establish human win rates.

| Mode | Halfway leader won | Spread in chips | Low cash wallets |
|---|---:|---:|---:|
| 2 FFA | 34/48 → 32/48 → 33/48 | 594 → 553 → 610 | 0.02 → 0.02 → 0.04 |
| 4 FFA | 20/48 → 17/48 → 16/48 | 1111 → 1158 → 1064 | 0.04 → 0.12 → 0.15 |
| 4 Duos | 31/48 → 32/48 → 38/48 | 868 → 942 → 1000 | 0.04 → 0.17 → 0.00 |
| 8 FFA | 15/48 → 20/48 → 19/48 | 1583 → 1701 → 1711 | 0.10 → 0.23 → 0.21 |
| 8 Duos | 21/48 → 24/48 → 23/48 | 1778 → 1884 → 2198 | 0.02 → 0.04 → 0.10 |

## Reproduce

The comparisons use the same 60 Hz arena simulation and 100 ms board updates. The [timing study](pacing.md) uses 60 Hz throughout. The raw records cover [no permits](holdings-before.csv), [floor only](holdings-floors.csv) and [city permits](holdings-after.csv).

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 floors | grep '^BOOK,' | cut -c 6- > qa/holdings-floors.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 current | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
