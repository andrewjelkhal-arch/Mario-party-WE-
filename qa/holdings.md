# Building permits

The first version offered an upgrade only on landing at home. Across 24 eight-player free-for-alls, the bots averaged 2.08 upgrade decisions across the whole table. A few properties also grew through event cards.

In the revised game each wallet gets a permit with its first turn of rounds 3 and 8. The player can pick an eligible holding, pay the normal upgrade price and roll, or simply roll. Either option uses the existing six-second window. The regular land-on-your-own-lot upgrades still work. A fifteen-round game adds a permit in round 13.

Each configuration uses 24 seeds twice. Within each cell, the older rule is on the left and the revised rule on the right. Except for the last two columns, the values are table-wide averages per match.

| Mode | Upgrade offers | Wallets ending with upgrades | Extra floors | House income | Rent paid | Games with a max tower | Halfway leader won |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2 FFA | 0.96 → 4.75 | 1.04 → 1.96 | 1.29 → 5.12 | 74.83 → 95.08 | 217.83 → 250.38 | 0 → 12 | 17 → 16 |
| 4 FFA | 2.25 → 8.92 | 2.25 → 3.96 | 2.92 → 9.58 | 208.96 → 270.29 | 962.17 → 1187.62 | 1 → 20 | 14 → 11 |
| 4 Duos | 6.12 → 10.08 | 1.88 → 2.00 | 6.00 → 9.75 | 185.50 → 198.62 | 758.67 → 908.25 | 1 → 11 | 18 → 16 |
| 8 FFA | 2.08 → 14.50 | 2.62 → 7.38 | 3.08 → 15.50 | 490.38 → 660.67 | 2747.21 → 3629.17 | 0 → 17 | 10 → 9 |
| 8 Duos | 8.12 → 15.58 | 3.46 → 3.92 | 8.62 → 15.83 | 547.17 → 672.21 | 2907.12 → 3369.75 | 4 → 18 | 11 → 16 |

The permits give more owners a chance to influence traffic and house income. The bots favor lots with rivals within one roll. They buy a floor only if they can keep a cash reserve. Diverging choices change later events. The order of finish is noisy, particularly in eight-player Duos. Watch for players running out of liquid cash and for stronger early leads during real play. Full three-lot districts remain rare in large individual games.

These simulations measure bot decisions. Repeat the comparison after changes to the rules.

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
