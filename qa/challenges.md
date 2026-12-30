# Solo challenges

Go to **Practice → Solo challenges**. Each of the four courses per sport has a separate target on a fixed layout with Regular bots. All are open from the start. Use the same primary and secondary buttons as in a match. **Pause → Restart challenge** resets the attempt. **All challenges** returns to the previous selection. The group, game settings, party wallets and saves stay separate.

| Challenge | What counts | Bronze | Silver | Gold | Scripted keyboard result |
| --- | --- | ---: | ---: | ---: | ---: |
| Exit package | Knockouts | 2 | 4 | 7 | 8 |
| Return to sender | Reflected shoves | 1 | 4 | 9 | 13 |
| Floor trader | Scoring beats in the gold ring | 18 | 37 | 56 | 63 |
| Perfect attendance | Unbroken ring streak | 4 s | 6.5 s | 10 s | 14 s |
| Rush order | Rows, then time to the gem | 34 | Finish | ≤37 s | 33.917 s |
| Break the bank | Locks blasted | 1 | 3 | 5 | 5 |
| Gold standard | Gold, including the exit bonus | 50 | 68 | 88 | 96 |
| Star employee | Stars mined by hand | 6 | 10 | 14 | 16 |
| Mileage claim | Total laps | 5 | 6.8 | 8.1 | 8.482 |
| No claims bonus | Longest unstunned stretch in laps | 1.9 | 2.55 | 3.5 | 3.736 |
| Toll collector | Gates passed | 9 | 19 | 28 | 31 |
| Double shift | Gates paired with hits | 7 | 11 | 15 | 19 |

The player controls one executive. In **Double shift** a bot partner aims for the first half and drives the second half. The score is the smaller of the crew’s gate and hit totals. A higher score improves a record, even within a medal tier. Rush order rewards reaching the gem over any number of rows, then compares finish times to the millisecond. A run with no input earns nothing, even if a car moves.

The menu shows the highest medal per challenge. Practice files contain three drill counts and twelve high scores shared by everyone using this game profile. No names, invites, dates, videos or party results are included. The app alternates two small files, validates each write and merges the best readable records on startup and before saving. If the browser cannot persist the records or writing fails, the menu explains that progress lasts for the session. A partially completed drill set resumes at its first uncleared move. You can also start over. Finishing all three leaves the set available to replay. Records stay local. These scores are unsuitable for competitive rankings.

## Verification

- `tests/practice_book.gd` tests thresholds, identical repeated frames, interrupted streaks, stale sessions, malformed files, recovery and write failure.
- `tests/trial_paths.gd` tries a simple idle policy and a primary-button hold on every course. All 24 scored below bronze. Running `./tools/godot.sh --headless --path game --script ../tests/trial_paths.gd -- all` also varies the skilled script's input interval. Across 96 schedules, 71 reached gold and every course had a gold finish.
- `tests/challenges.gd` uses the ordinary app input path. It drives 37,570 physics steps with scripted keyboard events, measures all targets on the menus, sets the records above, returns from highlight playback, pauses, retries, resumes partial drills, exercises simulated touch and restores the original two-player setup. The headless and Mac Metal runs passed. `npm test` and `npm run test:graphics` include this pass.

The scripts see the simulation state and react faster than most players. They establish that each medal is attainable with the controls. Use observed first attempts and improvement after three runs to judge human difficulty. In particular, watch whether players can tell a blastable lock from the open lane, count consecutive ring beats and understand how a bot's hits help their crew.
