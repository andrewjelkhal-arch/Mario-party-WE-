# Xbox-style controls and iPad • 0.5.1

Tested on Apple silicon with Godot 4.8. Read the [player setup](../design/ipad.md) for pairing and installation. The game uses standard controller mappings. No Bluetooth hardware, pairing, rumble, real iPad frame rate or Apple account was tested.

| Test | Observed result |
|---|---|
| Headless input and seats | Input suite, 234 seat checks, 121 guest input checks and 60 additional touch and controller checks passed. The 60 checks also passed on Metal. |
| Native rendering | 7,761 UI checks passed over 1,770 rendered states. The packaged Mac app completed a two-seat Duos match, all three sports, settlement, rematch and a replay export. |
| Browser | Chromium and WebKit passed the startup and fallback checks at 13 sizes each. The exported WebAssembly game received simulated Gamepad API input on a touch viewport. Screenshot assertions checked connection, independent players, stick, D-pad, A, B and disconnect. A WebKit guest joined a packaged Mac host and played a rematch. |
| Xcode | Unsigned arm64 device and simulator builds passed in Debug and Release. Checked the two distinct pack files, iPad device family, controller metadata and local network usage prompt. Both use minimum OS 16. The device specifies A12 or newer. |
| iPad simulator | An iPad Pro 11-inch simulator completed a four-round Duos match and returned to the lobby. A separate test used Apple's virtual controller to steer and press buttons. Live gameplay registered a rooftop shove, a mine lane change and dig, and vehicle turbo. |
| Packaging | Verified Mac, Windows and Linux archive contents and modes, Mac signatures, and iPad ZIP integrity. The offline guide, iPad instructions and audit fit 320–1440 pixel layouts in Chromium and WebKit. |

The simulator exposed a generic controller before the virtual controller connected. The active device was selected from its input. Connection alone never passes the player check. The production Xcode project has no test plugin. Xcode on this test Mac warned that its local device support components were older than the IDE. The generic builds worked. Physical installation may require completing Xcode component setup first.

## Reproduce

Run `npm run typecheck`, `npm test` and `npm run test:graphics`. After a browser export, use `node tests/shell.cjs` and `node tests/gamepad.cjs` with Playwright and its local Chromium and WebKit installations. The latter serves the game only on loopback. See the [native simulator test procedure](../design/ipad.md#rebuild-from-the-repository). Run `python3 -B tools/ipad_package.py` after the verified project and desktop notices are built.

For hardware acceptance, pair a supported Xbox controller, open the in-game tester, play each sport, unplug or disconnect during a local turn, and reclaim the same seat. Repeat with two controllers. Check actual latency, battery loss, vibration when enabled and local network play with a second device. Keep these results separate from simulated inputs.
