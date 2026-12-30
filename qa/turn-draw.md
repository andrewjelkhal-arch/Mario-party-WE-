# Who goes first when the permits arrive?

The original eight-player rotation shared out the opening turns, yet the fifth player in the first round always got the first permit. The fourth player always got the last one. With limited affordable land this made a difference, even though everyone still rolled the same number of times.

**Quick Match** draws the remaining openers without replacement. The first two rounds still run in opposite directions. Rounds three and four form another reversed pair with a fresh middle. **Standard free-for-all at eight** gives later starters earlier access to the first permits. One of positions five through seven opens the third round. One of positions two through four closes it. The other six go in reverse order of the initial draw. Later pairs shuffle the middle. Every seat still opens once in each eight-round cycle. A separate generator handles these draws. Existing local saves retain their old rotation.

## Fresh-seed comparison

Each gap is the largest value minus the smallest across **all eight positions in the initial draw**, independent of controller and lobby number. Absolute percentage points are used for win rates. No money, roll or score is adjusted as part of the draw.

| Duration | Trials per rule | Mean net worth gap, chips | Win-rate gap, points | Gap in mean properties |
|---|---:|---:|---:|---:|
| 4 rounds | 8,000 | 57.7 → 18.0 | 3.33 → 1.82 | 0.176 → 0.122 |
| 12 rounds | 8,000 | 40.0 → 30.0 | 2.26 → 0.81 | 0.233 → 0.094 |

These are simulation results with automatic decisions and equal chances per side in each sport. The full game still rewards skill. Extreme-value gaps include sampling variation and change on different seeds. The two holdout groups use seeds outside the 72,400 initial trials. The short group also tried the standard rule, which favored late positions too strongly to use over four rounds.

## What else was tested?

The [112,400 trials](turn-draw.csv) use [the same harness](../tests/turn_draw.gd) to change order alone. All policies within a run start on identical seeds. Changes to choices may change later outcomes. Fixed arrangements moved the biggest advantage around. Simply drawing a new order each time could leave players without an opening turn.

* **original** is the previous rotation. **pivot**, **middle**, **fold** and **split** give the permit pair different fixed orders.
* **second** draws only the second pair. **redraw** draws every subsequent pair. **cycle** draws the remaining openers once and rotates the order. **mix** also scrambles the middle six positions separately per pair.
* **bank** splits unused early and late openers between the ends of each pair. **ramp** reverses the first permit pair's six interior positions relative to the opening draw. **late** favors the last initial seat and **weight** puts later starters first as a group.
* **neutral4** and **neutral12** are the fresh-seed runs. **mix** and **ramp** respectively are the adopted schedules. [Rotation checks](../tests/rotation.gd) compare the actual game and test harness, including 8- and 15-round tables and the legacy rotation.

