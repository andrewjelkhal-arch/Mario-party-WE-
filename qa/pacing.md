# What fits inside 45 minutes?

These 200 complete 12-round bot matches use the playable simulation. The action games run at 60 Hz. Board time advances in 0.1-second steps. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. A three-dice window is capped at seven seconds. A group of simultaneous bets counts once. Auto assumes a one-second roll. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 40 | 15:48 | 17:28 | 18:17 | 0 |
| 2 FFA | 2 / 5 / 7 | 40 | 18:46 | 20:40 | 21:41 | 0 |
| 2 FFA | 3 / 6 / 8 | 40 | 19:45 | 21:43 | 22:45 | 0 |
| 2 FFA | 4 / 7 / 10 | 40 | 20:58 | 23:02 | 24:06 | 0 |
| 2 FFA | Auto / 7 / 10 | 40 | 19:46 | 21:50 | 22:54 | 0 |
| 4 FFA | Bot clocks | 40 | 22:03 | 24:05 | 25:14 | 0 |
| 4 FFA | 2 / 5 / 7 | 40 | 27:13 | 29:43 | 31:08 | 0 |
| 4 FFA | 3 / 6 / 8 | 40 | 29:03 | 31:40 | 33:07 | 0 |
| 4 FFA | 4 / 7 / 10 | 40 | 31:11 | 33:58 | 35:28 | 0 |
| 4 FFA | Auto / 7 / 10 | 40 | 28:47 | 31:34 | 33:04 | 0 |
| 4 Duos | Bot clocks | 40 | 20:47 | 22:58 | 23:08 | 0 |
| 4 Duos | 2 / 5 / 7 | 40 | 25:46 | 28:19 | 28:42 | 0 |
| 4 Duos | 3 / 6 / 8 | 40 | 27:33 | 30:14 | 30:37 | 0 |
| 4 Duos | 4 / 7 / 10 | 40 | 29:38 | 32:29 | 32:53 | 0 |
| 4 Duos | Auto / 7 / 10 | 40 | 27:14 | 30:05 | 30:29 | 0 |
| 8 FFA | Bot clocks | 40 | 30:55 | 31:45 | 31:52 | 0 |
| 8 FFA | 2 / 5 / 7 | 40 | 39:55 | 41:00 | 41:15 | 0 |
| 8 FFA | 3 / 6 / 8 | 40 | 43:19 | 44:30 | 44:45 | 0 |
| 8 FFA | 4 / 7 / 10 | 40 | 47:07 | 48:26 | 48:39 | 37 |
| 8 FFA | Auto / 7 / 10 | 40 | 42:19 | 43:38 | 43:51 | 0 |
| 8 Duos | Bot clocks | 40 | 30:31 | 31:46 | 32:04 | 0 |
| 8 Duos | 2 / 5 / 7 | 40 | 39:27 | 41:02 | 41:16 | 0 |
| 8 Duos | 3 / 6 / 8 | 40 | 42:49 | 44:29 | 44:42 | 0 |
| 8 Duos | 4 / 7 / 10 | 40 | 46:34 | 48:24 | 48:32 | 34 |
| 8 Duos | Auto / 7 / 10 | 40 | 41:46 | 43:36 | 43:44 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 40 | grep '^SEASON,' | cut -c 8- > qa/season.csv
python3 tools/pacing.py > qa/pacing.md
```
