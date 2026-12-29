# What fits inside 45 minutes?

These 480 complete 12-round bot matches use the playable simulation. Both board and action games run at 60 Hz. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. Auction windows last up to eight seconds. A three-dice window lasts up to seven. Simultaneous bets count once. Permit rolls use the decision time, capped at six seconds. After round one, tables of six or more use a one-second cap on rolls without a permit. Repeat landings allow eight seconds at six or seven seats and six at eight. Landlords still have ten seconds to select a house cut or a perk. Auto assumes one second on ordinary rolls. The last row per group tests the effect of taking every timer to the limit with otherwise unchanged behavior. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 48 | 15:40 | 16:51 | 17:28 | 0 |
| 2 FFA | 2 / 5 / 7 | 48 | 18:52 | 20:13 | 21:06 | 0 |
| 2 FFA | 3 / 6 / 8 | 48 | 19:51 | 21:15 | 22:10 | 0 |
| 2 FFA | 4 / 7 / 10 | 48 | 21:01 | 22:31 | 23:27 | 0 |
| 2 FFA | Auto / 7 / 10 | 48 | 20:00 | 21:28 | 22:27 | 0 |
| 2 FFA | 6 / 10 / 10 | 48 | 22:43 | 24:22 | 25:16 | 0 |
| 3 FFA | Bot clocks | 48 | 18:36 | 20:20 | 20:26 | 0 |
| 3 FFA | 2 / 5 / 7 | 48 | 23:14 | 25:37 | 25:46 | 0 |
| 3 FFA | 3 / 6 / 8 | 48 | 24:41 | 27:12 | 27:24 | 0 |
| 3 FFA | 4 / 7 / 10 | 48 | 26:17 | 28:57 | 29:11 | 0 |
| 3 FFA | Auto / 7 / 10 | 48 | 24:46 | 27:27 | 27:41 | 0 |
| 3 FFA | 6 / 10 / 10 | 48 | 28:54 | 31:41 | 32:08 | 0 |
| 4 FFA | Bot clocks | 48 | 21:11 | 23:07 | 23:35 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 27:05 | 29:40 | 30:03 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 28:58 | 31:43 | 32:05 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 30:59 | 33:52 | 34:19 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 28:57 | 31:49 | 32:19 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 34:29 | 37:32 | 38:09 | 0 |
| 4 Duos | Bot clocks | 48 | 19:37 | 21:24 | 21:56 | 0 |
| 4 Duos | 2 / 5 / 7 | 48 | 24:47 | 27:09 | 27:34 | 0 |
| 4 Duos | 3 / 6 / 8 | 48 | 26:32 | 29:03 | 29:23 | 0 |
| 4 Duos | 4 / 7 / 10 | 48 | 28:31 | 31:12 | 31:31 | 0 |
| 4 Duos | Auto / 7 / 10 | 48 | 26:19 | 29:00 | 29:16 | 0 |
| 4 Duos | 6 / 10 / 10 | 48 | 32:01 | 34:59 | 35:13 | 0 |
| 5 FFA | Bot clocks | 48 | 23:23 | 24:59 | 25:09 | 0 |
| 5 FFA | 2 / 5 / 7 | 48 | 30:20 | 32:19 | 32:38 | 0 |
| 5 FFA | 3 / 6 / 8 | 48 | 32:36 | 34:41 | 35:04 | 0 |
| 5 FFA | 4 / 7 / 10 | 48 | 35:01 | 37:13 | 37:40 | 0 |
| 5 FFA | Auto / 7 / 10 | 48 | 32:27 | 34:37 | 35:07 | 0 |
| 5 FFA | 6 / 10 / 10 | 48 | 39:23 | 41:45 | 42:25 | 0 |
| 6 FFA | Bot clocks | 48 | 24:29 | 25:54 | 26:17 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 31:42 | 33:26 | 34:05 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 33:26 | 35:15 | 35:58 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 35:20 | 37:18 | 38:04 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:02 | 37:00 | 37:46 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:06 | 39:15 | 40:00 | 0 |
| 6 Duos | Bot clocks | 48 | 23:30 | 24:34 | 25:17 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 30:15 | 31:50 | 32:38 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 31:52 | 33:33 | 34:25 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 33:41 | 35:29 | 36:26 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 33:23 | 35:11 | 36:08 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 35:22 | 37:17 | 38:19 | 0 |
| 7 FFA | Bot clocks | 48 | 25:59 | 26:58 | 27:15 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 34:02 | 35:29 | 35:44 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 35:59 | 37:30 | 37:50 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 38:04 | 39:40 | 40:07 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 37:43 | 39:19 | 39:46 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 40:04 | 41:47 | 42:15 | 0 |
| 8 FFA | Bot clocks | 48 | 27:38 | 28:29 | 28:33 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:29 | 37:25 | 37:41 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:38 | 39:35 | 39:54 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 39:50 | 40:50 | 41:10 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:26 | 40:26 | 40:46 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 41:00 | 42:03 | 42:26 | 0 |
| 8 Duos | Bot clocks | 48 | 27:11 | 28:17 | 28:34 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 35:43 | 37:15 | 37:44 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 37:47 | 39:25 | 39:55 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 38:58 | 40:41 | 41:10 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:34 | 40:17 | 40:46 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:06 | 41:57 | 42:23 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 3 cases. Fast rolls bring that figure to 0. The average saving is 3:55.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 279 auctions. 278 sold. Sellers received a combined 6,758 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Full finales stay at 39, 48 and 42 seconds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 32 | 43:23 | 44:17 | 0 |
| Duos | 32 | 42:41 | 43:57 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
```
