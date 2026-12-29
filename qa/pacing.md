# What fits inside 45 minutes?

These 480 complete 12-round bot matches use the playable simulation. Both board and action games run at 60 Hz. Match time excludes loading, lobby, pauses and postgame replays.

Each row after the bot baseline substitutes a fixed number of seconds to roll, make one buying, rent or owner decision and close a betting window. Auction windows last up to eight seconds. A three-dice window lasts up to seven. Simultaneous bets count once. Permit rolls use the decision time, capped at six seconds. After round one, tables of six or more use a one-second cap on rolls without a permit. Repeat landings allow eight seconds at six or seven seats and six at eight. Landlords still have ten seconds to select a house cut or a perk. Auto assumes one second on ordinary rolls. The last row per group tests the effect of taking every timer to the limit with otherwise unchanged behavior. The orders of choices, rolls, contests and outcomes stay fixed. These are sensitivity estimates. No people took part.

| Seats | Roll / decision / market | Matches | Mean | P95 | Max | Over 45 min |
|---|---|---:|---:|---:|---:|---:|
| 2 FFA | Bot clocks | 48 | 15:44 | 17:26 | 17:46 | 0 |
| 2 FFA | 2 / 5 / 7 | 48 | 18:57 | 21:06 | 21:23 | 0 |
| 2 FFA | 3 / 6 / 8 | 48 | 19:56 | 22:12 | 22:27 | 0 |
| 2 FFA | 4 / 7 / 10 | 48 | 21:06 | 23:31 | 23:44 | 0 |
| 2 FFA | Auto / 7 / 10 | 48 | 20:04 | 22:31 | 22:44 | 0 |
| 2 FFA | 6 / 10 / 10 | 48 | 22:47 | 25:26 | 25:38 | 0 |
| 3 FFA | Bot clocks | 48 | 18:22 | 20:26 | 21:09 | 0 |
| 3 FFA | 2 / 5 / 7 | 48 | 22:59 | 25:37 | 26:23 | 0 |
| 3 FFA | 3 / 6 / 8 | 48 | 24:25 | 27:12 | 27:56 | 0 |
| 3 FFA | 4 / 7 / 10 | 48 | 25:59 | 28:59 | 29:40 | 0 |
| 3 FFA | Auto / 7 / 10 | 48 | 24:28 | 27:29 | 28:10 | 0 |
| 3 FFA | 6 / 10 / 10 | 48 | 28:34 | 31:56 | 32:22 | 0 |
| 4 FFA | Bot clocks | 48 | 21:09 | 23:08 | 23:33 | 0 |
| 4 FFA | 2 / 5 / 7 | 48 | 26:57 | 29:24 | 30:01 | 0 |
| 4 FFA | 3 / 6 / 8 | 48 | 28:49 | 31:24 | 32:02 | 0 |
| 4 FFA | 4 / 7 / 10 | 48 | 30:49 | 33:35 | 34:14 | 0 |
| 4 FFA | Auto / 7 / 10 | 48 | 28:46 | 31:32 | 32:14 | 0 |
| 4 FFA | 6 / 10 / 10 | 48 | 34:17 | 37:20 | 37:58 | 0 |
| 4 Duos | Bot clocks | 48 | 19:45 | 21:58 | 22:14 | 0 |
| 4 Duos | 2 / 5 / 7 | 48 | 24:53 | 27:38 | 27:42 | 0 |
| 4 Duos | 3 / 6 / 8 | 48 | 26:39 | 29:27 | 29:35 | 0 |
| 4 Duos | 4 / 7 / 10 | 48 | 28:37 | 31:31 | 31:44 | 0 |
| 4 Duos | Auto / 7 / 10 | 48 | 26:25 | 29:19 | 29:32 | 0 |
| 4 Duos | 6 / 10 / 10 | 48 | 32:07 | 34:59 | 35:27 | 0 |
| 5 FFA | Bot clocks | 48 | 23:56 | 25:42 | 26:11 | 0 |
| 5 FFA | 2 / 5 / 7 | 48 | 30:57 | 33:17 | 33:27 | 0 |
| 5 FFA | 3 / 6 / 8 | 48 | 33:14 | 35:44 | 35:49 | 0 |
| 5 FFA | 4 / 7 / 10 | 48 | 35:41 | 38:21 | 38:26 | 0 |
| 5 FFA | Auto / 7 / 10 | 48 | 33:06 | 35:46 | 35:51 | 0 |
| 5 FFA | 6 / 10 / 10 | 48 | 40:05 | 43:00 | 43:17 | 0 |
| 6 FFA | Bot clocks | 48 | 24:35 | 25:51 | 26:46 | 0 |
| 6 FFA | 2 / 5 / 7 | 48 | 31:48 | 33:20 | 34:52 | 0 |
| 6 FFA | 3 / 6 / 8 | 48 | 33:32 | 35:11 | 36:48 | 0 |
| 6 FFA | 4 / 7 / 10 | 48 | 35:25 | 37:10 | 38:52 | 0 |
| 6 FFA | Auto / 7 / 10 | 48 | 35:07 | 36:52 | 38:34 | 0 |
| 6 FFA | 6 / 10 / 10 | 48 | 37:10 | 39:03 | 40:48 | 0 |
| 6 Duos | Bot clocks | 48 | 24:01 | 25:25 | 26:16 | 0 |
| 6 Duos | 2 / 5 / 7 | 48 | 30:51 | 32:51 | 33:45 | 0 |
| 6 Duos | 3 / 6 / 8 | 48 | 32:29 | 34:41 | 35:31 | 0 |
| 6 Duos | 4 / 7 / 10 | 48 | 34:20 | 36:39 | 37:32 | 0 |
| 6 Duos | Auto / 7 / 10 | 48 | 34:02 | 36:21 | 37:14 | 0 |
| 6 Duos | 6 / 10 / 10 | 48 | 36:04 | 38:29 | 39:27 | 0 |
| 7 FFA | Bot clocks | 48 | 26:21 | 27:27 | 27:31 | 0 |
| 7 FFA | 2 / 5 / 7 | 48 | 34:32 | 35:54 | 36:13 | 0 |
| 7 FFA | 3 / 6 / 8 | 48 | 36:30 | 37:56 | 38:22 | 0 |
| 7 FFA | 4 / 7 / 10 | 48 | 38:38 | 40:08 | 40:40 | 0 |
| 7 FFA | Auto / 7 / 10 | 48 | 38:17 | 39:47 | 40:19 | 0 |
| 7 FFA | 6 / 10 / 10 | 48 | 40:40 | 42:17 | 42:55 | 0 |
| 8 FFA | Bot clocks | 48 | 27:41 | 28:35 | 28:40 | 0 |
| 8 FFA | 2 / 5 / 7 | 48 | 36:34 | 37:50 | 37:53 | 0 |
| 8 FFA | 3 / 6 / 8 | 48 | 38:44 | 40:06 | 40:09 | 0 |
| 8 FFA | 4 / 7 / 10 | 48 | 39:55 | 41:21 | 41:24 | 0 |
| 8 FFA | Auto / 7 / 10 | 48 | 39:31 | 40:57 | 41:00 | 0 |
| 8 FFA | 6 / 10 / 10 | 48 | 41:04 | 42:36 | 42:37 | 0 |
| 8 Duos | Bot clocks | 48 | 27:33 | 28:32 | 28:37 | 0 |
| 8 Duos | 2 / 5 / 7 | 48 | 36:04 | 37:33 | 37:49 | 0 |
| 8 Duos | 3 / 6 / 8 | 48 | 38:08 | 39:47 | 40:05 | 0 |
| 8 Duos | 4 / 7 / 10 | 48 | 39:19 | 41:03 | 41:21 | 0 |
| 8 Duos | Auto / 7 / 10 | 48 | 38:55 | 40:39 | 40:57 | 0 |
| 8 Duos | 6 / 10 / 10 | 48 | 40:28 | 42:19 | 42:37 | 0 |

