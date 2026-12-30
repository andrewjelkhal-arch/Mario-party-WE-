# Capitalist Party 0.5.0 audit

**Timing update in 0.5.2.** The original results here used shorter clocks. See the [updated timing study](pacing.md) for the new 30-second default.

**Decision for the next playtest.** Put the private build in front of groups now. A player has a better chance of making the landlord decision, the size of a ticket matters, and the same sport can ask players to win a different way. The highest remaining risk is losing the thread of a rent dispute while another player gets the spotlight. Watch the tenant when the claim comes due.

Start with [the guide](../design/start.html), [match planning](../design/pacing.html) and [the scorecard](../design/playtest.html). [Verification](README.md) records the hardware and commands. Counts below come from scripted play or rendered frames on one Mac. A “player” in a simulation means a seat with that policy. No requests for a rematch or positive reviews have been inferred.

## The board and the money

| Problem | Change | How to judge it |
|---|---|---|
| A player could go an entire game without a deed. Even owners could miss the big choice. | Permits can offer vacant land near likely visitors. A repeat host can wait for a first-time host. Pending terms stay visible. | [The permit comparison](holdings.md) went from 17 to 0 games with a propertyless finish in 48 eight-seat free-for-alls. [The larger study](landlords.md) still had 320 of 3,600 seats miss the choice, down from 761. In Duos, 430 fell to 200. |
| The old order put an early permit in the same position in the opening draw. | Draw without replacement, pair first and last starts and preserve order across a save or return. | See [first-turn positions](turn-draw.md) and [the seat comparison](seating.md). Check if later arrivals still have useful choices. |
| Passing on a deed ended the decision for everyone. | Eligible passes open a short sealed auction. Lower cash, ties and abstention have explicit outcomes. | Watch who bids, what they thought the reserve meant and whether they understand a tied result. |
| An unmatched increase in a bet could add risk without any upside. | Finales and two-seat duels match stakes. Spectators keep a true pooled market. Credit and revised orders require a new confirmation. | Against three bot teams, the [test team pairing one scripted seat with a bot](pools.md) went from 33.2% wins to 25.8%. That test cannot predict real skill gaps. |
| A single result could mix rent, interest, a bet and a fee. A cash shortage could favor the first creditor. | Divide limited payments proportionally, keep per-claim receipts and record a per-wallet ledger. Dice roll-offs and forecasts also show returns separately from profit. | Ask players to explain a cash change before opening [the ledger](ledger.md). Keep the failed explanation as a usability finding. |
| Eight seats could produce a long chain of separate contests. | One featured duel per round at most, followed by a finale that resolves additional claims. Shorter repeated transitions, fewer idle rolls and 4× solo spectating. | Across [192 eight-seat stress matches](pacing.md), worst simulated play was 44m 02s in free-for-all and 43m 19s in Duos. Lobby, loading, interruptions and replays are extra. The 45-minute target needs a group on a real clock. |

A hold helps the next new landlord, but the earlier tenant has to remember the claim. In one eight-seat comparison, 2,171 of 5,094 dedicated duels waited an average of 3.71 board turns. [Mixed groups](mixed.md) also show why a four-round introduction should be scored separately from a full table. A human can still choose to pay rent, skip an offer or decline a wager.

## Can people read the action and make a play?

* **Hostile Takeover.** Resolve simultaneous blows together, signal charged hits and gusts, and show the owner's parachute and return wave. A second objective rewards time inside a moving ring. The crane can cut across either goal.
* **Gem Rush.** The view down the lane, the countdown for the next row and the pick swing are synchronized. Choose the shortest route, conserve a blast for a blocked gate or hunt starred ore under the gold rules.
* **Two-Seater.** Directional input aims on screen. Retain a partner's held input between packets, introduce roles before the swap and keep seat markers readable during traffic. Distance and gate count produce different routes.
* **Fairness.** Test the same course twice with the perk changed. Across the [equally weighted courses](balance.md), the landlord won 48.4% of 18,000 standard trials and 66.1% with the perk. The perk is intentionally strong. Record whether the challenger feels able to respond.
* **Getting started.** Quick Match gets to a roll. Guided Duel waits for every spending decision and uses a live quote. The [nine exercises](drills.md) and [twelve medal challenges](challenges.md) are optional. A course preview shows the actual upcoming game. [Course ordering](rotation.md) varies the goal before repeating a familiar setup.

## Playing together and keeping the moment

| Area | What was repaired or added | Evidence |
|---|---|---|
| Couch and online seats | Reassignment, remapping, a bot taking over for a missing guest, roster checks before restoring control, room rules without a new code, a local browser guest link and QR. | [Return](return.md), [sharing](sharing.md) and [guest motion](motion.md) |
| Input | Tap and drag controls, direct lane selection, held-action release on rotation, keyboard-safe invitation field, larger board choices and permit targets. | [Touch and pointer checks](pointer.md) |
| Visibility | Rebuilt cast poses, landmark silhouettes, shots of each arena, filtered portraits and map cutaways. Fewer ambiguous lines between labels and actors. | [Cast](cast.md) and [tracking](tracking.md). At four local seats, line crossings behind a badge fell from 26,783 to 152 in 526,746 placements. Some lines can still cross in a crowd. |
| Sound and replay | Calibrated voice levels, timed captions, separate volume controls, adjustable vibration, marker scrub, angle selection, eight kept plays and seekable exports. | [Dialogue](dialogue.md) and [replay checks](replays.md) |
| Startup and return | Prebuild 166 meshes, reuse the city, show download progress, keep separate automatic and manual desktop checkpoints. | [Geometry, frame time and cold start](geometry.md), [checkpoint tests](../tests/saves.gd) |
| Group evidence | Organizer reports, separate simulated and human attendance, duplicate handling, an offline observer sheet and printable blank form. | [Observation criteria](observation.md) |

## What would change the release decision?

1. Collect the first five eligible group sessions, including at least one 12-round table of eight actual people. Leave the rematch prompt to the players. Record the first spontaneous request in their own words.
2. Mark a moment people react to in each match. A bookmark generated by the software is insufficient. Ask the tenant who paid whom, and ask both racing partners which role they had after the switch.
3. Use the [scorecard](../design/playtest.html). The gate needs spontaneous repeat interest in at least three of five, a moment in every match and an eight-person game within 45 minutes. If it falls short, change the core experience before committing to more games.
4. Before a public build, verify native Windows, Linux, Intel Mac, controllers, physical phones and the intended network. Review art rights, accessibility, age ratings, distribution signing and hosting. No Steam publication, public server, paid service or distribution approval is implied by these checks.
