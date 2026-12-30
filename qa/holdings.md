# City permits

A wallet can invest before its first roll in rounds 3, 8 and 13. A permit offers normal floor upgrades and at most one full-price vacant lot. A player without deeds sees the next affordable vacancy ahead. Other players can expand only where their wallet is the sole landlord. Completing a district takes priority. No rival loses a lot. The player can always roll and keep the cash.

## Did more people get to own a block?

We ran 720 complete 12-round bot games. Each rule used the same 48 starting seeds per table, beginning at 143294. Each cell below compares **floor-only permits → the new permit**. The first two columns count games. A propertyless finish means at least one wallet had no lot when the bell rang. A complete district means one wallet owned all three lots at the end. The next three columns show average purchases per match made with a permit.

| Mode | Propertyless finishes | Complete districts | First deeds | Second deeds | Set completions |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 0 → 0 | 2 → 40 | 0.00 → 0.15 | 0.00 → 1.83 | 0.00 → 1.17 |
| 4 FFA | 2 → 0 | 8 → 30 | 0.00 → 0.75 | 0.00 → 0.90 | 0.00 → 0.92 |
| 4 Duos | 0 → 0 | 28 → 46 | 0.00 → 0.04 | 0.00 → 0.90 | 0.00 → 1.31 |
| 8 FFA | 20 → 0 | 7 → 17 | 0.00 → 2.81 | 0.00 → 0.02 | 0.00 → 0.27 |
| 8 Duos | 0 → 0 | 16 → 26 | 0.00 → 0.42 | 0.00 → 0.15 | 0.00 → 0.71 |

At eight individual seats, propertyless finishes fell from 20 to 0 of 48. This includes both luck on the board and bots willing to buy. Players can still decline. Completed districts in this format were 7 and 17 respectively. A permit is a route to ownership, with no guarantee of a complete district.

## What did those choices cost?

Each cell now compares **no permits → floor-only permits → the new permit**. Landing at home and random renovation events can add floors under all three rules. The bots keep 220 chips in reserve when using a permit. A second or third deed competes with a new floor. Watch what friends prefer, especially at two seats, where bots build fewer towers.

| Mode | Extra floors | Wallets with floors | Games with a max tower | Rent paid | House fees |
|---|---:|---:|---:|---:|---:|
| 2 FFA | 1.50 → 5.25 → 2.56 | 1.15 → 1.92 → 1.54 | 0 → 21 → 3 | 238 → 262 → 297 | 52 → 67 → 60 |
| 4 FFA | 2.56 → 9.56 → 8.25 | 2.08 → 3.69 → 3.73 | 0 → 25 → 21 | 932 → 1113 → 1204 | 156 → 189 → 201 |
| 4 Duos | 6.44 → 9.85 → 8.50 | 1.96 → 2.00 → 2.00 | 3 → 26 → 14 | 715 → 804 → 849 | 153 → 168 → 168 |
| 8 FFA | 3.48 → 15.98 → 17.69 | 2.85 → 7.23 → 7.90 | 0 → 31 → 37 | 2863 → 3522 → 3731 | 371 → 463 → 463 |
| 8 Duos | 9.56 → 17.02 → 16.52 | 3.56 → 3.96 → 3.98 | 7 → 39 → 36 | 2774 → 3187 → 3294 | 427 → 486 → 493 |

## Can a late player still catch up?

The lead column counts games in which the unique halfway leader shared or took first place, divided by games with a unique halfway leader. The spread is average final net worth of the richest wallet less that of the poorest. The last column is the mean number of wallets ending below the bots’ 220-chip reserve. The order of choices affects subsequent dice, opponents and venues. These samples alone cannot isolate the influence of a set or establish human win rates.

| Mode | Halfway leader won | Spread in chips | Low cash wallets |
|---|---:|---:|---:|
| 2 FFA | 33/48 → 33/48 → 32/48 | 542 → 503 → 506 | 0.02 → 0.04 → 0.02 |
| 4 FFA | 23/48 → 21/48 → 19/48 | 1065 → 1062 → 1044 | 0.04 → 0.12 → 0.10 |
| 4 Duos | 31/48 → 32/48 → 36/48 | 1026 → 936 → 1042 | 0.02 → 0.08 → 0.02 |
| 8 FFA | 14/48 → 18/48 → 17/48 | 1633 → 1837 → 1795 | 0.08 → 0.12 → 0.33 |
| 8 Duos | 25/48 → 24/48 → 25/48 | 1786 → 1612 → 1719 | 0.02 → 0.00 → 0.12 |

## Reproduce

The comparisons use the same 60 Hz arena simulation and 100 ms board updates. The [timing study](pacing.md) uses 60 Hz throughout. The raw records cover [no permits](holdings-before.csv), [floor only](holdings-floors.csv) and [city permits](holdings-after.csv).

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 floors | grep '^BOOK,' | cut -c 6- > qa/holdings-floors.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 48 current | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
