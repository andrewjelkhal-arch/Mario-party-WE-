# Private test record

The first release gate requires a room of people. No automated check establishes willingness to replay, a clip-worthy moment or a review score. Use [the local scorecard](../design/playtest.html) with five actual group sessions. Count only the first match in each session. Record an unsolicited request before asking for feedback.

## 0.5.2 decision timers

Board choices now start at 30 seconds. The [match-length table](setup.md) and [pacing report](pacing.md) replace earlier timing estimates. A match can exceed the 45-minute playtest target when players use most of their time. At the start of a group test, record the selected timer, round count and whether players turned on Auto roll.

- The headless suite passed 6,126 rule checks, 2,032 deadline checks, 2,641 local no-limit checks and 154 hosted checks. The latency tests made 95,274 clock observations without showing actionable time past the modeled deadline.
- Eight-seat socket tests completed a 12-round free-for-all and a 15-round Duo game. Each rejoined two seats. Separate loss simulations completed at four and eight endpoints. The rendered app test checked 528 controls across 56 menu layouts without label overflow.
- A separate HTTPS preview accepted 60 seconds from touch setup and 15 seconds through Room Rules. A second browser saw the chosen clock. The production site opened at 30. With a 1024 × 768 WebKit touch host and Chromium guest, the roll was accepted after 22 seconds and the next purchase showed 30. Independent reloads restored a guest in the lobby and the organizer on the board. A separate WebKit session started at 30 seconds, changed setup to 15 and retained that preference after a refresh.
- The unsigned project compiled for arm64 iPad devices and the simulator. The browser exercise used touch emulation. A physical iPad and a hardware Xbox controller still need a hands-on check.
- Mac, Windows and Linux packages passed file and version comparisons. The Mac app completed a local Duo match with all three sports, settlement and rematch. The offline calculator matched 70 profiles across Chromium and WebKit, and the extracted guide and audit passed their layout checks.

## 0.5.1 controller and iPad update

[Controller, browser and iPad checks](controllers.md) cover the new input path and the unsigned iPad project. The 0.5.0 results below remain the gameplay baseline.

## 0.5.0 private package

Read [the audit and playtest priorities](audit.md) for the changes and risks. The run below used Godot 4.8, one Apple M5 Mac, local network endpoints and temporary browser profiles on 30 December 2026 UTC. These are scripted exercises. All clients need protocol 20. Older previews have different network rules.

