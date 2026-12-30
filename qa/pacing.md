# What fits inside 45 minutes?

These 480 complete 12-round bot matches use the playable simulation. Both board and action games run at 60 Hz. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. Auction windows last up to eight seconds. A dice prediction lasts up to seven. Simultaneous bets count once. Permit rolls use the decision time, capped at six seconds. After round one, tables of six or more use a one-second cap on rolls without a permit. Repeat landings allow eight seconds at six or seven seats and six at eight. Landlords still have ten seconds to select a house cut or a perk. Auto assumes one second on ordinary rolls. The last row per group tests the effect of taking every timer to the limit with otherwise unchanged behavior. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 48 | 16:03 | 17:25 | 18:25 | 0 |
| 2 FFA | 2 / 5 / 7 | 48 | 19:19 | 20:57 | 22:20 | 0 |
| 2 FFA | 3 / 6 / 8 | 48 | 20:19 | 21:59 | 23:29 | 0 |
| 2 FFA | 4 / 7 / 10 | 48 | 21:29 | 23:14 | 24:52 | 0 |
| 2 FFA | Auto / 7 / 10 | 48 | 20:29 | 22:14 | 23:52 | 0 |
| 2 FFA | 6 / 10 / 10 | 48 | 23:10 | 24:57 | 26:53 | 0 |
| 3 FFA | Bot clocks | 48 | 18:46 | 20:19 | 21:10 | 0 |
| 3 FFA | 2 / 5 / 7 | 48 | 23:27 | 25:32 | 26:24 | 0 |
| 3 FFA | 3 / 6 / 8 | 48 | 24:54 | 27:06 | 27:57 | 0 |
| 3 FFA | 4 / 7 / 10 | 48 | 26:30 | 28:50 | 29:40 | 0 |
| 3 FFA | Auto / 7 / 10 | 48 | 25:00 | 27:20 | 28:10 | 0 |
| 3 FFA | 6 / 10 / 10 | 48 | 29:05 | 31:38 | 32:19 | 0 |
| 4 FFA | Bot clocks | 48 | 21:16 | 22:56 | 23:47 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 27:08 | 28:58 | 30:07 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 28:59 | 30:55 | 32:06 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 30:59 | 33:04 | 34:17 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 28:59 | 31:04 | 32:17 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 34:27 | 36:45 | 37:58 | 0 |
| 4 Duos | Bot clocks | 48 | 20:11 | 21:39 | 22:48 | 0 |
| 4 Duos | 2 / 5 / 7 | 48 | 25:25 | 27:12 | 28:28 | 0 |
| 4 Duos | 3 / 6 / 8 | 48 | 27:11 | 29:05 | 30:23 | 0 |
| 4 Duos | 4 / 7 / 10 | 48 | 29:11 | 31:14 | 32:36 | 0 |
| 4 Duos | Auto / 7 / 10 | 48 | 26:59 | 29:02 | 30:21 | 0 |
| 4 Duos | 6 / 10 / 10 | 48 | 32:42 | 34:57 | 36:24 | 0 |
| 5 FFA | Bot clocks | 48 | 24:03 | 25:06 | 26:01 | 0 |
| 5 FFA | 2 / 5 / 7 | 48 | 31:10 | 32:34 | 33:19 | 0 |
| 5 FFA | 3 / 6 / 8 | 48 | 33:28 | 34:56 | 35:38 | 0 |
| 5 FFA | 4 / 7 / 10 | 48 | 35:54 | 37:29 | 38:10 | 0 |
| 5 FFA | Auto / 7 / 10 | 48 | 33:24 | 34:59 | 35:40 | 0 |
| 5 FFA | 6 / 10 / 10 | 48 | 40:16 | 42:06 | 42:38 | 0 |
| 6 FFA | Bot clocks | 48 | 24:51 | 25:52 | 26:37 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 32:14 | 33:32 | 34:33 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 34:00 | 35:24 | 36:28 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 35:54 | 37:25 | 38:33 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:36 | 37:07 | 38:15 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:40 | 39:20 | 40:30 | 0 |
| 6 Duos | Bot clocks | 48 | 24:14 | 25:56 | 26:25 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 31:04 | 33:14 | 33:54 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 32:43 | 35:00 | 35:39 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 34:33 | 36:58 | 37:41 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 34:15 | 36:40 | 37:23 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 36:16 | 38:48 | 39:37 | 0 |
| 7 FFA | Bot clocks | 48 | 26:38 | 27:39 | 27:42 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 34:56 | 36:09 | 36:19 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 36:56 | 38:11 | 38:24 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 39:03 | 40:24 | 40:36 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 38:42 | 40:03 | 40:15 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 41:05 | 42:33 | 42:41 | 0 |
| 8 FFA | Bot clocks | 48 | 27:31 | 28:14 | 28:20 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:39 | 37:44 | 37:50 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:52 | 40:05 | 40:07 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 40:05 | 41:20 | 41:22 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:41 | 40:56 | 40:58 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 41:15 | 42:34 | 42:36 | 0 |
| 8 Duos | Bot clocks | 48 | 27:15 | 28:14 | 28:18 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 35:48 | 37:14 | 37:37 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 37:52 | 39:24 | 39:55 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 39:03 | 40:38 | 41:09 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:39 | 40:14 | 40:45 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:12 | 41:48 | 42:19 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 1 case. Fast rolls bring that figure to 0. The average saving is 3:48.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 253 auctions. 253 sold. Sellers received a combined 6,003 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Duels and finales share course history and reserve all four layouts for the full table. Full finales stay at 39, 48 and 42 seconds. From round three, eight-seat tables spend 25% less time on ordinary move animations. A permit purchase keeps its full reveal. Subsequent rent claims show both faces and the double-rent risk in a 1.3-second card. All decisions keep their clocks. The first 64 matches were used for timing comparisons. The remaining 128 use separate seeds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 96 | 43:14 | 44:06 | 0 |
| Duos | 96 | 42:30 | 43:33 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 64 8 728917 stress | grep '^SEASON,8,' | cut -c 8- >> qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
python3 tools/pacing.py --embed
```
