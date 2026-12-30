# Capitalist Party

**Own the block. Rig the game. Take the house cut.**

Buy the hottest buildings in Bullion Bay. When a friend refuses to pay rent, decide whether to play with an outrageous advantage or send a temp and skim the betting pool. Your friend can walk away paying nothing. Losing the fight costs double.

![Bullion Bay title illustration](game/assets/opening.png)

**0.5.2 • Private playtest.** One city, eight executives, three sports with four courses each, nine Learn exercises and twelve Solo challenges. Play alone against bots or with 2–8 people. All chips stay in the match. There are no purchases, accounts, public queues or cash prizes.

[Player guide](design/start.html) · [What changed in the audit](qa/audit.md) · [Test record](qa/README.md) · [Plan a match](design/pacing.html) · [Record a session](design/playtest.html)

## Play

**[Play online in your browser](https://capitalist-party.netlify.app/)**. Choose **Host Online → Open room → Copy invite**. Send the private link to friends. They can join from another network with **Join room → Ready up**. Use a regular tab and keep it open. [Hosting and tests](server/netlify/README.md).

**From a package**, extract the whole folder and open **Capitalist Party**. Leave `server` next to the game if friends will join from a browser. On Windows and Linux keep the matching `.pck` beside the executable. On Linux, check the executable bits on both `Capitalist Party.x86_64` and `server/Party Link` after extraction. These private builds use an ad hoc signature on Mac and an unsigned executable on Windows. You can play without a Steam installation.

**From source**, open [game/project.godot](game/project.godot) in standard Godot 4.8 and press F5. Shell commands below use the repository root. The wrappers look for `GODOT_BIN`, then `godot4`, `godot` and the usual macOS app location. The Node package only provides command shortcuts. There is nothing to install with npm.

```sh
npm run import
npm start
```

### Choose your table

1. **Guided Duel.** Buy to play landlord or pass to challenge Vix. The lesson waits while you read. **Quick Match** goes straight to four rounds with three bots.
2. **Play Local.** Pick 4, 8, 12 or 15 rounds. Choose up to four local seats and assign each a distinct input. Bots fill remaining seats. In **Duos**, use 4, 6 or 8 total players. Choose **Edit teams** to swap two seats. Each row shares a wallet. A regular playtest lasts 12 rounds.
3. **Host Online → Open room.** On a trusted private network choose the right interface using **Network**. For desktop guests use **Copy address** or **Copy invite**. Have them paste it into **Join Room** in the same version. Use **Move players** or **Edit teams** to arrange seats. Use **Rules** to make changes in the lobby.
4. **Invite browsers → Start sharing.** Guests on the same private network scan the QR code or open the copied link, select their seats and choose **Ready up**. The packaged helper runs locally with the desktop host. It needs no account or Node installation. Use [the optional browser service](server/README.md) for a browser organizer or several rooms on a host with Node.js 22+.
5. **Practice.** Learn the two actions for each sport, try a Solo challenge or open a course with friends. The [twelve medals](qa/challenges.md) track personal bests on this device.

Direct native play uses UDP 26142 by default. Direct LAN traffic is unencrypted. The hosted site uses HTTPS and secure WebSockets. Turn on **Streamer mode** before showing the lobby, and share invitations privately. Reconnecting guests have a 40-second reservation after a detected interruption. Return from the same app or refresh the same browser tab. The host must stay in the room. No public relay, port forwarding or host migration is included.


### Controls

**Xbox and iPad.** Pair a Bluetooth controller with the device, then open **Settings → Keys & pads → Test controller**. Move the stick or D-pad and press A and B on the same pad. Choose **Play Local** with A. During setup press **Menu (☰)** on additional pads to join. A single touch player can switch to a pad with Menu. [Native iPad setup](design/ipad.md) · [Controller checks and limits](qa/controllers.md). Browser invites support touch. The browser may block pads over a local HTTP connection.

| Input | Direction | Primary | Secondary |
|---|---|---|---|
| Keyboard 1 | WASD | Space | F |
| Keyboard 2 | Arrow keys | Enter | / |
| Gamepad | Left stick or D-pad | South / A | East / B |
| Mouse | Point | Left click | Right click |
| Touch | Drag or tap a lane | A | B |

Menus support pointer and directional navigation. Pick a side with left or right, size a stake with up or down, then lock with primary or pass with secondary. Active competitors can only back their own side. With three or more seats, a landlord who hired a temp can back either side. The projected wager excludes rent and the house cut. Spectators get an extra prediction during the action with no money at stake. Use 1–4 or 7–0 for reactions. **Players** provides mute, block and private guest reports to the host. The game has no free-text or voice chat.

In the lobby, left and right change your character. Up and down reach the room controls. Use **Controls** there or in the pause menu to rebind keys, replace a controller, switch pointer mode or adjust stick response. Touch and mouse play use one local seat. Turn a phone sideways. Use brackets for deeds, Tab for standings, Esc or Start for the menu and F11 for fullscreen. Settings include captions, reduced motion, vibration, independent audio levels and performance mode. Couch menus pause the action. Online clocks keep running.

**Decision timer.** Each roll, purchase, upgrade, rent decision, landlord choice, bid and bet gets **30 seconds** by default. In **Play Local** or **Host Online**, tap **Timer** next to **Match length** to cycle through 15, 30 or 60 seconds. The host can also use **Rules → Timer → Apply rules** in the lobby. Guests see the same setting. A group that locks in early can move on early. Automatic rolls are optional in **Settings**.

Local games also offer **No limit**. Use **Settings → Accessibility → Decision timer** to set a preference. The 60-second setting gives more time to read the instructions. Contests keep their own clocks. When a local player with No limit creates an online room, the timer starts at 30 seconds.

On desktop, **Save a copy** keeps a manual checkpoint alongside the autosave. Choose **Continue** from the title screen. Online rooms have live reconnects and no save slots.

| Sport | First objective | Another way to win | Primary / secondary | Hazard |
|---|---|---|---|---|
| **Hostile Takeover** | Land hits and knock rivals off the roof. Counter a windup. | Stay in the moving gold ring. | Shove / counter | Swinging safe |
| **Gem Rush** | Reach the gem first. Dig small numbers and grab dynamite. | Collect gold, especially from starred blocks. | Dig / blast | Vault doors |
| **Two-Seater** | Drive farthest. Point in a screen direction. Crews switch jobs halfway. | Pass the most gold gates. | Turbo or fire / pulse | Armored vans |

Every group of three finales covers all three games. A Rent Duel uses a different game from the finales on either side. Even free-for-all groups of at least four can form temporary car crews without combining wallets. A pending rent dispute always puts the opponents in different cars.

## Read the table

- **Build.** The 32 stops comprise 24 lots in eight districts, four civic stops and four event stops. Add up to three floors. Revisit a holding or use a permit on rounds 3, 8 and 13. Completing a district doubles rent. Each player starts with 1,500 chips or each Duo with 2,250.
- **Challenge.** Pay or risk double rent. The owner can hire a temp for a guaranteed fee of at least 22 or compete with a visible perk. A tie costs normal rent. The first dedicated duel comes by round two. Watch **On hold** for challenges queued to give a new landlord a turn. There is at most one dedicated duel per round. Other claims settle by finish position in the finale. A bounty rewards beating the leader.
- **Back a side.** Main bets start at 10 and use at most 25% of the wallet per market, shared across partners. A participant who cannot meet the minimum can opt into a 100-chip loan and owe 120. A spectator in Duos can bet against a partner with a separate 30-chip allowance. At Market Floor the two-player dice roll-off alternates with a three-dice forecast. A pick costs 20, returns 40 if correct and refunds a tied roll-off.
- **Collect.** Winning stakes return first. Losing stakes fund the fee and proportional profits. Tied or one-sided markets refund. [Matched stakes](qa/pools.md) in finales and two-seat duels limit what a side can lose against a smaller ticket. A losing 100 against a winning 30 gets 70 back. The city funds any shortfall in a landlord's guaranteed fee. The rate starts at 10%, adds five percentage points per floor and five for a set, capped at 30%. Finale venues prioritize floors, then occupied lots, rotating ties. Each owned lot gets one share of that venue's fee.
- **Check the books.** Open **Standings → Ledger** for an itemized history by wallet. Select a contest to review stakes, cut, bounties, credits and individual rent claims. The [ledger notes](qa/ledger.md) cover repayment and simultaneous claims.
- **Finish.** Cash plus lot and floor value less outstanding debt determines the winner. No one is eliminated. The opening player rotates. Every table keeps the selected decision time across all rounds.

## Record a playtest

Press **F8**, the top gamepad face button or **Mark** during play. Open **Highlights** at the finish for the last five bookmarks and a standout moment from each sport. The main menu's **Highlight reel** includes recent play and up to eight replays you explicitly keep on that device. Choose **Browse** to jump between clips. **Keep replay** saves the game action and cast locally. Removing a kept play leaves exported video files untouched.

For a shareable video, choose the speed and camera, then **Export AVI** on desktop. Supported browsers offer **Export WebM** or **Export MP4**. Keep the tab visible and download the file when ready. [Browser recording](qa/replays.md) depends on rendering speed. For a steady 30 fps, play and export on desktop. The recordings use game audio and reconstructed public action, without microphones or desktop capture. Browser storage belongs to a particular profile and site address. Export a video before changing devices, clearing site data or moving to a different host.

At the end of a board game the organizer can save a **Match report**. Open [the offline scorecard](design/playtest.html) locally and import its JSON. Each report omits room credentials, addresses, user identities and inputs. Reports, clips and preferences are local. A browser organizer downloads reports explicitly. Use only genuine group sessions to decide the first gate. Do players ask for a rematch unprompted in at least three of five sessions? Was there a memorable moment in every game? Did eight people finish within 45 minutes?

## Build and verify

```sh
npm run typecheck
npm test
npm run test:graphics
npm run test:tracking
npm run test:network
npm run test:table
./tools/export.sh --with-link
npm run test:link
python3 tools/package.py
```

Exports require matching 4.8 templates and a macOS host for the ad hoc signature. The first build with browser invitations also needs Go 1.25+ as described in the [helper instructions](qa/sharing.md). Use `npm run build:models` after editing the procedural model definitions. The packaging tool uses Python 3.9+ and the standard library. It checks versions and stale outputs, assembles platform ZIPs with an illustrated offline guide, notices, scorecard and optional browser server, tests the archives and writes SHA-256 sums under `build/packages`. No command publishes anything. The optional [film script](tools/preview.sh) uses FFmpeg to build an edited gameplay preview from staged game inputs, with optional English subtitles.

[Testing notes](qa/README.md) include platform coverage and limitations. The [timing audit](qa/pacing.md), [permit comparison](qa/holdings.md) and [duel calibration](qa/balance.md) use automated simulations. None measure human replay demand.

| Directory | Contents |
|---|---|
| [game/core](game/core) | Match flow, centralized tunables, integer wallets, predictions, lesson and report |
| [game/arenas](game/arenas) | Authoritative 60 Hz rules for three games |
| [game/network](game/network) | Rooms, private web hub, snapshots, local motion prediction and reactions |
| [game/view](game/view), [game/ui](game/ui), [game/replay](game/replay) | 3D presentation, interface, highlights and desktop movie rendering |
| [tests](tests), [tools](tools) | Simulation, native and browser tests, reproducible exports and measurements |

Read the [handoff and decision log](HANDOFF.md), [art and sound notes](design/asset-notes.md), [40-game design backlog](design/minigame-backlog.md), [competitor update](research/were-all-in.md), [other entrants](research/new-entrants.md), [market comparisons](research/comparables.md) and [networking options](research/tech-options.md). The rest of the content slate and Steam release remain gated on real playtests, founder approval and subsequent market evidence.
