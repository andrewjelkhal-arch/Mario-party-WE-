# Capitalist Party

**Own the block. Rig the game. Take the house cut.**

Buy the hottest buildings in Bullion Bay. When a friend refuses to pay rent, decide whether to play with an outrageous advantage or send a temp and skim the betting pool. Your friend can walk away paying nothing. Losing the fight costs double.

![Bullion Bay title illustration](game/assets/opening.png)

This branch contains the playable **0.4.0 private test build**. It has one 3D board, eight original executives, three different action games, variants for repeat appearances, single-contest practice and a guided Rent Duel. There are no purchases, redeemable chips, accounts or public matchmaking.

## Play

**From a package**, unzip the whole folder and open **Capitalist Party**. Keep the matching data pack next to the executable on Linux and Windows. On Linux, restore the executable bit if the extraction tool removed it. The Mac build is ad hoc signed and the Windows build is unsigned. These are private builds. No Steam installation is required.

**From source**, open [game/project.godot](game/project.godot) in standard Godot 4.8 and press F5. Shell commands below use the repository root. The wrappers look for `GODOT_BIN`, then `godot4`, `godot` and the usual macOS app location. The Node package only provides command shortcuts. There is nothing to install with npm.

```sh
npm run import
npm start
```

1. Try **How to play → Try a guided Rent Duel**. Buy to act as landlord. Pass to challenge Vix. The practice decisions wait for you.
2. Choose **Play Local**, four players, four rounds and one local seat. Bots take the other seats. The 12-round game is the playtest standard. The other options are 4, 8 and 15.
3. For couch play, select up to four local players and assign a distinct input to each. For **Duos**, choose 4, 6 or 8 total players. Each row shares one wallet. Use **Edit teams** to separate friends or put them together.
4. For a private online game, the desktop host selects **Host Online → Open room → Copy invite**. If a **Network** button appears, cycle through local addresses until the invite shows the network your guests can reach. Copy the new invite. Each guest pastes the full invitation into **Join Room**. Keep the same build on every device. The host starts when everyone has arrived. Use **Move players** to change the seat order in free-for-all.
5. For a browser group, open **Browser playtest** in the server folder. For instructions, see [private browser setup](server/README.md). Desktop builds can also join a browser organizer's link.

Direct desktop play requires a trusted LAN or reachable private network on UDP 26142. The optional browser server runs a separate Godot authority on the host machine. Its Node.js 22+ launcher binds to loopback by default. There is no automatic port forwarding, relay, persistent account or host migration. Invitations are private. Use **Streamer mode** before showing the lobby. Reconnect keeps seats for 40 seconds after a detected interruption. Keep the same client open. Closing the host intentionally ends the room.

### Controls

| Input | Direction | Primary | Secondary |
|---|---|---|---|
| Keyboard 1 | WASD | Space | F |
| Keyboard 2 | Arrow keys | Enter | / |
| Gamepad | Left stick or D-pad | South / A | East / B |

Menus support pointer and directional navigation. Pick a side with left or right, size a stake with up or down, then lock with primary or pass with secondary. Active competitors can only back their own side. With three or more seats, a landlord who hired a temp can back either side. The projected wager excludes rent and the house cut. Spectators get an extra prediction during the action with no money at stake. Use 1–4 or 7–0 for reactions. **Players** provides mute, block and private guest reports to the host. The game has no free-text or voice chat.

In the lobby, left and right change your own character. Up and down reach the room controls. Choose **Controls** in the lobby or pause menu to replace a disconnected controller without moving seats. Use the brackets to inspect deeds, Tab for standings, Esc or Start for the menu and F11 for fullscreen. Settings include reduced motion, independent audio levels, announcer captions and performance mode. Couch menus pause the action. Online clocks keep running.

| Game | What wins | Primary / secondary | Repeat hazard |
|---|---|---|---|
| **Hostile Takeover** | Score hits and knock rivals off the roof. Counter the incoming shove. | Shove / counter | A swinging safe crosses the roof |
| **Gem Rush** | Reach the gem first. Dig the lowest-numbered lane and pick up explosives. | Dig / blast | Moving gates require timing or a blast |
| **Two-Seater** | Drive farthest around the circuit. Point in a screen direction. Crews switch jobs automatically halfway. | Turbo or fire / pulse | Oncoming armored vans |

Every group of three finales covers all three games. A Rent Duel uses a different game from the finales on either side. Even free-for-all groups of at least four can form temporary car crews without combining wallets. A pending rent dispute always puts the opponents in different cars.

