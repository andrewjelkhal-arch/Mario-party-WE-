# Choosing a match length

A short game gives each player a finale in each round, with time for **at most one Rent Duel per round**. If everyone wants the landlord decision, choose 12 rounds or take turns in the guided duel. See [results with people represented by scripted seats](mixed.md) and [all seats eligible](landlords.md).

## Decision timer in 0.5.2

Use **Timer** beside **Match length**, or select **Rules → Timer → Apply rules** in a lobby. Every board decision starts with **30 seconds** by default. Players can act immediately. Timed choices allow 15, 30 or 60 seconds, with **No limit** available for local games. The longer preset also doubles the minigame reading time. Minigame action and dice movement keep their own clocks. Auto roll is optional per device and never skips a building permit.

The eight-seat 12-round model averaged **40 minutes 54 seconds** across both modes with three seconds per roll, six per decision and eight per market. A player who needs more time can keep the 30-second default and choose fewer rounds. In a separate [stress test](pacing.md), all 192 scripted groups that took every decision to its deadline exceeded the 45-minute playtest target. None of these simulations establishes how long a human group takes.

## How to read the estimates

Setup labels the default estimate **Active play**. A custom timer replaces this estimate with the applicable rule. For each format, the lower end rounds its average automated match to the nearest five minutes. The upper end rounds its longest simulation at 6 / 10 / 10 up to five minutes. A shared range covers both formats where Duos is available. For example, at eight seats over 12 rounds, the automated means were 27:23 in Duos and 27:41 in free-for-all. The lower figure rounds to 25 minutes and the longest 6 / 10 / 10 run to 55.

Values below are minutes and seconds. The first number of a profile is the time spent rolling, the second covers permits and property choices, and the third covers each simultaneous auction, bet or prediction. The middle profile uses 3 / 6 / 8. The table excludes loading, lobby time, pauses and replay viewing. Explore all 480 twelve-round simulations in the [offline timing calculator](../design/pacing.html).

| Rounds | Seats | Matches | Faster bot mean | Mean at 3 / 6 / 8 | Longest at 6 / 10 / 10 | Menu minutes |
|---:|---:|---:|---:|---:|---:|---:|
| 4 | 2 | 18 | 5:34 | 7:05 | 9:20 | 5–10 |
| 4 | 3 | 18 | 6:17 | 8:24 | 11:26 | 5–15 |
| 4 | 4 | 36 | 6:40 | 9:29 | 12:54 | 5–15 |
| 4 | 5 | 18 | 8:02 | 11:19 | 15:33 | 10–20 |
| 4 | 6 | 36 | 8:01 | 11:45 | 16:29 | 10–20 |
| 4 | 7 | 18 | 9:01 | 13:14 | 17:40 | 10–20 |
| 4 | 8 | 36 | 9:13 | 14:00 | 19:01 | 10–20 |
| 8 | 2 | 18 | 10:33 | 13:27 | 17:15 | 10–20 |
| 8 | 3 | 18 | 12:14 | 16:27 | 21:49 | 10–25 |
| 8 | 4 | 36 | 12:58 | 18:39 | 24:53 | 15–25 |
| 8 | 5 | 18 | 15:55 | 22:27 | 30:19 | 15–35 |
| 8 | 6 | 36 | 16:17 | 23:35 | 32:41 | 15–35 |
| 8 | 7 | 18 | 18:01 | 26:28 | 34:55 | 20–35 |
| 8 | 8 | 36 | 18:14 | 27:34 | 37:11 | 20–40 |
| 12 | 2 | 48 | 16:03 | 20:20 | 27:09 | 15–30 |
| 12 | 3 | 48 | 18:46 | 24:55 | 32:54 | 20–35 |
| 12 | 4 | 96 | 20:10 | 28:32 | 39:40 | 20–40 |
| 12 | 5 | 48 | 24:04 | 33:30 | 45:17 | 25–50 |
| 12 | 6 | 96 | 24:15 | 35:15 | 47:31 | 25–50 |
| 12 | 7 | 48 | 26:50 | 39:07 | 51:37 | 25–55 |
| 12 | 8 | 96 | 27:23 | 40:54 | 54:44 | 25–55 |
| 15 | 2 | 18 | 19:45 | 25:06 | 31:11 | 20–35 |
| 15 | 3 | 18 | 23:39 | 31:30 | 40:38 | 25–45 |
| 15 | 4 | 36 | 25:22 | 36:00 | 48:10 | 25–50 |
| 15 | 5 | 18 | 30:37 | 42:44 | 56:07 | 30–60 |
| 15 | 6 | 36 | 30:37 | 44:18 | 59:56 | 30–60 |
| 15 | 7 | 18 | 33:33 | 49:02 | 64:00 | 35–65 |
| 15 | 8 | 36 | 33:57 | 50:59 | 67:31 | 35–70 |

## Repeating this check

Run `python3 tools/planning.py` from the repository root. It checks the 28 ranges in the game config against [540 short and extended matches](presets.csv) and [480 regular matches](season.csv). To regenerate the added presets, run `./tools/godot.sh --headless --path game --script ../tests/season.gd -- 18 0 132059 rounds=4`, then repeat with 8 and 15. Retain only SEASON rows, replace that first field with the number of rounds and combine under one header. Use the same seed for each table size. No human decisions or network delays are included.
