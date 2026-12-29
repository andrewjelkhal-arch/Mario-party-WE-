# Returning to a live table

Guests must use matching builds. Protocol 14 carries transaction history and rent claims. It keeps the progress check added in protocol 13 on direct connections and the private browser service. This number is independent of the local checkpoint format.

## What changes for a player

- When a guest returns, keep the last intact table until the new assignment and roster agree. Ownership of a seat on a device follows the slot order, even across a missed rematch. Ignore incoming controls for that guest until the assignment is ready.
- Verify the board and its receipts before replacing a guest view. A public snapshot contains the state used to draw the game. It never needs the host’s sealed offers, future event order, credentials or random generator state. A local resume also checks its private fields.
- Confirm the course and roster, prize and fee recipients, standings, ticket split, wallet history lengths and final winner. A practice result has no money. Recompute the last receipt in a separate book, never by paying the original balances a second time.
- Every 90 physics steps the connection reports its match, roster revision, phase number and response count. A lagging device can get the missing state even after the final scoreboard. The host allows 20 steps for a normal in-flight message and limits a correction to once every 90 steps per connection. A roster refresh or scoreboard is addressed only to the affected device. Only the organizer gets the end report.
- Full state and transient motion travel separately. A late correction in the same phase can restore tickets without rewinding a newer animation. A regular update that already agrees with the host has no additional state payload. The checks do not replace a trusted host or protect a player who shares their personal return credential.

## Evidence

[Guest snapshot tests](../tests/snapshots.gd) use 10 four-round matches covering two to eight seats and 24 practice sessions covering all 12 courses, solo and Duo. Through the actual Godot serializer, 1,925 full updates reproduced the authority. Fifty-four incomplete or inconsistent updates left the last good guest view intact. Additional cases check a change from two seats to eight after a missed rematch, partial lobby updates, recovery after a missed wager, a quiet healthy connection, duplicate refresh suppression, a missed final and a missed lobby reset.

[Private service test](../tests/hosted.gd) deliberately discards one guest’s first finish message. That guest receives the same final state as the host with no replay of the preceding game. The organizer retains the only copy of the report sent by the service. [Local save tests](../tests/saves.gd) compare 130 deterministic restores with uninterrupted sessions, including escrow and auctions.

[Full table tests](../tests/fulltable.gd) use a separate socket per player. The report counts special objectives in both duels and finales. The test compares the course sequence for each sport and format with the organizer’s report. Both the 12-round free-for-all and the 15-round Duo run recovered an interrupted wager and later restored the entire [wallet ledger](ledger.md), including the original opening receipt.

These checks are repeatable on one machine with `npm test`, `npm run test:network` and `npm run test:table`. They cover local sockets and deliberately delayed or omitted updates. Actual distance, wireless conditions and mobile background suspension still need field tests.
