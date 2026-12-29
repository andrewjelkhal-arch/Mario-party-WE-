# Private test record

The first release gate requires a room of people. No automated check establishes willingness to replay, a clip-worthy moment or a review score. Use [the local scorecard](../design/playtest.html) with five actual group sessions. Count only the first match in each session. Record an unsolicited request before asking for feedback.

## Measured in 0.4.0

The checks below ran on 29 December 2026. These are scripted results, all on one Apple M5 Mac.

| Test | Result |
|---|---|
| Core and transport | The type check loaded 45 scripts. The automated suite passed 4,799 base checks, 60 ENet checks and 38 WebSocket checks, 3,600 decoded real-time samples and 139 announcer checks. |
| Visible Metal app | 4,747 assertions passed across 33,513 scripted input steps and 1,054 rendered states. Includes controller replacement, both landlord choices, the challenge, two local players in Duos, all three practice games, repeat hazards, rematches and replay. |
| [Duel portraits](../tests/rivals.gd) | 672 sampled renders, zero frames outside the allowed portrait bounds. Each of 56 ordered rivals was measured with and without a substitute at three times in both graphics modes. |
| ENet, four endpoints | Eight Duo seats. 225 checks passed, seven contest results and 3,706 dropped packets. Largest real-time update was 644 bytes. |
| ENet, eight endpoints | Eight individual seats. 493 checks passed, eight contest results and 9,482 dropped packets. Largest real-time update was 647 bytes. |
| WebSocket free-for-all | In a 12-round simulation all eight clients agreed on 24 settlements, covering 192 positive tickets. 1,884 checks passed. |
| WebSocket Duos | The 15-round simulation covered 30 settlements and 240 positive tickets. 2,363 checks passed. |
| Guest frame age | 100 ms median and 150 ms p95 at each guest in both runs. This includes induced delay and variation. |

[Full-table test](../tests/fulltable.gd) runs a private authority and eight single-seat clients. Each uses a real loopback socket. The organizer disconnects with an open ticket, then a guest drops during live action. Both rejoin. We check the wallets, property, awards, rent, betting, winner, organizer-only report, lobby reset, start of a second match and explicit notice to all seven guests when the organizer leaves. Counts here describe one run. Scheduling and arrival times can change how many tickets match. These accelerated matches use simulated clocks and scripted choices. They never write a scorecard file.

[Renderer samples](renderer.csv) cover nine scenes per run. Each run included the daytime and nighttime city, both rooftop variants, one, two and four mine cameras and solo and shared vehicles. The quality run at 1920×1080 averaged 119.6–120.0 FPS per scene. At 1280×720, both quality and performance runs averaged 119.7–120.1 FPS per scene. Warm p95 frame time was at most 9.38 ms across these runs. There is little evidence here about the upper frame rate limit. Frames clustered near the 120 Hz display cadence. At 1080p, returning a cached board to play cost a median of 2.98 ms of CPU time across nine returns, with a maximum of 5.25 ms. This excludes GPU presentation.

The test harness steps a fixed 1/60 second per rendered frame to compare identical events. Actual gameplay uses a 60 Hz physics clock independent of rendering. These short measurements used Metal and silent audio after a warm-up. Test again on other machines and browsers.

## Repeat the verification

Run these from the repository root. Use Godot 4.8 with compatible templates. The native scripts work without installing npm dependencies.

| Command | Evidence |
|---|---|
| `npm run typecheck` | Imports and instantiates the gameplay scripts, including UI dependencies |
| `npm test` | Integer accounting, market settlement, loan reversals, tamper checks, gameplay, seat changes, private transport, compressed movement frames, sound cues and complete automated matches |
| `npm run test:graphics` | Exercises actual app menus and input with the visible native renderer and a silent audio driver |
| `npm run test:network` | Real ENet loopback endpoints with delayed and dropped game packets. Tests four devices sharing eight Duo seats, then eight individual devices. |
| `npm run test:table` | Full 12- and 15-round games over eight WebSockets with forced disconnects and payout comparisons |
| `./tools/export.sh` | Mac, Windows, Linux and Web exports plus notices for the engine, its dependencies and both font families |
| `python3 tools/package.py` | Validates Mac signature on macOS, export version and age, archives, hashes and distribution layout |

