# City permits

A wallet can invest before its first roll in rounds 3, 8 and 13. A permit offers normal floor upgrades and at most one full-price vacant lot. A player without deeds sees the next affordable vacancy ahead. Other players can expand only where their wallet is the sole landlord. Completing a district takes priority. No rival loses a lot. The player can always roll and keep the cash.

## Did more people get to own a block?

We ran 720 complete 12-round bot games. Each rule used the same 48 starting seeds per table, beginning at 143294. Each cell below compares **floor-only permits → the new permit**. The first two columns count games. A propertyless finish means at least one wallet had no lot when the bell rang. A complete district means one wallet owned all three lots at the end. The next three columns show average purchases per match made with a permit.

| Mode | Propertyless finishes | Complete districts | First deeds | Second deeds | Set completions |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 0 → 0 | 2 → 39 | 0.00 → 0.15 | 0.00 → 1.79 | 0.00 → 1.08 |
| 4 FFA | 2 → 0 | 7 → 34 | 0.00 → 0.75 | 0.00 → 0.83 | 0.00 → 0.96 |
| 4 Duos | 0 → 0 | 24 → 44 | 0.00 → 0.04 | 0.00 → 0.92 | 0.00 → 1.27 |
| 8 FFA | 18 → 0 | 10 → 13 | 0.00 → 2.81 | 0.00 → 0.04 | 0.00 → 0.27 |
| 8 Duos | 0 → 0 | 19 → 23 | 0.00 → 0.42 | 0.00 → 0.15 | 0.00 → 0.60 |

At eight individual seats, propertyless finishes fell from 18 to 0 of 48. This includes both luck on the board and bots willing to buy. Players can still decline. Completed districts in this format were 10 and 13 respectively. A permit is a route to ownership, with no guarantee of a complete district.

## What did those choices cost?

Each cell now compares **no permits → floor-only permits → the new permit**. Landing at home and random renovation events can add floors under all three rules. The bots keep 220 chips in reserve when using a permit. A second or third deed competes with a new floor. Watch what friends prefer, especially at two seats, where bots build fewer towers.

| Mode | Extra floors | Wallets with floors | Games with a max tower | Rent paid | House fees |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 1.44 → 5.23 → 2.81 | 1.12 → 1.90 → 1.71 | 0 → 22 → 2 | 217 → 244 → 265 | 53 → 67 → 58 |
| 4 FFA | 2.48 → 9.56 → 8.06 | 2.02 → 3.90 → 3.71 | 0 → 25 → 24 | 974 → 1145 → 1237 | 158 → 189 → 200 |
| 4 Duos | 6.35 → 10.19 → 8.94 | 1.96 → 2.00 → 1.96 | 3 → 28 → 12 | 682 → 726 → 806 | 159 → 172 → 166 |
| 8 FFA | 3.71 → 15.94 → 16.94 | 2.96 → 7.33 → 7.90 | 1 → 35 → 36 | 2882 → 3668 → 3775 | 393 → 473 → 452 |
| 8 Duos | 9.77 → 16.94 → 16.71 | 3.62 → 3.98 → 4.00 | 12 → 38 → 37 | 2741 → 3109 → 3226 | 419 → 484 → 474 |

## Can a late player still catch up?

The lead column counts games in which the unique halfway leader shared or took first place, divided by games with a unique halfway leader. The spread is average final net worth of the richest wallet less that of the poorest. The last column is the mean number of wallets ending below the bots’ 220-chip reserve. The order of choices affects subsequent dice, opponents and venues. These samples alone cannot isolate the influence of a set or establish human win rates.

| Mode | Halfway leader won | Spread in chips | Low cash wallets |
|---|---:|---:|---:|
| 2 FFA | 36/48 → 35/48 → 34/48 | 566 → 525 → 534 | 0.02 → 0.08 → 0.10 |
| 4 FFA | 30/48 → 26/48 → 28/48 | 935 → 974 → 1196 | 0.04 → 0.02 → 0.10 |
| 4 Duos | 29/48 → 28/48 → 29/48 | 930 → 879 → 978 | 0.08 → 0.04 → 0.06 |
| 8 FFA | 15/48 → 20/48 → 15/48 | 1590 → 1759 → 1815 | 0.06 → 0.15 → 0.25 |
| 8 Duos | 25/48 → 26/48 → 24/48 | 1878 → 1722 → 1891 | 0.04 → 0.00 → 0.02 |

## Reproduce

The comparisons use the same 60 Hz arena simulation and 100 ms board updates. The [timing study](pacing.md) uses 60 Hz throughout. The raw records cover [no permits](holdings-before.csv), [floor only](holdings-floors.csv) and [city permits](holdings-after.csv).

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 floors | grep '^BOOK,' | cut -c 6- > qa/holdings-floors.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 current | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
