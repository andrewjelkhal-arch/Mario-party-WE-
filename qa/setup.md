# Choosing a match length

A short game gives each player a finale in each round, with time for **at most one Rent Duel per round**. If everyone wants the landlord decision, choose 12 rounds or take turns in the guided duel. See [results with people represented by scripted seats](mixed.md) and [all seats eligible](landlords.md).

Setup and Room Rules share an estimate. It covers board play and minigames with standard decision clocks. Local double-time and untimed settings replace it with the actual rule. The lower number rounds mean automated play to the nearest five minutes. The higher number rounds the slowest replay with full decision clocks up to five minutes. Both formats contribute where supported. Shorter clocks at six seats can offset the extra player. Neither endpoint is a guarantee. Travel, lobby time, pauses and watching clips are outside the model.

The middle profile allows three seconds to roll, six to decide and eight to place a bet, subject to the clocks in [the full pacing study](pacing.md). All times below are minutes and seconds.

| Rounds | Seats | Matches | Mean bot time | Mean at 3 / 6 / 8 | Longest at full clocks | Menu minutes |
|---:|---:|---:|---:|---:|---:|---:|
| 4 | 2 | 18 | 5:34 | 7:05 | 9:12 | 5–10 |
| 4 | 3 | 18 | 6:17 | 8:24 | 11:12 | 5–15 |
| 4 | 4 | 36 | 6:57 | 9:29 | 12:36 | 5–15 |
| 4 | 5 | 18 | 8:02 | 11:19 | 15:09 | 10–20 |
| 4 | 6 | 36 | 8:06 | 11:18 | 14:30 | 10–15 |
| 4 | 7 | 18 | 8:59 | 12:46 | 15:24 | 10–20 |
| 4 | 8 | 36 | 9:20 | 13:23 | 15:43 | 10–20 |
| 8 | 2 | 18 | 10:33 | 13:27 | 16:59 | 10–20 |
| 8 | 3 | 18 | 12:14 | 16:26 | 21:19 | 10–25 |
| 8 | 4 | 36 | 13:40 | 18:38 | 24:15 | 15–25 |
| 8 | 5 | 18 | 15:55 | 22:25 | 29:33 | 15–30 |
| 8 | 6 | 36 | 16:17 | 22:27 | 27:59 | 15–30 |
| 8 | 7 | 18 | 17:56 | 25:16 | 29:39 | 20–30 |
| 8 | 8 | 36 | 18:18 | 26:04 | 29:49 | 20–30 |
| 12 | 2 | 48 | 16:03 | 20:19 | 26:53 | 15–30 |
| 12 | 3 | 48 | 18:46 | 24:54 | 32:19 | 20–35 |
| 12 | 4 | 96 | 21:03 | 28:31 | 38:59 | 20–40 |
| 12 | 5 | 48 | 24:04 | 33:28 | 44:32 | 25–45 |
| 12 | 6 | 96 | 24:31 | 33:19 | 40:13 | 25–45 |
| 12 | 7 | 48 | 26:40 | 36:59 | 43:06 | 25–45 |
| 12 | 8 | 96 | 27:20 | 38:19 | 42:40 | 25–45 |
| 15 | 2 | 18 | 19:45 | 25:05 | 30:41 | 20–35 |
| 15 | 3 | 18 | 23:39 | 31:29 | 39:49 | 25–40 |
| 15 | 4 | 36 | 26:35 | 35:58 | 47:04 | 25–50 |
| 15 | 5 | 18 | 30:37 | 42:42 | 54:50 | 30–55 |
| 15 | 6 | 36 | 30:46 | 41:54 | 50:34 | 30–55 |
| 15 | 7 | 18 | 33:20 | 46:24 | 53:17 | 35–55 |
| 15 | 8 | 36 | 33:59 | 47:47 | 52:49 | 35–55 |

## Repeating this check

Run `python3 tools/planning.py` from the repository root. It checks the 28 ranges in the game config against [540 short and extended matches](presets.csv) and [480 regular matches](season.csv). To regenerate the added presets, run `./tools/godot.sh --headless --path game --script ../tests/season.gd -- 18 0 132059 rounds=4`, then repeat with 8 and 15. Retain only SEASON rows, replace that first field with the number of rounds and combine under one header. Use the same seed for each table size. No human decisions or network delays are included.
