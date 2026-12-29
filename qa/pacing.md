# What fits inside 45 minutes?

These 200 complete 12-round bot matches use the playable simulation. The action games run at 60 Hz. Board time advances in 0.1-second steps. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. A three-dice window is capped at seven seconds. A group of simultaneous bets counts once. Permit rolls use the decision time, capped at six seconds. Auto assumes one second on ordinary rolls. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 40 | 15:54 | 17:23 | 18:14 | 0 |
| 2 FFA | 2 / 5 / 7 | 40 | 19:04 | 20:47 | 21:51 | 0 |
| 2 FFA | 3 / 6 / 8 | 40 | 20:03 | 21:50 | 22:55 | 0 |
| 2 FFA | 4 / 7 / 10 | 40 | 21:13 | 23:05 | 24:12 | 0 |
| 2 FFA | Auto / 7 / 10 | 40 | 20:12 | 22:05 | 23:12 | 0 |
| 4 FFA | Bot clocks | 40 | 21:55 | 24:00 | 25:01 | 0 |
| 4 FFA | 2 / 5 / 7 | 40 | 27:25 | 29:57 | 31:11 | 0 |
| 4 FFA | 3 / 6 / 8 | 40 | 29:14 | 31:56 | 33:10 | 0 |
| 4 FFA | 4 / 7 / 10 | 40 | 31:15 | 34:07 | 35:24 | 0 |
| 4 FFA | Auto / 7 / 10 | 40 | 29:12 | 32:04 | 33:21 | 0 |
| 4 Duos | Bot clocks | 40 | 20:30 | 22:51 | 23:05 | 0 |
| 4 Duos | 2 / 5 / 7 | 40 | 25:36 | 28:25 | 28:51 | 0 |
| 4 Duos | 3 / 6 / 8 | 40 | 27:22 | 30:19 | 30:44 | 0 |
| 4 Duos | 4 / 7 / 10 | 40 | 29:21 | 32:29 | 32:55 | 0 |
| 4 Duos | Auto / 7 / 10 | 40 | 27:09 | 30:17 | 30:43 | 0 |
| 8 FFA | Bot clocks | 40 | 29:44 | 30:38 | 30:42 | 0 |
| 8 FFA | 2 / 5 / 7 | 40 | 39:19 | 40:40 | 40:42 | 0 |
| 8 FFA | 3 / 6 / 8 | 40 | 42:43 | 44:09 | 44:16 | 0 |
| 8 FFA | 4 / 7 / 10 | 40 | 46:17 | 47:51 | 48:04 | 36 |
| 8 FFA | Auto / 7 / 10 | 40 | 42:06 | 43:36 | 43:46 | 0 |
| 8 Duos | Bot clocks | 40 | 29:33 | 30:44 | 31:03 | 0 |
| 8 Duos | 2 / 5 / 7 | 40 | 38:51 | 40:23 | 40:29 | 0 |
| 8 Duos | 3 / 6 / 8 | 40 | 42:12 | 43:45 | 44:01 | 0 |
| 8 Duos | 4 / 7 / 10 | 40 | 45:50 | 47:28 | 47:50 | 32 |
| 8 Duos | Auto / 7 / 10 | 40 | 41:24 | 43:04 | 43:23 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 40 | grep '^SEASON,' | cut -c 8- > qa/season.csv
python3 tools/pacing.py > qa/pacing.md
```
