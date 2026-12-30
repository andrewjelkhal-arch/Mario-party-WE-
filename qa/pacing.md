# What fits inside 45 minutes?

These 480 complete 12-round bot matches use the playable simulation. Both board and action games run at 60 Hz. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. Auction windows last up to eight seconds. A three-dice window lasts up to seven. Simultaneous bets count once. Permit rolls use the decision time, capped at six seconds. After round one, tables of six or more use a one-second cap on rolls without a permit. Repeat landings allow eight seconds at six or seven seats and six at eight. Landlords still have ten seconds to select a house cut or a perk. Auto assumes one second on ordinary rolls. The last row per group tests the effect of taking every timer to the limit with otherwise unchanged behavior. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 48 | 15:59 | 17:26 | 18:25 | 0 |
| 2 FFA | 2 / 5 / 7 | 48 | 19:16 | 21:05 | 22:20 | 0 |
| 2 FFA | 3 / 6 / 8 | 48 | 20:15 | 22:11 | 23:29 | 0 |
| 2 FFA | 4 / 7 / 10 | 48 | 21:25 | 23:30 | 24:52 | 0 |
| 2 FFA | Auto / 7 / 10 | 48 | 20:25 | 22:30 | 23:52 | 0 |
| 2 FFA | 6 / 10 / 10 | 48 | 23:06 | 25:25 | 26:53 | 0 |
| 3 FFA | Bot clocks | 48 | 18:58 | 20:59 | 21:14 | 0 |
| 3 FFA | 2 / 5 / 7 | 48 | 23:42 | 26:26 | 26:52 | 0 |
| 3 FFA | 3 / 6 / 8 | 48 | 25:10 | 28:02 | 28:32 | 0 |
| 3 FFA | 4 / 7 / 10 | 48 | 26:47 | 29:49 | 30:21 | 0 |
| 3 FFA | Auto / 7 / 10 | 48 | 25:17 | 28:19 | 28:51 | 0 |
| 3 FFA | 6 / 10 / 10 | 48 | 29:23 | 32:40 | 33:18 | 0 |
| 4 FFA | Bot clocks | 48 | 21:22 | 23:30 | 24:23 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 27:15 | 29:31 | 31:13 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 29:07 | 31:27 | 33:18 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 31:08 | 33:37 | 35:35 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 29:08 | 31:37 | 33:35 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 34:36 | 37:21 | 39:28 | 0 |
| 4 Duos | Bot clocks | 48 | 20:03 | 21:39 | 22:48 | 0 |
| 4 Duos | 2 / 5 / 7 | 48 | 25:13 | 27:14 | 28:28 | 0 |
| 4 Duos | 3 / 6 / 8 | 48 | 26:59 | 29:07 | 30:23 | 0 |
| 4 Duos | 4 / 7 / 10 | 48 | 28:58 | 31:15 | 32:36 | 0 |
| 4 Duos | Auto / 7 / 10 | 48 | 26:46 | 29:03 | 30:21 | 0 |
| 4 Duos | 6 / 10 / 10 | 48 | 32:27 | 35:01 | 36:24 | 0 |
| 5 FFA | Bot clocks | 48 | 24:17 | 25:37 | 26:11 | 0 |
| 5 FFA | 2 / 5 / 7 | 48 | 31:27 | 32:51 | 33:36 | 0 |
| 5 FFA | 3 / 6 / 8 | 48 | 33:46 | 35:11 | 35:58 | 0 |
| 5 FFA | 4 / 7 / 10 | 48 | 36:13 | 37:45 | 38:32 | 0 |
| 5 FFA | Auto / 7 / 10 | 48 | 33:42 | 35:15 | 36:02 | 0 |
| 5 FFA | 6 / 10 / 10 | 48 | 40:36 | 42:25 | 43:01 | 0 |
| 6 FFA | Bot clocks | 48 | 24:54 | 26:24 | 26:40 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 32:14 | 34:03 | 34:27 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 34:00 | 35:54 | 36:20 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 35:53 | 37:54 | 38:24 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:35 | 37:36 | 38:06 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:38 | 39:46 | 40:20 | 0 |
| 6 Duos | Bot clocks | 48 | 24:14 | 25:48 | 25:52 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 31:05 | 33:03 | 33:16 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 32:44 | 34:48 | 35:01 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 34:35 | 36:47 | 37:01 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 34:17 | 36:29 | 36:43 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 36:18 | 38:38 | 38:55 | 0 |
| 7 FFA | Bot clocks | 48 | 26:34 | 27:38 | 27:47 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 34:51 | 36:06 | 36:34 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 36:51 | 38:17 | 38:39 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 38:58 | 40:26 | 40:51 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 38:37 | 40:05 | 40:30 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 40:59 | 42:30 | 43:00 | 0 |
| 8 FFA | Bot clocks | 48 | 27:33 | 28:24 | 28:26 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:43 | 37:54 | 38:01 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:57 | 40:10 | 40:17 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 40:09 | 41:24 | 41:32 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:45 | 41:00 | 41:08 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 41:20 | 42:37 | 42:45 | 0 |
| 8 Duos | Bot clocks | 48 | 27:11 | 28:11 | 28:12 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 35:41 | 37:07 | 37:14 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 37:45 | 39:19 | 39:24 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 38:56 | 40:33 | 40:40 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:32 | 40:09 | 40:16 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:04 | 41:43 | 41:56 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 3 cases. Fast rolls bring that figure to 0. The average saving is 3:48.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 240 auctions. 239 sold. Sellers received a combined 5,754 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Duels and finales share course history and reserve all four layouts for the full table. Full finales stay at 39, 48 and 42 seconds. From round three, eight-seat tables spend 25% less time on ordinary move animations. A permit purchase keeps its full reveal. Subsequent rent claims show both faces and the double-rent risk in a 1.3-second card. All decisions keep their clocks. The first 64 matches were used for timing comparisons. The remaining 128 use separate seeds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 96 | 43:14 | 44:05 | 0 |
| Duos | 96 | 42:31 | 43:15 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 64 8 728917 stress | grep '^SEASON,8,' | cut -c 8- >> qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
python3 tools/pacing.py --embed
```
