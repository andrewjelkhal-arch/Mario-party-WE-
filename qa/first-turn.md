# From the title to the first roll

Quick Match opens a local four-round free-for-all with one human and three bots at the current difficulty. It keeps the automatic save warning, returns focus to Quick Match on cancel and restores the previous couch inputs on exit. Right from the left-hand play menu selects it. Play Local still defaults to 12 rounds and includes the cast and room setup.

In solo setup the initiating device follows the player into the game. A selected seat takes priority. Start on another pad adds it during setup if space is available. After assignment an unseated controller cannot start the lobby. Replacing an unplugged input during setup now fills its slot instead of moving the following player. Input style, Edit controls and seat selection are separate controls.

The game pitch stays below the title even with a save or a pending highlight reel. The die uses the same model as the board and follows a fixed six-face animation. It consumes no match draws. The menu stops redrawing the 3D surface between rolls, shows a static five with reduced motion, and releases the surface when setup opens. [Image readbacks](../tests/rivals.gd) sampled 240 title frames across both quality settings. The measured die stayed inside the clear space between the letters and tagline.

## Decision time

Choose Standard, 2× time or No limit under Local Party or Settings → Accessibility. No limit waits for manual choices, auctions, betting, forecasts and the minigame briefing. The ring shows an infinity sign. A ballot fills as seats answer. Briefings show which primary keys can start the game. A short delay keeps the key that placed a bet from skipping the instructions. Explicit auto-roll still takes simple rolls. Turn on No limit and switch auto-roll off for fully manual rolls.

Bots remain on their normal schedule. No limit does not affect the server, timed spectator predictions during a sport, movement, live minigames, the countdown or results. Switching back or loading an untimed choice into a timed match gives the player a full window. Sessions using extended local decisions are excluded from the 45-minute timing test.

## Reproduction

* `tests/seats.gd` injects real Godot key and button events with a simulated device inventory. Covers nonconsecutive IDs, two keyboards, repeated Start, full rooms, explicit assignments, removal, mouse mode, real first rolls, quick launch and save protection. `tests/app.gd` also checks a loopback controller-only room join, including ownership of the guest seat.
* `tests/untimed.gd` holds 424 choices and briefings for three simulated minutes apiece across six eight-round games, 1, 2 and 4 local seats in both free-for-all and Duos. The mix includes 14 auctions, 96 ordinary bets and 14 forecasts. Every match finished. Also checks normal online expiry, changes during a choice, drills and each practice sport. `tests/saves.gd` checks both restore modes.
* No physical controller or hardware compatibility claim follows from injection. Test Bluetooth, hot-plug, button legends and vibration on target hardware.
