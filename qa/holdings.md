# Building permits

The first version offered an upgrade only on landing at home. In 120 twelve-round bot games, the eight-player free-for-alls averaged just 1.71 upgrade decisions across the whole table. A few properties also grew through event cards.

In the revised game each wallet gets a permit with its first turn of rounds 3 and 8. The player can pick an eligible holding, pay the normal upgrade price and roll, or simply roll. Either option uses the existing six-second window. The regular land-on-your-own-lot upgrades still work. A fifteen-round game adds a permit in round 13.

Each configuration uses 24 seeds twice. Within each cell, the older rule is on the left and the revised rule on the right. Except for the last two columns, the values are table-wide averages per match.

| Mode | Upgrade offers | Wallets ending with upgrades | Extra floors | House income | Rent paid | Games with a max tower | Halfway leader won |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2 FFA | 0.83 → 4.83 | 1.00 → 1.96 | 1.08 → 5.04 | 69.42 → 87.29 | 251.08 → 306.33 | 0 → 10 | 14 → 15 |
| 4 FFA | 1.92 → 9.08 | 1.79 → 4.00 | 2.42 → 9.42 | 217.75 → 271.00 | 818.25 → 1062.92 | 0 → 12 | 13 → 10 |
| 4 Duos | 6.29 → 10.29 | 1.96 → 2.00 | 6.29 → 10.25 | 174.62 → 206.25 | 614.04 → 661.17 | 0 → 11 | 14 → 16 |
| 8 FFA | 1.71 → 14.12 | 2.25 → 7.12 | 2.46 → 14.75 | 479.46 → 622.92 | 2719.46 → 3394.29 | 0 → 15 | 11 → 8 |
| 8 Duos | 7.88 → 15.29 | 3.50 → 3.96 | 8.38 → 15.62 | 558.46 → 654.29 | 2688.58 → 3115.00 | 3 → 19 | 10 → 16 |

The permits give more owners a chance to influence traffic and house income. The bots favor lots with rivals within one roll. They buy a floor only if they can keep a cash reserve. Diverging choices change later events. The order of finish is noisy, particularly in eight-player Duos. Watch for players running out of liquid cash and for stronger early leads during real play. Full three-lot districts remain rare in large individual games.

These are simulations, not playtest votes. The same seeds have to be rerun after a rules change.

```sh
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 baseline | grep '^BOOK,' | cut -c 6- > qa/holdings-before.csv
./tools/godot.sh --headless --path game --script ../tests/portfolio.gd -- 24 | grep '^BOOK,' | cut -c 6- > qa/holdings-after.csv
python3 tools/holdings.py > qa/holdings.md
```