[Rotation test](../tests/rotation.gd) enumerates all 3,072 possible patterns of rounds with a separate duel across 12 rounds, given one must occur within two rounds. It uses one deterministic shuffle seed per pattern. In an earlier implementation 751 of these schedules omitted a game from the first four **all-player** slots. The current schedule reserves a set of three for the whole table. Each trace had four finales of each type and zero immediate repeats. All 64 possible conflict graphs on four players were checked for the crew race. In 27 cases every possible pairing would put at least one active pair of rent rivals in the same car, so the game assigns solo vehicles.

The loopback test schedules 70 ms each way with up to 35 ms variation, and drops about 8% of eligible packets. Frame age is measured against host simulation time before local presentation. It is different from input-to-display latency. A single physical machine, local sockets and synthetic queuing cannot characterize actual networks.

To inspect performance on a display, run once per profile. These tests draw 60 warm-up frames, then measure 240 frames per scene. The city return timing measures CPU work only, including placement of a cached city after contests. First use, asset import and shader compilation can be slower.

```sh
./tools/godot.sh --path game --disable-vsync --resolution 1280x720 --audio-driver Dummy --script ../tests/performance.gd
./tools/godot.sh --path game --disable-vsync --resolution 1280x720 --audio-driver Dummy --script ../tests/performance.gd -- low
./tools/godot.sh --path game --disable-vsync --resolution 1920x1080 --audio-driver Dummy --script ../tests/performance.gd
```

### Private package checks

All three 0.4.0 archives survived extraction. Each matching desktop and Web data pack compared byte-for-byte with its export. A second build with a clean import cache and the fixed main node ID produced identical game data on all four targets. This comparison covers PCK data files, excluding archive metadata and signatures. The universal Mac executable passed ad hoc signature verification on macOS. On Apple silicon the packaged game ran the two-seat local exercise and exported a 254-frame AVI. The other desktop data packs and the Web data pack passed the same game exercise in the local engine without movie export.

Extract the full archive in a new folder. The Mac smoke test exercises a two-seat local game with bots, every action game, a return to the lobby and a separate AVI export by the actual packaged app. The movie check validates the file header and removes only its test file. Use a spare display and a writable user data directory.

```sh
codesign --verify --deep --strict "Capitalist Party.app"
"Capitalist Party.app/Contents/MacOS/Capitalist Party" --audio-driver Dummy -- --verify-local --verify-movie
node server/start.mjs --port 8787
```

Leave the private launcher open for the following tests. From a second terminal at the repository root, with Playwright and Chromium available outside the production checkout, run

```sh
./tools/godot.sh --headless --path game --script ../tests/gateway.gd -- http://127.0.0.1:8787
node tests/browser.cjs --full
node tests/guide.cjs "/path/to/extracted/Start Here.html"
node tests/scorecard.cjs
```

The Mac launcher on loopback, two browser pages, a desktop client using the browser service, the WebGL guided lesson, each online practice game and the two offline HTML pages passed the checks below.

Run `node tests/launcher.mjs /path/to/extracted/server/start.mjs` on a Mac to check the chooser, cancellation, loopback default and static responses in a separate temporary process. The browser suite uses desktop Chromium with software WebGL. It opens two pages, copies an invitation inside the test, moves a guest, launches the board and rolls. It follows the offline guided duel through buying, the substitute choice and wagering, then exercises real-time input on all three Web games. The isolated scorecard test uses synthetic fixtures and removes them when the temporary browser context closes. The guide test checks six viewport sizes, fonts, images and local links. Neither uploads data. Stop the launcher with Control+C.

### What still needs people or hardware

- Native Mac testing uses Apple silicon. The game data in the Windows, Linux and Web packages is also exercised with the local Godot runtime. Windows and Linux executables still need running on their intended operating systems. Check Intel Macs, lower-end GPUs, physical controllers, re-plugging and simultaneous keyboard rollover on real hardware.
- Run the private service on the intended network before inviting a group. Verify outside-network reachability, the specific guest browser, real packet delays, fairness and reconnects. The project has no public relay or dedicated provider attached.
- Check the three decisions with people. Can a guest explain the landlord perk and who was paid? Can everyone tell which driver and gunner they are? Does anyone ask for another match without prompting? Count stalls, wall-clock time and actual reactions.
- Before public distribution, review original artwork, fonts and audio provenance, get an IP and ratings review, decide signing and hosting, then test the final platform binaries. Private builds do not have a public trust chain.

The [pacing audit](pacing.md), [permit comparison](holdings.md) and [duel calibration](balance.md) include their own inputs, assumptions, commands and limitations.