| Run | Policy | Rounds | Games | First seed | Net gap | Win gap | Deed gap |
|---|---|---:|---:|---:|---:|---:|---:|
| pivot1 | original | 4 | 2400 | 193331 | 51.9 | 3.86 | 0.230 |
| pivot1 | pivot | 4 | 2400 | 193331 | 50.5 | 2.47 | 0.262 |
| pivot1 | middle | 4 | 2400 | 193331 | 55.5 | 2.96 | 0.262 |
| pivot1 | fold | 4 | 2400 | 193331 | 64.3 | 4.87 | 0.266 |
| pivot1 | split | 4 | 2400 | 193331 | 55.4 | 4.50 | 0.305 |
| pivot1 | redraw | 4 | 2400 | 193331 | 20.3 | 2.57 | 0.111 |
| pivot2 | original | 12 | 3600 | 842329 | 57.9 | 1.91 | 0.274 |
| pivot2 | second | 12 | 3600 | 842329 | 57.5 | 2.12 | 0.312 |
| pivot2 | redraw | 12 | 3600 | 842329 | 53.1 | 1.64 | 0.104 |
| pivot2 | cycle | 12 | 3600 | 842329 | 84.6 | 3.13 | 0.168 |
| pivot2 | mix | 12 | 3600 | 842329 | 65.2 | 2.46 | 0.141 |
| pivot2 | bank | 12 | 3600 | 842329 | 57.8 | 1.53 | 0.151 |
| pivot2 | ramp | 12 | 3600 | 842329 | 43.8 | 1.26 | 0.056 |
| pivot2 | late | 12 | 3600 | 842329 | 40.8 | 1.61 | 0.118 |
| pivot2 | weight | 12 | 3600 | 842329 | 43.4 | 1.86 | 0.105 |
| pivot3 | original | 4 | 6400 | 1001983 | 53.1 | 2.85 | 0.188 |
| pivot3 | redraw | 4 | 6400 | 1001983 | 20.5 | 1.52 | 0.135 |
| pivot3 | cycle | 4 | 6400 | 1001983 | 18.6 | 1.37 | 0.137 |
| pivot3 | mix | 4 | 6400 | 1001983 | 16.8 | 0.75 | 0.143 |
| neutral4 | original | 4 | 8000 | 1970121 | 57.7 | 3.33 | 0.176 |
| neutral4 | ramp | 4 | 8000 | 1970121 | 36.2 | 3.09 | 0.074 |
| neutral4 | mix | 4 | 8000 | 1970121 | 18.0 | 1.82 | 0.122 |
| neutral12 | original | 12 | 8000 | 1960121 | 40.0 | 2.26 | 0.233 |
| neutral12 | ramp | 12 | 8000 | 1960121 | 30.0 | 0.81 | 0.094 |

Run `./tools/godot.sh --headless --path game --script ../tests/turn_draw.gd -- 8000 8 std 1960121 draw ramp` using the games, first seed and policy in a row at `6119f94`. Later games use a [different hold limit](landlords.md). Append `quick` for four rounds. Replace the policy with `live` to use [the current order](../game/core/turn_order.gd). See [seating](seating.md) for the separate lobby-seat test.

## Smaller tables

A second comparison at `ebec044` covered four through seven players. All of these free-for-all games keep the same initial draw. **flip** draws remaining openers and rotates the roles one seat each cycle on even tables. **reverse** draws remaining openers and lets later starters go earlier in the interior of the first permit round on odd tables. Even rounds always reverse the order just played.

| Seats | Rounds | Games per rule | Candidate | Mean net gap | Win gap in points | Deed gap | Kept |
|---|---:|---:|---|---:|---:|---:|---|
| 4 | 12 | 6000 | flip | 37.0 → 17.0 | 1.77 → 1.19 | 0.137 → 0.104 | New |
| 5 | 12 | 5200 | reverse | 38.2 → 40.9 | 2.22 → 2.09 | 0.236 → 0.162 | Original |
| 6 | 12 | 5200 | flip | 38.5 → 44.4 | 2.66 → 1.96 | 0.145 → 0.207 | Original |
| 7 | 12 | 6000 | reverse | 70.8 → 44.6 | 2.28 → 2.14 | 0.238 → 0.125 | New |
| 4 | 4 | 5200 | flip | 27.1 → 8.5 | 3.25 → 0.44 | 0.116 → 0.124 | New |
| 5 | 4 | 4500 | reverse | 33.5 → 9.1 | 2.53 → 2.54 | 0.095 → 0.081 | New |
| 6 | 4 | 4500 | flip | 36.4 → 14.6 | 3.89 → 1.13 | 0.102 → 0.128 | New |
| 7 | 4 | 5200 | reverse | 45.9 → 18.7 | 2.45 → 2.19 | 0.159 → 0.059 | New |

The mean wealth gap narrowed in all of the short tests. At four and six seats the gap in property count went up slightly in short play. The five- and six-seat 12-round results were mixed, so those longer tables retain their initial rule. No Duo rotation changed. Check the [raw values by turn position](pair-order.csv) before drawing conclusions from a few percentage points. For reproduction with the same version, copy [the experimental harness](../tests/pairs.gd) into `tests` at that revision. Run `./tools/godot.sh --headless --path game --script ../tests/pairs.gd -- 6000 4 std 545811 draw flip`. Use each row's trial count, player count and policy and repeat with `old`. The short runs used seed 196842 and the extra argument `quick`. The longer runs started at 545811.
