# Building permits

The first version offered an upgrade only on landing at home. Across 24 eight-player free-for-alls, the bots averaged 2.67 upgrade decisions across the whole table. A few properties also grew through event cards.

In the revised game each wallet gets a permit with its first turn of rounds 3 and 8. The player can pick an eligible holding, pay the normal upgrade price and roll, or simply roll. Either option uses the existing six-second window. The regular land-on-your-own-lot upgrades still work. A fifteen-round game adds a permit in round 13.

Each configuration uses 24 seeds twice. Within each cell, the older rule is on the left and the revised rule on the right. Except for the last two columns, the values are table-wide averages per match.

| Mode | Upgrade offers | Wallets ending with upgrades | Extra floors | House income | Rent paid | Games with a max tower | Halfway leader won |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2 FFA | 0.92 → 4.71 | 1.08 → 1.96 | 1.33 → 5.17 | 67.79 → 91.46 | 233.04 → 267.79 | 0 → 11 | 18 → 18 |
| 4 FFA | 1.83 → 8.79 | 1.75 → 3.79 | 2.25 → 9.08 | 209.12 → 262.62 | 991.33 → 1166.62 | 0 → 10 | 11 → 10 |
| 4 Duos | 6.38 → 10.25 | 2.00 → 2.00 | 6.38 → 9.88 | 203.25 → 217.33 | 663.54 → 802.50 | 2 → 11 | 17 → 18 |
| 8 FFA | 2.67 → 15.21 | 3.08 → 7.25 | 3.67 → 15.92 | 513.29 → 658.96 | 2867.17 → 3625.25 | 1 → 18 | 11 → 11 |
| 8 Duos | 9.17 → 17.25 | 3.71 → 3.92 | 9.50 → 17.50 | 564.12 → 662.08 | 2856.88 → 3150.21 | 6 → 21 | 13 → 14 |

The permits give more owners a chance to influence traffic and house income. The bots favor lots with rivals within one roll. They buy a floor only if they can keep a cash reserve. Diverging choices change later events. The order of finish is noisy, particularly in eight-player Duos. Watch for players running out of liquid cash and for stronger early leads during real play. Full three-lot districts remain rare in large individual games.

These simulations measure bot decisions. Repeat the comparison after changes to the rules.

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
