# Returning to a live table

Guests must use matching builds. Protocol 20 records a deadline for each [held challenge](landlords.md) and checks the landlord queue during a reconnect. The dice roll-off includes all four dice and both totals. It carries matched betting terms, watching landlords, transaction history, rent claims, held challenges and co-owner handoffs. It keeps the progress check added in protocol 13 on direct connections and the private browser service. This number is independent of the local checkpoint format.

## What changes for a player

- When a guest returns, keep the last intact table until the new assignment and roster agree. Ownership of a seat on a device follows the slot order, even across a missed rematch. Ignore incoming controls for that guest until the assignment is ready.
- Verify the board and its receipts before replacing a guest view. A public snapshot contains the state used to draw the game. It never needs the host’s sealed offers, future event order, credentials or random generator state. A local resume also checks its private fields.
- Confirm the course and roster, prize and fee recipients, standings, ticket split, wallet history lengths and final winner. A practice result has no money. Recompute the last receipt in a separate book, never by paying the original balances a second time.
- Every 90 physics steps the connection reports its match, roster revision, phase number and response count. A lagging device can get the missing state even after the final scoreboard. The host allows 20 steps for a normal in-flight message and limits a correction to once every 90 steps per connection. A roster refresh or scoreboard is addressed only to the affected device. Only the organizer gets the end report.
- Full state and transient motion travel separately. A late correction in the same phase can restore tickets without rewinding a newer animation. A regular update that already agrees with the host has no additional state payload. The checks do not replace a trusted host or protect a player who shares their personal return credential.

## Evidence

[Guest snapshot tests](../tests/snapshots.gd) use 10 four-round matches covering two to eight seats and 24 practice sessions covering all 12 courses, solo and Duo. Through the actual Godot serializer, 1,943 full updates reproduced the authority. Sixty-four incomplete or inconsistent updates left the last good guest view intact. Additional cases check a change from two seats to eight after a missed rematch, partial lobby updates, recovery after a missed wager, a quiet healthy connection, duplicate refresh suppression, a missed final and a missed lobby reset.

[Private service test](../tests/hosted.gd) deliberately discards one guest’s first finish message. That guest receives the same final state as the host with no replay of the preceding game. The organizer retains the only copy of the report sent by the service. [Local save tests](../tests/saves.gd) compare 129 deterministic restores with uninterrupted sessions, including escrow and auctions.

[Full table tests](../tests/fulltable.gd) use a separate socket per player. The report counts special objectives in both duels and finales. The test compares the course sequence for each sport and format with the organizer’s report. Both the 12-round free-for-all and the 15-round Duo run recovered an interrupted wager and later restored the entire [wallet ledger](ledger.md), including the original opening receipt.

These checks are repeatable on one machine with `npm test`, `npm run test:network` and `npm run test:table`. They cover local sockets and deliberately delayed or omitted updates. Actual distance, wireless conditions and mobile background suspension still need field tests.

## Time to submit an online choice

The 20 Hz motion path used to sample every third tick, then require every fifteenth tick before sending a board time. Two of the three starting offsets never lined up. The 4 Hz clock now runs on its own schedule. A guest's timer ring, bar and last three taps also allow for a full round trip, up to 750 ms. The server's clock reaches the guest after a delay, then the guest's button needs to travel back. A smaller new ping cannot count the final second twice. Submissions still go through at zero on the estimated clock. The server alone accepts or closes a decision.

[Deadline tests](../tests/deadline.gd) use the first six-second decision at all three starting offsets, six fixed one-way delays of 0–15 ticks and client stalls of 0, 30 or 60 ticks. Over 17,514 readings the previous display still showed time 306 times after the last effective send opportunity. A second after a stall began, a missed synchronization could leave it up to 1.5 seconds ahead of the effective deadline. The same schedule after the fix had zero late readings and no increases. A separate sequence checks gaps, out-of-order motion, changing ping, crossed automatic rolls, late purchases, fresh windows and unchanged balances. The deterministic delays do not model all real network jitter.

[Sending tests](../tests/sending.gd) hold the server reply across rendered decisions for a permit, listing, purchase, rig, upgrade, challenge and roll. Each input stays locked to the original action. The ring stays visible but the pressure sound stops for that seat. A matching rejection enables retry while a stale reply has no effect. A plain roll that arrives after the same automatic roll doesn't trigger an error toast.
