# Building permits

The first version offered an upgrade only on landing at home. Across 24 eight-player free-for-alls, the bots averaged 1.88 upgrade decisions across the whole table. A few properties also grew through event cards.

In the revised game each wallet gets a permit with its first turn of rounds 3 and 8. The player can pick an eligible holding, pay the normal upgrade price and roll, or simply roll. Either option uses the existing six-second window. The regular land-on-your-own-lot upgrades still work. A fifteen-round game adds a permit in round 13.

Each configuration uses 24 seeds twice. Within each cell, the older rule is on the left and the revised rule on the right. Except for the last two columns, the values are table-wide averages per match.

| Mode | Upgrade offers | Wallets ending with upgrades | Extra floors | House income | Rent paid | Games with a max tower | Halfway leader won |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2 FFA | 0.92 → 4.92 | 1.04 → 2.00 | 1.21 → 5.17 | 68.42 → 86.04 | 249.50 → 292.67 | 0 → 10 | 15 → 14 |
| 4 FFA | 1.92 → 9.08 | 1.75 → 3.96 | 2.33 → 9.33 | 212.54 → 264.50 | 823.71 → 1043.50 | 0 → 10 | 14 → 9 |
| 4 Duos | 6.25 → 10.50 | 1.92 → 1.96 | 6.17 → 10.33 | 176.00 → 206.54 | 597.83 → 702.04 | 0 → 10 | 15 → 16 |
| 8 FFA | 1.88 → 14.46 | 2.33 → 7.08 | 2.62 → 15.08 | 472.04 → 603.08 | 2715.00 → 3372.00 | 0 → 18 | 13 → 13 |
| 8 Duos | 7.75 → 14.88 | 3.33 → 4.00 | 8.21 → 15.29 | 573.83 → 677.46 | 2673.17 → 3075.54 | 4 → 17 | 14 → 9 |

The permits give more owners a chance to influence traffic and house income. The bots favor lots with rivals within one roll. They buy a floor only if they can keep a cash reserve. Diverging choices change later events. The order of finish is noisy, particularly in eight-player Duos. Watch for players running out of liquid cash and for stronger early leads during real play. Full three-lot districts remain rare in large individual games.

These simulations measure bot decisions. Repeat the comparison after changes to the rules.

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
