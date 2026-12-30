# Touch and mouse play

Choose **Play with** during setup or open **Controls** from a room or the pause menu. Click the row to cycle through **Keys & pads**, **Mouse** and **Touch**. A touch-first browser starts with the on-screen controls. The first screen tap also detects them on a hybrid device. A manual choice takes precedence. The assigned keyboard or pad remains usable.

Pointer play uses one local seat. A second person on the same screen switches the group back to dedicated inputs. Different screens can use different inputs in the same room.

| Game | Touch in landscape | Mouse |
| --- | --- | --- |
| Hostile Takeover | Drag the left stick or start a drag on the left half. A shoves. B counters. | Point away from your character to move. Point close to stop. Left click shoves and right click counters. |
| Gem Rush | Tap a lane, slide across the three buttons or tap a visible rock. Hold A to dig and tap B for dynamite. | Point at a rock. Hold left to dig and press right to blast. |
| Two-Seater | Steer or aim with the left stick. A changes from turbo to fire with your job. B pulses. | Point to steer or aim. Left click for turbo or fire. Right click to pulse. |

The dig toggle in Accessibility works with either input. Press **Mark** during play to bookmark a moment. Open the pause menu to switch inputs. Online clocks keep moving. A gameplay notice may briefly replace the Mark button.

During a permit roll, tap an offered lot or its + flag to preview the price, the effect on rent and your remaining cash. Tap the selected price again for the full deed. Tap the deed to close it. Buy or add the floor with the separate confirmation. Rolling skips the offer. The portfolio in Standings can show all 24 deeds across pages.

## What gets checked

- `npm test` runs [843 pointer checks](../tests/surface.gd) against live game scenes and input routing. Coverage includes all stick angles, a three-finger gesture, release and cancel, countdown into play, phase changes, pause, resize, changing seats in the car, tap-to-dig and picking a lane on a moving camera. Only adjustment and navigation targets gain extra space for a near miss. A visible control always has priority. Confirmations keep their visible boundaries.
- [Browser test](../tests/screen.cjs) uses the exported game and a running local party server. Use a separate Playwright installation. Set `PARTY_ORIGIN` to the loopback URL from the launcher and `CAPTURES` to an optional empty screenshot folder. Each test opens a private online room, enters practice, issues actions, marks a highlight and reloads into the live game. The tests use private disposable profiles. No debug API is included in the game.

```sh
node tests/shell.cjs
node tests/screen.cjs retina sizes
node tests/screen.cjs mouse
node tests/screen.cjs webkit retina sizes
```

Chromium simulates contacts and checks the two pressed button colors in the rendered frame and their release on rotation. WebKit exercises single taps and rotation. Mouse runs use real browser mouse events. The tests check live packets and reconnection. They cannot measure how the controls feel in the hand. Try a physical phone or tablet before promising mobile support, especially for small text, browser bars, audio unlock, device heat and GPU limits. The preferred playtest platform is still a computer.

## Implementation notes

[Godot screen touches](https://docs.godotengine.org/en/stable/classes/class_inputeventscreentouch.html) and [drags](https://docs.godotengine.org/en/stable/classes/class_inputeventscreendrag.html) share contact indices and use the viewport coordinate system. The game [disables mouse emulation](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-input-devices-pointing-emulate-mouse-from-touch) and routes one UI tap at a time. Each steering and action finger has a separate owner. The shell uses [touch point availability](https://developer.mozilla.org/en-US/docs/Web/API/Navigator/maxTouchPoints) and the primary pointer as starting hints. The [web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) still needs WebAssembly and WebGL 2.

## From invitation to board

A complete, masked link on a single touch device opens the illustrated invitation. **Join room** connects. **Edit setup** keeps the key masked while you change seats, controls or the address. **Back** clears it. On a keyboard the full setup screen opens immediately.

At 844 × 390 in landscape the original city choices were about 25 screen pixels high. They now have 39 pixels, the permit arrows have 36 and wager controls have 41–42. We pan and scale the 3D camera to give the choice more room. The local inspector tests the last visible price rectangles first, then the tile polygons. An early probe missed lower label corners even when the center worked.

[Permit map](../tests/permit_map.gd) runs 197,724 checks. It inspects 3,072 flag positions across 32 camera stops, all 24 lots, purchase and upgrade offers and two control layouts. Each flag must stay in bounds, point to its price and leave all prices uncovered. The input checks include changing the selected property without spending any money.

[Touch layout](../tests/touch_layout.gd) runs 16,015 checks, including 1,024 camera updates across all 32 positions, all four price corners, screen-pixel rounding, lobby privacy, auction and forecast selection and actual press and release through the game. A repeated tap at the same position used to take a loan in all four combinations of mouse or touch with or without an intervening frame. All four now leave the wallet untouched. Confirmation moves and requires its own action. Controller or keyboard players use a second distinct press. Adjusting the wager revokes the approval.

On a single-seat device, select a sealed bid directly or use left and right for individual increments. Up and down move between presets. They consist of the reserve, appraised value rounded down to a valid increment, and the limit. The game removes duplicates and unaffordable prices. Only **Seal bid** submits an amount. [Auction tests](../tests/auction.gd) exercise these edits across every deed and every whole-chip cash balance from the reserve through one increment above the highest bid. They also cover shared wallets, tie order and secrecy before the reveal. Local players sharing the same screen can see each other's draft offers.

## Watching a duel

When one person watches a local duel, the first action or **Fast forward 4×** runs up to four fixed game ticks per frame. A hired temp counts as a spectator opportunity for its landlord. Pending free predictions and the reveal of a prediction you made run at normal speed. The speed choice resets on pause and on any change of phase. Networked matches, shared screens, the tutorial, practice games, live competitors, betting and the result timer cannot use this shortcut. A report marks the accelerated session. Each solo prediction portrait is a 244 by 96 button at the internal 1600 by 900 resolution.

[The spectator test](../tests/watch.gd) plays both roles on every course at normal and accelerated speed. Each run lets one call time out and answers the next after five ticks. Across the 24 paired cases, the displayed frame count fell from 43,720 to 19,211. At 60 Hz that saves about 17 seconds per duel in this sample. The final simulation, accounts, receipts, next random state, tick count and automatically chosen replay frames were identical. The test compared 8,592 replay frames across both speeds. It includes injected gamepad, keyboard and touch events. Actual controllers and touch hardware need a device check.

## Rotation, downloads and text input

Landscape is the intended phone layout. Upright devices show a diagram and rotation-lock help in the two margins. Neither covers the live canvas. On one Chromium run a phone that rotated from 844 × 390 back to 390 × 844 kept rendering 1,688 × 3,654 pixels at a device scale of 2. The browser silently scaled the page down. Limiting canvas dimensions in CSS brings it back to 780 × 1,688 pixels. The `sizes` option checks the internal buffer, layout, zoom and artwork bounds over ten transitions. Each game also rotates mid-play. Chromium tests releasing a held action on rotation. WebKit uses single taps.

[HTML overlay checks](../tests/shell.cjs) simulate download progress, a failed transfer and missing engine features. They also inspect the invite dialog and movie progress independently. Download and replay must update different meters. We check 13 phone, tablet and desktop sizes plus five simulated soft keyboards that leave between 80 and 362 vertical pixels. Verify actual Safari and Android browser bars, cutouts, keyboards and two-thumb control reach by hand before publishing.
