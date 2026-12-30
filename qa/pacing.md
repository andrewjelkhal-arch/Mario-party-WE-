# What fits inside 45 minutes?

These 480 complete 12-round bot matches use the playable simulation. Both board and action games run at 60 Hz. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. Auction windows last up to eight seconds. A three-dice window lasts up to seven. Simultaneous bets count once. Permit rolls use the decision time, capped at six seconds. After round one, tables of six or more use a one-second cap on rolls without a permit. Repeat landings allow eight seconds at six or seven seats and six at eight. Landlords still have ten seconds to select a house cut or a perk. Auto assumes one second on ordinary rolls. The last row per group tests the effect of taking every timer to the limit with otherwise unchanged behavior. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 48 | 15:54 | 17:18 | 17:30 | 0 |
| 2 FFA | 2 / 5 / 7 | 48 | 19:09 | 20:55 | 21:14 | 0 |
| 2 FFA | 3 / 6 / 8 | 48 | 20:08 | 22:00 | 22:19 | 0 |
| 2 FFA | 4 / 7 / 10 | 48 | 21:18 | 23:18 | 23:37 | 0 |
| 2 FFA | Auto / 7 / 10 | 48 | 20:18 | 22:18 | 22:37 | 0 |
| 2 FFA | 6 / 10 / 10 | 48 | 22:59 | 25:10 | 25:29 | 0 |
| 3 FFA | Bot clocks | 48 | 18:54 | 21:05 | 21:06 | 0 |
| 3 FFA | 2 / 5 / 7 | 48 | 23:38 | 26:20 | 26:44 | 0 |
| 3 FFA | 3 / 6 / 8 | 48 | 25:06 | 27:53 | 28:24 | 0 |
| 3 FFA | 4 / 7 / 10 | 48 | 26:42 | 29:37 | 30:13 | 0 |
| 3 FFA | Auto / 7 / 10 | 48 | 25:12 | 28:07 | 28:43 | 0 |
| 3 FFA | 6 / 10 / 10 | 48 | 29:18 | 32:19 | 33:10 | 0 |
| 4 FFA | Bot clocks | 48 | 21:33 | 23:34 | 24:28 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 27:29 | 29:54 | 31:09 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 29:22 | 31:50 | 33:12 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 31:23 | 33:59 | 35:27 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 29:23 | 31:59 | 33:27 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 34:53 | 37:34 | 39:14 | 0 |
| 4 Duos | Bot clocks | 48 | 20:05 | 22:03 | 22:15 | 0 |
| 4 Duos | 2 / 5 / 7 | 48 | 25:17 | 27:47 | 28:03 | 0 |
| 4 Duos | 3 / 6 / 8 | 48 | 27:03 | 29:41 | 29:58 | 0 |
| 4 Duos | 4 / 7 / 10 | 48 | 29:03 | 31:51 | 32:09 | 0 |
| 4 Duos | Auto / 7 / 10 | 48 | 26:51 | 29:39 | 29:57 | 0 |
| 4 Duos | 6 / 10 / 10 | 48 | 32:33 | 35:37 | 35:58 | 0 |
| 5 FFA | Bot clocks | 48 | 24:09 | 25:35 | 25:46 | 0 |
| 5 FFA | 2 / 5 / 7 | 48 | 31:16 | 32:43 | 32:56 | 0 |
| 5 FFA | 3 / 6 / 8 | 48 | 33:34 | 35:01 | 35:17 | 0 |
| 5 FFA | 4 / 7 / 10 | 48 | 36:00 | 37:31 | 37:49 | 0 |
| 5 FFA | Auto / 7 / 10 | 48 | 33:30 | 35:01 | 35:19 | 0 |
| 5 FFA | 6 / 10 / 10 | 48 | 40:22 | 42:05 | 42:17 | 0 |
| 6 FFA | Bot clocks | 48 | 24:57 | 26:18 | 26:35 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 32:21 | 34:12 | 34:23 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 34:08 | 36:02 | 36:18 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 36:02 | 38:01 | 38:27 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:44 | 37:43 | 38:09 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:49 | 39:52 | 40:28 | 0 |
| 6 Duos | Bot clocks | 48 | 24:11 | 25:50 | 25:56 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 31:02 | 33:05 | 33:21 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 32:40 | 34:50 | 35:06 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 34:31 | 36:46 | 37:06 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 34:13 | 36:28 | 36:48 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 36:14 | 38:37 | 39:00 | 0 |
| 7 FFA | Bot clocks | 48 | 26:36 | 27:36 | 27:45 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 34:54 | 36:19 | 36:23 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 36:55 | 38:24 | 38:30 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 39:02 | 40:36 | 40:49 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 38:41 | 40:15 | 40:28 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 41:04 | 42:50 | 43:03 | 0 |
| 8 FFA | Bot clocks | 48 | 27:28 | 28:22 | 28:27 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:36 | 37:40 | 38:16 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:50 | 40:00 | 40:35 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 40:02 | 41:16 | 41:50 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:38 | 40:52 | 41:26 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 41:12 | 42:32 | 43:03 | 0 |
| 8 Duos | Bot clocks | 48 | 27:06 | 28:16 | 28:19 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 35:39 | 37:03 | 37:24 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 37:44 | 39:08 | 39:35 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 38:54 | 40:24 | 40:51 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:30 | 40:00 | 40:27 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:02 | 41:40 | 42:07 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 2 cases. Fast rolls bring that figure to 0. The average saving is 3:48.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 238 auctions. 237 sold. Sellers received a combined 5,681 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Repeated duels cycle through the same four layouts as finales on an independent schedule. Full finales stay at 39, 48 and 42 seconds. From round three, eight-seat tables spend 25% less time on ordinary move animations. A permit purchase keeps its full reveal. Subsequent rent claims show both faces and the double-rent risk in a 1.3-second card. All decisions keep their clocks. The first 64 matches were used for timing comparisons. The remaining 128 use separate seeds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 96 | 43:12 | 44:11 | 0 |
| Duos | 96 | 42:28 | 43:20 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 64 8 728917 stress | grep '^SEASON,8,' | cut -c 8- >> qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
python3 tools/pacing.py --embed
```