| Area | Observed result |
|---|---|
| Import and models | The type check loaded 108 game scripts. A new graphics build compared all 166 stored meshes with their source arrays. |
| Money and decisions | 87,387 [matched ticket checks](pools.md), 11,816 terms checks and 60,549 auction checks. [The ledger](ledger.md) passed 42,879 checks in a suite including 20 full schedules and 490 archived receipts. |
| Learning and practice | [Guided Duel](../tests/lesson.gd) checked 93 quotes against the live outcome. Scripts earned all 12 golds. All 24 passive runs stayed below bronze. The visible [challenge checks](challenges.md) covered 37,570 steps. |
| Restore and replay | 129 deterministic restores, 1,943 guest copies and 64 incomplete updates. 69 kept cuts compared across 9,074 frames. A separate export test decoded three 720p movies of 235, 218 and 394 frames with sound. |
| Metal UI | 7,758 checks passed across 48,947 input steps and 1,770 rendered states. 153,833 label measurements, zero overflows. The navigation sweep reached 526 controls in 56 layouts. |
| Sightlines | The regular tracking run covered 175,706 marker positions, 103,576 rooftop fighter projections, 49,920 vehicle samples and 4,200 treasure views. The larger [marker comparison](tracking.md) records residual leader-line crossings. |
| [Frame time](renderer-0.5.csv) | In 27 scenes the highest warm p95 was 9.37 ms. [First visits](geometry.md) took longer. The warm measurements exclude the first 60 frames per scene. |
| ENet, four endpoints | Eight Duo seats. 249 checks, eight results and 3,931 simulated packet drops. |
| ENet, eight endpoints | Eight individual seats. 493 checks, eight results and 8,931 simulated packet drops. Guest frame age was 100 ms median and 150 ms p95 in both runs. |
| WebSocket free-for-all | Eight clients agreed on 24 settlements. 12 rounds, 192 positive tickets, five auctions, 35 bids, two rejoined guests, 38,008 bytes at the largest result, 3,787 checks. |
| WebSocket Duos | Eight clients agreed on 30 settlements. 15 rounds, 240 positive tickets, six auctions, 18 bids, two rejoined guests, 40,332 bytes at the largest result, 4,630 checks. |
| [Desktop host and guest browsers](sharing.md) | 47 mixed-room checks. The packaged native host accepted desktop Chromium, touch Chromium and touch WebKit guests. The separate Node launcher passed cancellation, invalid input, loopback, file serving, reload, guest reassignment and a desktop gateway test. |
| [Web presentation](pointer.md) | Both engines passed the HTML shell suite at 13 sizes with five simulated on-screen keyboards. The real exported game passed ten viewport transitions per engine and mid-game rotation in all three sports. |
| [Web recordings](replays.md#recording-quality-in-the-050-browser-build) | Six seekable downloads. The three accelerated Chromium trials yielded 253–254 frames in 8.5 seconds. The slowest software recording had only 52. |
| Distribution | The Mac archive contained 24 files and the Linux and Windows archives contained 19 each. Every file matched the local export and required executable bits. Both Mac binaries contained arm64 and x86_64 slices and passed local signature checks. |
| Offline tools | The extracted guide passed six viewports. Chromium and WebKit exercised duplicate and invalid report handling and all 60 [timing profiles](../design/pacing.html) at seven widths. The fixtures were isolated from the real scorecard. |

The packaged Mac application played a two-seat Duo test through all three sports, settlement and rematch. Its own movie check exported a 27,751,632-byte AVI. The Windows, Linux and Web data packs passed the built-in game exercise using a headless Mac Godot runtime. That checks the packaged game data. It leaves controller drivers, graphics, platform executables, system dialogs and networking on other operating systems to be tested there.

The [edited game preview](../tools/reel.gd) uses real decisions from seed 15484. The two branches check a payment of 76 for double rent and a fee of 31 when rent is waived. The [encoder](../tools/preview.sh) decoded every audio and video frame and extracted the embedded captions for comparison. The 1080p result was 1,326 frames at 30 fps with eight English announcer cues, integrated level −16.4 LUFS and a measured true peak of −1.3 dBTP. This is scripted game footage.

## Historical baseline from 0.4.0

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
| `npm run test:tracking` | Project actor bounds and badge positions, check cars, labels, treasure, dual cameras and replay angles |
| `./tools/export.sh --with-link` | Build Web, verify the optional helper, export matching Mac, Windows and Linux games and compile license notices |
| `npm run test:link` | Compare the local Web files against the host and open a mixed desktop and browser room |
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

To check 0.5.0 after packaging, use `python3 -B tests/bundles.py build/packages`. The [browser host instructions](sharing.md) include the direct native-host tests. For a second check of another target's data with a local editor runtime, run `./tools/godot.sh --headless --main-pack "$PWD/build/Windows/Capitalist Party.pck" -- --verify-local`, substituting the appropriate PCK file.

For the earlier 0.4.0 comparison, all three archives survived extraction. Each matching desktop and Web data pack compared byte-for-byte with its export. A second build with a clean import cache and the fixed main node ID produced identical game data on all four targets. This comparison covers PCK data files, excluding archive metadata and signatures. The universal Mac executable passed ad hoc signature verification on macOS. On Apple silicon the packaged game ran the two-seat local exercise and exported a 254-frame AVI. The other desktop data packs and the Web data pack passed the same game exercise in the local engine without movie export.

Extract the full archive in a new folder. The Mac smoke test exercises a two-seat local game with bots, every action game, a return to the lobby and a separate AVI export by the actual packaged app. The movie check validates the file header and removes only its test file. Use a spare display and a writable user data directory.

```sh
codesign --verify --deep --strict "Capitalist Party.app"
"Capitalist Party.app/Contents/MacOS/Capitalist Party" --audio-driver Dummy -- --verify-local --verify-movie
node server/start.mjs --port 8787
```

Leave the private launcher open for the following tests. From a second terminal at the repository root, with Playwright, Chromium and WebKit available outside the production checkout, run

```sh
./tools/godot.sh --headless --path game --script ../tests/gateway.gd -- http://127.0.0.1:8787
node tests/shell.cjs
node tests/browser.cjs --full
node tests/screen.cjs retina sizes
node tests/screen.cjs webkit retina sizes
node tests/screen.cjs mouse
CAPTURES=/tmp/party-roof node tests/webclip.cjs
CAPTURES=/tmp/party-mine node tests/webclip.cjs --mine
CAPTURES=/tmp/party-ride node tests/webclip.cjs --webkit --ride
node tests/guide.cjs "/path/to/extracted/Start Here.html"
node tests/scorecard.cjs
node tests/scorecard.cjs --webkit
BOTH=1 node tests/pacing.cjs
```

Use separate empty recording folders. On a Mac, also pass `--metal` to each Chromium recording test for accelerated graphics. The playback check seeks a downloaded file in another page and plays it to the end with sound muted. See [recording quality](replays.md) for the observed difference.

The optional [founder's review](../tools/review.py) lives outside the downloads. It needs the extracted guide, timing planner, scorecard and both private films in one directory. The [test](../tests/review.cjs) checked six pairs of policies against the source CSV, seven widths, local links, chapter seeking and English captions in Chromium and WebKit. To reproduce with FFmpeg on the path or `FFMPEG_BIN` set, run

```sh
python3 -B tools/review.py "/path/to/Release"
node tests/review.cjs "/path/to/Release/Audit.html"
```

Run `node tests/launcher.mjs /path/to/extracted/server/start.mjs` on a Mac to check the chooser, cancellation, loopback default and static responses in a separate temporary process. The browser suite uses desktop Chromium with software WebGL. It opens two pages, copies an invitation inside the test, moves a guest, launches the board and rolls. It follows the offline guided duel through buying, the substitute choice and wagering, then exercises real-time input on all three Web games. The isolated scorecard test uses synthetic fixtures and removes them when the temporary browser context closes. The guide test checks six viewport sizes, fonts, images and local links. Neither uploads data. Stop the launcher with Control+C.

### What still needs people or hardware

- Native Mac testing uses Apple silicon. The game data in the Windows, Linux and Web packages is also exercised with the local Godot runtime. Windows and Linux executables still need running on their intended operating systems. Check Intel Macs, lower-end GPUs, physical controllers, re-plugging and simultaneous keyboard rollover on real hardware.
- Run the private service on the intended network before inviting a group. Verify outside-network reachability, the specific guest browser, real packet delays, fairness and reconnects. The project has no public relay or dedicated provider attached.
- Check the three decisions with people. Can a guest explain the landlord perk and who was paid? Can everyone tell which driver and gunner they are? Does anyone ask for another match without prompting? Count stalls, wall-clock time and actual reactions.
- Before public distribution, review original artwork, fonts and audio provenance, get an IP and ratings review, decide signing and hosting, then test the final platform binaries. Private builds do not have a public trust chain.

The [pacing audit](pacing.md), [permit comparison](holdings.md) and [duel calibration](balance.md) include their own inputs, assumptions, commands and limitations.
