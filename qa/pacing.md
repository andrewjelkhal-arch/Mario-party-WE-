# What fits inside 45 minutes?

These 480 complete 12-round bot matches use the playable simulation. Both board and action games run at 60 Hz. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. Auction windows last up to eight seconds. A three-dice window lasts up to seven. Simultaneous bets count once. Permit rolls use the decision time, capped at six seconds. After round one, tables of six or more use a one-second cap on rolls without a permit. Repeat landings allow eight seconds at six or seven seats and six at eight. Landlords still have ten seconds to select a house cut or a perk. Auto assumes one second on ordinary rolls. The last row per group tests the effect of taking every timer to the limit with otherwise unchanged behavior. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 48 | 15:56 | 17:22 | 17:33 | 0 |
| 2 FFA | 2 / 5 / 7 | 48 | 19:11 | 21:04 | 21:14 | 0 |
| 2 FFA | 3 / 6 / 8 | 48 | 20:10 | 22:09 | 22:19 | 0 |
| 2 FFA | 4 / 7 / 10 | 48 | 21:20 | 23:27 | 23:37 | 0 |
| 2 FFA | Auto / 7 / 10 | 48 | 20:20 | 22:27 | 22:37 | 0 |
| 2 FFA | 6 / 10 / 10 | 48 | 23:01 | 25:16 | 25:29 | 0 |
| 3 FFA | Bot clocks | 48 | 18:55 | 21:05 | 21:06 | 0 |
| 3 FFA | 2 / 5 / 7 | 48 | 23:41 | 26:20 | 26:44 | 0 |
| 3 FFA | 3 / 6 / 8 | 48 | 25:09 | 27:55 | 28:24 | 0 |
| 3 FFA | 4 / 7 / 10 | 48 | 26:45 | 29:42 | 30:13 | 0 |
| 3 FFA | Auto / 7 / 10 | 48 | 25:15 | 28:12 | 28:43 | 0 |
| 3 FFA | 6 / 10 / 10 | 48 | 29:22 | 32:33 | 33:10 | 0 |
| 4 FFA | Bot clocks | 48 | 21:39 | 23:34 | 24:28 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 27:36 | 29:54 | 31:09 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 29:29 | 31:50 | 33:12 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 31:31 | 33:59 | 35:27 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 29:31 | 31:59 | 33:27 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 35:01 | 37:34 | 39:14 | 0 |
| 4 Duos | Bot clocks | 48 | 20:04 | 22:00 | 22:43 | 0 |
| 4 Duos | 2 / 5 / 7 | 48 | 25:16 | 27:38 | 28:46 | 0 |
| 4 Duos | 3 / 6 / 8 | 48 | 27:03 | 29:29 | 30:46 | 0 |
| 4 Duos | 4 / 7 / 10 | 48 | 29:02 | 31:36 | 33:03 | 0 |
| 4 Duos | Auto / 7 / 10 | 48 | 26:50 | 29:24 | 30:51 | 0 |
| 4 Duos | 6 / 10 / 10 | 48 | 32:33 | 35:13 | 37:04 | 0 |
| 5 FFA | Bot clocks | 48 | 24:07 | 25:41 | 26:27 | 0 |
| 5 FFA | 2 / 5 / 7 | 48 | 31:12 | 33:20 | 34:00 | 0 |
| 5 FFA | 3 / 6 / 8 | 48 | 33:30 | 35:46 | 36:22 | 0 |
| 5 FFA | 4 / 7 / 10 | 48 | 35:55 | 38:22 | 38:55 | 0 |
| 5 FFA | Auto / 7 / 10 | 48 | 33:25 | 35:52 | 36:25 | 0 |
| 5 FFA | 6 / 10 / 10 | 48 | 40:16 | 42:55 | 43:20 | 0 |
| 6 FFA | Bot clocks | 48 | 24:50 | 26:21 | 26:44 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 32:13 | 34:09 | 34:39 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 34:00 | 36:01 | 36:32 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 35:53 | 38:02 | 38:32 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:35 | 37:44 | 38:14 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:39 | 39:55 | 40:24 | 0 |
| 6 Duos | Bot clocks | 48 | 24:07 | 25:43 | 25:53 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 31:00 | 33:02 | 33:12 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 32:39 | 34:46 | 34:56 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 34:30 | 36:44 | 36:59 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 34:12 | 36:26 | 36:41 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 36:14 | 38:32 | 38:56 | 0 |
| 7 FFA | Bot clocks | 48 | 26:32 | 27:29 | 27:33 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 34:51 | 36:14 | 36:32 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 36:52 | 38:21 | 38:43 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 38:59 | 40:35 | 41:01 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 38:38 | 40:14 | 40:40 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 41:01 | 42:48 | 43:14 | 0 |
| 8 FFA | Bot clocks | 48 | 27:16 | 28:07 | 28:22 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:22 | 37:25 | 38:01 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:35 | 39:46 | 40:20 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 39:47 | 41:01 | 41:35 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:23 | 40:37 | 41:11 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 40:57 | 42:14 | 42:48 | 0 |
| 8 Duos | Bot clocks | 48 | 27:05 | 28:10 | 28:21 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 35:38 | 37:08 | 37:27 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 37:43 | 39:18 | 39:42 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 38:54 | 40:33 | 40:56 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:30 | 40:09 | 40:32 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:02 | 41:49 | 42:06 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 1 case. Fast rolls bring that figure to 0. The average saving is 3:48.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 247 auctions. 246 sold. Sellers received a combined 5,899 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Repeated duels cycle through the same four layouts as finales on an independent schedule. Full finales stay at 39, 48 and 42 seconds. From round three, eight-seat tables spend 25% less time on ordinary move animations. A permit purchase keeps its full reveal. Subsequent rent claims show both faces and the double-rent risk in a 1.3-second card. All decisions keep their clocks. The first 64 matches were used for timing comparisons. The remaining 128 use separate seeds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 96 | 43:08 | 43:55 | 0 |
| Duos | 96 | 42:28 | 43:26 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 64 8 728917 stress | grep '^SEASON,8,' | cut -c 8- >> qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
python3 tools/pacing.py --embed
```
