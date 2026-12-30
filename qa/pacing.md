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
| 4 FFA | Bot clocks | 48 | 21:56 | 23:46 | 24:04 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 27:57 | 30:16 | 30:37 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 29:51 | 32:12 | 32:43 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 31:54 | 34:20 | 35:00 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 29:54 | 32:20 | 33:00 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 35:27 | 37:53 | 38:59 | 0 |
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
| 6 FFA | Bot clocks | 48 | 24:56 | 26:26 | 26:35 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 32:19 | 34:07 | 34:30 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 34:05 | 35:57 | 36:21 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 35:59 | 37:58 | 38:20 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:41 | 37:40 | 38:02 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:44 | 39:51 | 40:13 | 0 |
| 6 Duos | Bot clocks | 48 | 24:06 | 26:02 | 26:25 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 30:55 | 33:15 | 33:54 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 32:33 | 35:06 | 35:39 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 34:23 | 37:11 | 37:41 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 34:05 | 36:53 | 37:23 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 36:05 | 39:10 | 39:37 | 0 |
| 7 FFA | Bot clocks | 48 | 26:40 | 27:36 | 27:43 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 34:58 | 36:18 | 36:29 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 36:59 | 38:25 | 38:39 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 39:06 | 40:39 | 40:55 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 38:45 | 40:18 | 40:34 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 41:08 | 42:48 | 43:06 | 0 |
| 8 FFA | Bot clocks | 48 | 27:30 | 28:14 | 28:21 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:38 | 37:36 | 37:45 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:52 | 39:54 | 40:08 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 40:04 | 41:07 | 41:24 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:40 | 40:43 | 41:00 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 41:14 | 42:20 | 42:40 | 0 |
| 8 Duos | Bot clocks | 48 | 27:11 | 28:11 | 28:18 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 35:43 | 36:58 | 37:13 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 37:47 | 39:09 | 39:24 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 38:58 | 40:25 | 40:38 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:34 | 40:01 | 40:14 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:06 | 41:41 | 41:48 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 0 cases. Fast rolls bring that figure to 0. The average saving is 3:48.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 231 auctions. 230 sold. Sellers received a combined 5,297 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Duels and finales share course history and reserve all four layouts for the full table. Full finales stay at 39, 48 and 42 seconds. From round three, eight-seat tables spend 25% less time on ordinary move animations. A permit purchase keeps its full reveal. Subsequent rent claims show both faces and the double-rent risk in a 1.3-second card. All decisions keep their clocks. The first 64 matches were used for timing comparisons. The remaining 128 use separate seeds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 96 | 43:05 | 44:02 | 0 |
| Duos | 96 | 42:25 | 43:19 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 64 8 728917 stress | grep '^SEASON,8,' | cut -c 8- >> qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
python3 tools/pacing.py --embed
```
