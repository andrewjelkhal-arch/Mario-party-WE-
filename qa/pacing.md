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
| 4 FFA | Bot clocks | 48 | 21:17 | 23:13 | 24:08 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 27:09 | 29:53 | 30:33 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 29:01 | 31:57 | 32:34 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 31:01 | 34:12 | 34:46 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 29:01 | 32:12 | 32:46 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 34:29 | 38:11 | 38:34 | 0 |
| 4 Duos | Bot clocks | 48 | 20:10 | 21:49 | 22:00 | 0 |
| 4 Duos | 2 / 5 / 7 | 48 | 25:24 | 27:17 | 27:46 | 0 |
| 4 Duos | 3 / 6 / 8 | 48 | 27:10 | 29:05 | 29:42 | 0 |
| 4 Duos | 4 / 7 / 10 | 48 | 29:10 | 31:14 | 31:54 | 0 |
| 4 Duos | Auto / 7 / 10 | 48 | 26:58 | 29:02 | 29:42 | 0 |
| 4 Duos | 6 / 10 / 10 | 48 | 32:42 | 35:03 | 35:46 | 0 |
| 5 FFA | Bot clocks | 48 | 24:04 | 26:03 | 26:26 | 0 |
| 5 FFA | 2 / 5 / 7 | 48 | 31:10 | 33:35 | 34:14 | 0 |
| 5 FFA | 3 / 6 / 8 | 48 | 33:28 | 35:55 | 36:46 | 0 |
| 5 FFA | 4 / 7 / 10 | 48 | 35:53 | 38:26 | 39:31 | 0 |
| 5 FFA | Auto / 7 / 10 | 48 | 33:23 | 35:56 | 37:01 | 0 |
| 5 FFA | 6 / 10 / 10 | 48 | 40:15 | 42:51 | 44:32 | 0 |
| 6 FFA | Bot clocks | 48 | 24:55 | 26:26 | 26:35 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 32:18 | 33:49 | 34:30 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 34:05 | 35:40 | 36:21 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 35:59 | 37:45 | 38:20 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:41 | 37:27 | 38:02 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:44 | 39:42 | 40:13 | 0 |
| 6 Duos | Bot clocks | 48 | 24:13 | 26:02 | 26:25 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 31:04 | 33:18 | 33:54 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 32:42 | 35:06 | 35:39 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 34:33 | 37:11 | 37:41 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 34:15 | 36:53 | 37:23 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 36:16 | 39:10 | 39:37 | 0 |
| 7 FFA | Bot clocks | 48 | 26:41 | 27:41 | 27:45 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 35:00 | 36:19 | 36:30 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 37:01 | 38:28 | 38:38 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 39:08 | 40:45 | 40:57 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 38:47 | 40:24 | 40:36 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 41:10 | 42:50 | 43:11 | 0 |
| 8 FFA | Bot clocks | 48 | 27:31 | 28:18 | 28:29 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:33 | 37:32 | 37:32 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:45 | 39:46 | 39:53 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 39:58 | 41:00 | 41:08 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:34 | 40:36 | 40:44 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 41:08 | 42:16 | 42:21 | 0 |
| 8 Duos | Bot clocks | 48 | 27:15 | 28:11 | 28:18 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 35:45 | 37:04 | 37:13 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 37:48 | 39:14 | 39:24 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 39:00 | 40:29 | 40:38 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:36 | 40:05 | 40:14 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:09 | 41:41 | 41:48 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 0 cases. Fast rolls bring that figure to 0. The average saving is 3:48.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 214 auctions. 213 sold. Sellers received a combined 4,922 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Duels and finales share course history and reserve all four layouts for the full table. Full finales stay at 39, 48 and 42 seconds. From round three, eight-seat tables spend 25% less time on ordinary move animations. A permit purchase keeps its full reveal. Subsequent rent claims show both faces and the double-rent risk in a 1.3-second card. All decisions keep their clocks. The first 64 matches were used for timing comparisons. The remaining 128 use separate seeds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 96 | 43:11 | 44:01 | 0 |
| Duos | 96 | 42:26 | 43:32 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 64 8 728917 stress | grep '^SEASON,8,' | cut -c 8- >> qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
python3 tools/pacing.py --embed
```
