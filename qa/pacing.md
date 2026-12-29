# What fits inside 45 minutes?

These 200 complete 12-round bot matches use the playable simulation. The action games run at 60 Hz. Board time advances in 0.1-second steps. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. A three-dice window is capped at seven seconds. A group of simultaneous bets counts once. Permit rolls use the decision time, capped at six seconds. Auto assumes one second on ordinary rolls. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 40 | 15:53 | 17:28 | 18:17 | 0 |
| 2 FFA | 2 / 5 / 7 | 40 | 19:03 | 20:52 | 21:53 | 0 |
| 2 FFA | 3 / 6 / 8 | 40 | 20:02 | 21:55 | 22:57 | 0 |
| 2 FFA | 4 / 7 / 10 | 40 | 21:11 | 23:10 | 24:14 | 0 |
| 2 FFA | Auto / 7 / 10 | 40 | 20:10 | 22:10 | 23:14 | 0 |
| 4 FFA | Bot clocks | 40 | 21:57 | 24:05 | 25:14 | 0 |
| 4 FFA | 2 / 5 / 7 | 40 | 27:26 | 30:02 | 31:26 | 0 |
| 4 FFA | 3 / 6 / 8 | 40 | 29:16 | 32:01 | 33:25 | 0 |
| 4 FFA | 4 / 7 / 10 | 40 | 31:17 | 34:12 | 35:40 | 0 |
| 4 FFA | Auto / 7 / 10 | 40 | 29:14 | 32:09 | 33:34 | 0 |
| 4 Duos | Bot clocks | 40 | 20:44 | 22:59 | 23:08 | 0 |
| 4 Duos | 2 / 5 / 7 | 40 | 25:53 | 28:31 | 28:54 | 0 |
| 4 Duos | 3 / 6 / 8 | 40 | 27:39 | 30:26 | 30:49 | 0 |
| 4 Duos | 4 / 7 / 10 | 40 | 29:39 | 32:37 | 33:01 | 0 |
| 4 Duos | Auto / 7 / 10 | 40 | 27:27 | 30:25 | 30:49 | 0 |
| 8 FFA | Bot clocks | 40 | 30:50 | 31:48 | 31:52 | 0 |
| 8 FFA | 2 / 5 / 7 | 40 | 40:24 | 41:40 | 41:51 | 0 |
| 8 FFA | 3 / 6 / 8 | 40 | 43:48 | 45:12 | 45:21 | 6 |
| 8 FFA | 4 / 7 / 10 | 40 | 47:22 | 48:54 | 49:03 | 37 |
| 8 FFA | Auto / 7 / 10 | 40 | 43:11 | 44:46 | 44:51 | 0 |
| 8 Duos | Bot clocks | 40 | 30:31 | 31:43 | 31:56 | 0 |
| 8 Duos | 2 / 5 / 7 | 40 | 39:48 | 41:10 | 41:31 | 0 |
| 8 Duos | 3 / 6 / 8 | 40 | 43:10 | 44:32 | 45:03 | 1 |
| 8 Duos | 4 / 7 / 10 | 40 | 46:47 | 48:18 | 48:52 | 36 |
| 8 Duos | Auto / 7 / 10 | 40 | 42:22 | 43:51 | 44:25 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 40 | grep '^SEASON,' | cut -c 8- > qa/season.csv
python3 tools/pacing.py > qa/pacing.md
```
