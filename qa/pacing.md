# What fits inside 45 minutes?

These 200 complete 12-round bot matches use the playable simulation. The action games run at 60 Hz. Board time advances in 0.1-second steps. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. A three-dice window is capped at seven seconds. A group of simultaneous bets counts once. Permit rolls use the decision time, capped at six seconds. After round one, seven or eight seats trigger a 1.25-second cap on rolls without a permit. Auto assumes one second on ordinary rolls. The last row per group tests the effect of taking every timer to the limit with otherwise unchanged behavior. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 40 | 15:54 | 17:19 | 17:26 | 0 |
| 2 FFA | 2 / 5 / 7 | 40 | 19:03 | 20:45 | 20:52 | 0 |
| 2 FFA | 3 / 6 / 8 | 40 | 20:02 | 21:47 | 21:56 | 0 |
| 2 FFA | 4 / 7 / 10 | 40 | 21:12 | 23:01 | 23:12 | 0 |
| 2 FFA | Auto / 7 / 10 | 40 | 20:11 | 22:01 | 22:12 | 0 |
| 2 FFA | 6 / 10 / 10 | 40 | 22:54 | 24:47 | 25:04 | 0 |
| 4 FFA | Bot clocks | 40 | 22:08 | 24:15 | 25:43 | 0 |
| 4 FFA | 2 / 5 / 7 | 40 | 27:41 | 30:11 | 32:15 | 0 |
| 4 FFA | 3 / 6 / 8 | 40 | 29:31 | 32:07 | 34:20 | 0 |
| 4 FFA | 4 / 7 / 10 | 40 | 31:32 | 34:17 | 36:41 | 0 |
| 4 FFA | Auto / 7 / 10 | 40 | 29:30 | 32:14 | 34:38 | 0 |
| 4 FFA | 6 / 10 / 10 | 40 | 35:02 | 38:00 | 40:45 | 0 |
| 4 Duos | Bot clocks | 40 | 20:25 | 23:04 | 23:11 | 0 |
| 4 Duos | 2 / 5 / 7 | 40 | 25:30 | 28:38 | 28:58 | 0 |
| 4 Duos | 3 / 6 / 8 | 40 | 27:16 | 30:26 | 30:55 | 0 |
| 4 Duos | 4 / 7 / 10 | 40 | 29:14 | 32:30 | 33:08 | 0 |
| 4 Duos | Auto / 7 / 10 | 40 | 27:02 | 30:18 | 30:56 | 0 |
| 4 Duos | 6 / 10 / 10 | 40 | 32:44 | 35:58 | 37:03 | 0 |
| 8 FFA | Bot clocks | 40 | 30:02 | 30:48 | 30:51 | 0 |
| 8 FFA | 2 / 5 / 7 | 40 | 38:45 | 39:58 | 40:11 | 0 |
| 8 FFA | 3 / 6 / 8 | 40 | 40:53 | 42:10 | 42:28 | 0 |
| 8 FFA | 4 / 7 / 10 | 40 | 43:13 | 44:32 | 44:56 | 0 |
| 8 FFA | Auto / 7 / 10 | 40 | 42:30 | 43:50 | 44:13 | 0 |
| 8 FFA | 6 / 10 / 10 | 40 | 47:43 | 49:14 | 49:52 | 39 |
| 8 Duos | Bot clocks | 40 | 29:18 | 30:31 | 30:40 | 0 |
| 8 Duos | 2 / 5 / 7 | 40 | 37:34 | 39:06 | 39:24 | 0 |
| 8 Duos | 3 / 6 / 8 | 40 | 39:35 | 41:14 | 41:35 | 0 |
| 8 Duos | 4 / 7 / 10 | 40 | 41:52 | 43:36 | 44:03 | 0 |
| 8 Duos | Auto / 7 / 10 | 40 | 41:08 | 42:52 | 43:19 | 0 |
| 8 Duos | 6 / 10 / 10 | 40 | 46:17 | 48:01 | 48:55 | 34 |

At 4 / 7 / 10, the same 80 eight-seat matches with a manual roll every time would go over 45 minutes in 63 cases. Fast rolls bring that figure to 0. The average saving is 3:34.

The eight-seat free-for-all games included 80 temporary crew races in 160 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 40 | grep '^SEASON,' | cut -c 8- > qa/season.csv
python3 tools/pacing.py > qa/pacing.md
```