## Read the table

- **Build.** The 32 stops comprise 24 lots in eight districts, four civic stops and four event stops. Add up to three floors. Revisit a holding or use a permit on rounds 3, 8 and 13. Completing a district doubles rent. Each player starts with 1,500 chips or each Duo with 2,250.
- **Challenge.** Pay or risk double rent. Take the cut for a substitute and at least 22 chips, or play with a visible perk. The first dedicated duel comes by round two. Further challenges in a round settle by the all-player finish order. A bounty rewards beating the leader.
- **Back a side.** Main bets start at 10 and use at most 25% of the wallet per market, shared across partners. A participant who cannot meet the minimum can opt into a 100-chip loan and owe 120. A spectator in Duos can bet against a partner with a separate 30-chip allowance. The three-dice forecast is a separate Market Floor event.
- **Collect.** Winning stakes return first. Losing stakes fund the fee and proportional profits. Unmatched pools refund. The city funds any shortfall in a landlord's guaranteed fee. The rate starts at 10%, adds five percentage points per floor and five for a set, capped at 30%. Finale venues prioritize floors, then occupied lots, rotating ties. Each owned lot gets one share of that venue's fee.
- **Finish.** Cash plus lot and floor value less outstanding debt determines the winner. No one is eliminated. The opening player rotates. At seven or eight seats, ordinary rolls speed up from round two. Permit and spending decisions retain their timers.

## Record a playtest

Press **F8**, the top gamepad face button or **Mark** during play. Open **Highlights** at the finish for the last five bookmarks and a standout moment from each sport. The main menu's **Highlight reel** includes recent play and up to eight replays you explicitly keep on that device. Choose **Browse** to jump between clips. **Keep replay** saves the game action and cast locally. Removing a kept play leaves exported video files untouched.

For a shareable video, choose the speed and camera, then **Export AVI** on desktop. Supported browsers offer **Export WebM** or **Export MP4**. Keep the tab visible and download the file when ready. The recordings use game audio and reconstructed public action, without microphones or desktop capture. Browser storage belongs to a particular profile and site address. Export a video before changing devices, clearing site data or moving to a different host.

At the end of a board game the organizer can save a **Match report**. Open [the offline scorecard](design/playtest.html) locally and import its JSON. Each report omits room credentials, addresses, user identities and inputs. Reports, clips and preferences are local. A browser organizer downloads reports explicitly. Use only genuine group sessions to decide the first gate. Do players ask for a rematch unprompted in at least three of five sessions? Was there a memorable moment in every game? Did eight people finish within 45 minutes?

## Build and verify

```sh
npm run typecheck
npm test
npm run test:graphics
npm run test:network
npm run test:table
./tools/export.sh
python3 tools/package.py
```

Exports require matching 4.8 templates and a macOS host for the ad hoc signature. The packaging tool uses Python 3.9+ and the standard library. It checks versions and stale outputs, assembles platform ZIPs with an illustrated offline guide, notices, scorecard and optional browser server, tests the archives and writes SHA-256 sums under `build/packages`. No command publishes anything. The optional [film script](tools/preview.sh) uses FFmpeg to build an edited gameplay preview from staged game inputs.

[Testing notes](qa/README.md) include platform coverage and limitations. The [timing audit](qa/pacing.md), [permit comparison](qa/holdings.md) and [duel calibration](qa/balance.md) use automated simulations. None measure human replay demand.

| Directory | Contents |
|---|---|
| [game/core](game/core) | Match flow, centralized tunables, integer wallets, predictions, lesson and report |
| [game/arenas](game/arenas) | Authoritative 60 Hz rules for three games |
| [game/network](game/network) | Rooms, private web hub, snapshots, local motion prediction and reactions |
| [game/view](game/view), [game/ui](game/ui), [game/replay](game/replay) | 3D presentation, interface, highlights and desktop movie rendering |
| [tests](tests), [tools](tools) | Simulation, native and browser tests, reproducible exports and measurements |

Read the [handoff and decision log](HANDOFF.md), [art and sound notes](design/asset-notes.md), [40-game design backlog](design/minigame-backlog.md), [competitor update](research/were-all-in.md), [other entrants](research/new-entrants.md), [market comparisons](research/comparables.md) and [networking options](research/tech-options.md). The rest of the content slate and Steam release remain gated on real playtests, founder approval and subsequent market evidence.