At 4 / 7 / 10, the same 96 eight-seat matches with a manual roll every time would go over 45 minutes in 10 cases. Fast rolls bring that figure to 0. The average saving is 3:54.

The eight-seat free-for-all games included 96 temporary crew races in 192 race finales. The other races used solo cars. Pending rent disputes can require solo assignments.

The full tables offered 256 auctions. 255 sold. Sellers received a combined 6,119 chips.

## What if everyone waits?

An independent stress run uses actual 60 Hz clocks with eight scripted seats. Each seat waits until the last tick. The script builds when possible, lists every eligible lot, bids the minimum, challenges every rent and always plays rigged. It lets every betting window and minigame run to timeout. Rent duels use 30 seconds on the roof and track, 34 seconds and a shorter course in the mine. Full finales stay at 39, 48 and 42 seconds. These runs exercise high load. Different rolls and decisions could take longer.

| Mode | Stress matches | Mean | Longest | Over 45 min |
|---|---:|---:|---:|---:|
| FFA | 32 | 43:33 | 44:10 | 0 |
| Duos | 32 | 43:03 | 44:00 | 0 |

The upper tail matters more than the mean for an eight-person stream. Track the actual wall clock from launch to the standings in five real sessions. Log a pause separately. Ask observers to write down long waits before suggesting changes.

Reproduce the data from the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 48 | grep '^SEASON,' | cut -c 8- > qa/season.csv
./tools/godot.sh --headless --path game --script ../tests/season.gd -- 32 8 80189 stress | grep '^SEASON,' | cut -c 8- > qa/clock-stress.csv
python3 tools/pacing.py > qa/pacing.md
```
