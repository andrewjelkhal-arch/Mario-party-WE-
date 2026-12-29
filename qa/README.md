# Private test record

The first release gate requires a room of people. No automated check establishes willingness to replay, a clip-worthy moment or a review score. Use [the local scorecard](../design/playtest.html) with five actual group sessions. Keep the first match in each session independent of rematches. Record an unsolicited request before asking for feedback.

## Repeat the verification

Run these from the repository root. Use Godot 4.8 with compatible templates. The native scripts work without installing npm dependencies.

| Command | Evidence |
|---|---|
| `npm run typecheck` | Imports and instantiates the gameplay scripts, including UI dependencies |
| `npm test` | Integer accounting, market settlement, loan reversals, tamper checks, gameplay, seat changes, private transport, compressed movement frames, sound cues and complete automated matches |
| `npm run test:graphics` | Exercises actual app menus and input with the visible native renderer and a silent audio driver |
| `npm run test:network` | Real ENet loopback endpoints with delayed and dropped game packets. Tests four devices sharing eight Duo seats, then eight individual devices. |
| `./tools/export.sh` | Mac, Windows, Linux and Web exports plus notices for the engine, its dependencies and both font families |
| `python3 tools/package.py` | Validates Mac signature on macOS, export version and age, archives, hashes and distribution layout |

[Rotation test](../tests/rotation.gd) enumerates all 3,072 possible patterns of rounds with a separate duel across 12 rounds, given one must occur within two rounds. It uses one deterministic shuffle seed per pattern. In an earlier implementation 751 of these schedules omitted a game from the first four **all-player** slots. The current schedule reserves a set of three for the whole table. Each trace had four finales of each type and zero immediate repeats. All 64 possible conflict graphs on four players were checked for the crew race. In 27 cases every possible pairing would put at least one active pair of rent rivals in the same car, so the game assigns solo vehicles.

The loopback test schedules 70 ms each way with up to 35 ms variation, and drops about 8% of eligible packets. Frame age is measured against host simulation time before local presentation. It is different from input-to-display latency. A single physical machine, local sockets and synthetic queuing cannot characterize actual networks.

To inspect performance on a display, run once per profile. These tests draw 60 warm-up frames, then measure 240 frames per scene. The city return timing measures CPU work only, including placement of a cached city after contests. First use, asset import and shader compilation can be slower.

```sh
./tools/godot.sh --path game --disable-vsync --resolution 1280x720 --audio-driver Dummy --script ../tests/performance.gd
./tools/godot.sh --path game --disable-vsync --resolution 1280x720 --audio-driver Dummy --script ../tests/performance.gd -- low
```

### Private package checks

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

The browser suite uses desktop Chromium with software WebGL. It opens two pages, copies an invitation inside the test, moves a guest, launches the board and rolls. It exercises real-time input on all three Web games. The isolated scorecard test uses synthetic fixtures and removes them when the temporary browser context closes. The guide test checks six viewport sizes, fonts, images and local links. Neither uploads data. Stop the launcher with Control+C.

### What still needs people or hardware

- Native Mac testing uses Apple silicon. The game data in the Windows, Linux and Web packages is also exercised with the local Godot runtime. Windows and Linux executables still need running on their intended operating systems. Check Intel Macs, lower-end GPUs, physical controllers, re-plugging and simultaneous keyboard rollover on real hardware.
- Run the private service on the intended network before inviting a group. Verify outside-network reachability, the specific guest browser, real packet delays, fairness and reconnects. The project has no public relay or dedicated provider attached.
- Check the three decisions with people. Can a guest explain the landlord perk and who was paid? Can everyone tell which driver and gunner they are? Does anyone ask for another match without prompting? Count stalls, wall-clock time and actual reactions.
- Before public distribution, review original artwork, fonts and audio provenance, get an IP and ratings review, decide signing and hosting, then test the final platform binaries. Private builds do not have a public trust chain.

The [pacing audit](pacing.md), [permit comparison](holdings.md) and [duel calibration](balance.md) include their own inputs, assumptions, commands and limitations.
