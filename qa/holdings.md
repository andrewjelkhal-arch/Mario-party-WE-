# City permits

A wallet can invest before its first roll in rounds 3, 8 and 13. A permit offers normal floor upgrades and at most one full-price vacant lot. A player without deeds sees the next affordable vacancy ahead. Other players can expand only where their wallet is the sole landlord. Completing a district takes priority. No rival loses a lot. The player can always roll and keep the cash.

## Did more people get to own a block?

We ran 720 complete 12-round bot games. Each rule used the same 48 starting seeds per table, beginning at 143294. Each cell below compares **floor-only permits → the new permit**. The first two columns count games. A propertyless finish means at least one wallet had no lot when the bell rang. A complete district means one wallet owned all three lots at the end. The next three columns show average purchases per match made with a permit.

| Mode | Propertyless finishes | Complete districts | First deeds | Second deeds | Set completions |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 0 → 0 | 3 → 40 | 0.00 → 0.15 | 0.00 → 1.77 | 0.00 → 1.15 |
| 4 FFA | 2 → 0 | 7 → 31 | 0.00 → 0.75 | 0.00 → 0.85 | 0.00 → 0.77 |
| 4 Duos | 0 → 0 | 25 → 46 | 0.00 → 0.04 | 0.00 → 0.98 | 0.00 → 1.21 |
| 8 FFA | 14 → 0 | 6 → 6 | 0.00 → 2.83 | 0.00 → 0.02 | 0.00 → 0.17 |
| 8 Duos | 0 → 0 | 16 → 26 | 0.00 → 0.42 | 0.00 → 0.15 | 0.00 → 0.71 |

At eight individual seats, propertyless finishes fell from 14 to 0 of 48. This includes both luck on the board and bots willing to buy. Players can still decline. Completed districts in this format were 6 and 6 respectively. A permit is a route to ownership, with no guarantee of a complete district.

## What did those choices cost?

Each cell now compares **no permits → floor-only permits → the new permit**. Landing at home and random renovation events can add floors under all three rules. The bots keep 220 chips in reserve when using a permit. A second or third deed competes with a new floor. Watch what friends prefer, especially at two seats, where bots build fewer towers.

| Mode | Extra floors | Wallets with floors | Games with a max tower | Rent paid | House fees |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 1.50 → 5.23 → 2.65 | 1.15 → 1.90 → 1.67 | 0 → 23 → 2 | 209 → 244 → 254 | 69 → 92 → 82 |
| 4 FFA | 2.50 → 9.44 → 8.19 | 1.96 → 3.92 → 3.81 | 0 → 28 → 21 | 947 → 1158 → 1205 | 216 → 275 → 278 |
| 4 Duos | 6.35 → 10.15 → 8.25 | 1.96 → 2.00 → 1.92 | 5 → 28 → 13 | 681 → 787 → 798 | 204 → 238 → 226 |
| 8 FFA | 3.75 → 16.17 → 17.33 | 2.98 → 7.38 → 7.85 | 0 → 39 → 37 | 2790 → 3602 → 3651 | 508 → 637 → 632 |
| 8 Duos | 9.92 → 17.06 → 16.29 | 3.69 → 3.96 → 3.96 | 13 → 41 → 38 | 2655 → 3161 → 3213 | 600 → 692 → 667 |

## Can a late player still catch up?

The lead column counts games in which the unique halfway leader shared or took first place, divided by games with a unique halfway leader. The spread is average final net worth of the richest wallet less that of the poorest. The last column is the mean number of wallets ending below the bots’ 220-chip reserve. The order of choices affects subsequent dice, opponents and venues. These samples alone cannot isolate the influence of a set or establish human win rates.

| Mode | Halfway leader won | Spread in chips | Low cash wallets |
|---|---:|---:|---:|
| 2 FFA | 38/48 → 36/48 → 36/48 | 661 → 631 → 586 | 0.02 → 0.06 → 0.02 |
| 4 FFA | 22/48 → 20/48 → 25/48 | 1084 → 1068 → 1063 | 0.00 → 0.06 → 0.08 |
| 4 Duos | 28/48 → 29/48 → 28/48 | 951 → 835 → 895 | 0.10 → 0.04 → 0.10 |
| 8 FFA | 23/48 → 19/48 → 18/48 | 1841 → 2082 → 1848 | 0.00 → 0.29 → 0.23 |
| 8 Duos | 25/48 → 21/48 → 19/48 | 1854 → 1920 → 2089 | 0.06 → 0.12 → 0.15 |

## Reproduce

The comparisons use the same 60 Hz arena simulation and 100 ms board updates. The [timing study](pacing.md) uses 60 Hz throughout. The raw records cover [no permits](holdings-before.csv), [floor only](holdings-floors.csv) and [city permits](holdings-after.csv).

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 floors | grep '^BOOK,' | cut -c 6- > qa/holdings-floors.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 current | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
