# Wallet ledger

From **Standings** or the closing bell, choose **Ledger**, then select an executive or Duo. Newest entries appear first. Use the arrows to page through a match and **Latest** or **Oldest** to jump to either end. Select a Rent Duel or finale to open the contest receipt. Its rent button lists individual disputes, including a capped payment, normal rent on a tie and any bounty. Back returns to the selected row. The match clock keeps running online.

The cash, property and debt columns show changes. Net worth changes by cash plus property minus debt. An ordinary purchase changes the first two by opposite amounts. Income first retires any debt, so cash can stay flat on a profitable turn. A forecast or contest appears once settled, measured from the wallet before its first ticket. An outstanding stake remains part of net worth.

An earlier format-2 checkpoint can still have up to eight aggregate receipts. It keeps them on resume. The ledger starts at the first whole transaction recorded by the new build. Earlier unrecorded transactions and individual disputes cannot be recovered. When a saved market lacks a starting balance, it can still settle, but there is no invented ledger entry.

The Bullion Post shows the settled wallet impact for a headline. For a merger the numbers are the two changes in property value. With a grant, only a sold permit generates cash. If an inspector is open the headline moves to the side until the inspector closes. Cash labels above the wallets show the combined change when passing Payday and drawing a bill. Coins still travel separately for each payment. The forecast result counts each local wallet once, even if both partners are sitting at this screen.

## Repeatable checks

- [Ledger tests](../tests/ledger.gd), part of `npm test`, run twenty 15-round schedules across all table sizes and both modes. Arenas are shortened for this accounting check. An independent set of balances must match each purchase, sale, transfer, grant, loan, contest settlement and end-of-round total. All ten event cards and both grant and merger fallbacks have dedicated fixtures. The 490 archived receipts matched their originals. The largest result in this sample was 45,008 bytes before compression.
- A separate deliberate load case uses 30 contests, 120 claims, 190 ledger entries, populated logs and all projectile slots for the driving game. This combination stresses storage independently of legal turn order. Before sparse change storage and compact older receipts, an earlier load case without the extra projectiles reached 65,644 bytes on the 65,536-byte receiving limit. The larger test with full projectiles now reaches 60,564. The test checks both packet sizes and a byte-for-byte decompression. It is a regression fixture, not a mathematical upper bound.
- [Save tests](../tests/saves.gd) restore real files in a temporary user directory, including two 15-round final settlements. [Guest tests](../tests/snapshots.gd) cover truncated and inconsistent updates. [Full matches](../tests/fulltable.gd) use actual 60 Hz contest steps over eight local WebSockets. All 54 contests settled identically for all eight clients. The largest uncompressed results were 38,396 bytes in the 12-round free-for-all and 40,332 in the 15-round Duo run. These are local simulations, separate from the human playtest gate.

## Shared betting control

A bot teamed with a human cannot place a shared bet or a shared forecast. It can still bet against its active partner using its personal fund. Two humans keep separate tickets under one 25% team cap, including the confirmation required when a partner's choice changes the draft. Teams of two bots remain active. This rule concerns wagering. The bot still manages its regular board turns.

[Partner tests](../tests/partner.gd) start with 23 fixed balances from 0 to 2,250 chips, 20 seeds and both seat orders. The 1,840 cases intentionally over-sample scarce cash. At two seconds the old bot had reduced the human's available pool ceiling in 680 of 920 open windows and left 324 unable to place a stake. It also spent the last available forecast in 120 of 800 funded windows. All three counts went to zero. A separate 576 duels included 86 personal bot wagers. These counts are regression coverage, not prevalence estimates.

## What the ticket means

The locked pool and yellow house amounts only use accepted tickets. The amount under each possible winner is the entire house payout if that side wins. The fee comes out of losing stakes. A hired temp receives a city top-up to the guarantee on behalf of the owner, even on a void. The finale shares the pool fee by deed, without a top-up. Draft tickets preview the specific bet if accepted, assuming no further orders. Risk is the possible loss including interest on borrowed chips. House fees, prizes and rent are separate lines in the bill. A tied or unmatched pool refunds the stake and cancels unused credit. Biggest bet profit now deducts interest.

[Terms tests](../tests/terms.gd) compare 1,728 combinations of ticket size, winning side, ownership, fee and minimum against an independent expected cut and the sum paid to all landlords. Four credit cases verify that the displayed after-interest profit matches both the wallet and the award.

[Matched stakes](pools.md) apply to all-player finales and two-seat duels. The cut and each estimate now exclude unmatched chips returned to losing bettors. Duels with spectators retain the full pari-mutuel pool.

## Simultaneous rent

Previously, processing a multi-claim finale in landing order could leave one creditor unpaid and give the entire budget to another. The bank now pays prizes, house fees and any earned bounties before clearing rent from the lowest finish upward. An earlier receipt of cash can fund a higher-ranked player's obligation after debt repayment. Each rank pays out of its balance before receiving transfers from its own rank. Tied players never finance one another in circles. When two partners owe more than they have, split the wallet by rent due using whole-chip largest remainders. Bills stay in landing order for readability.

[Order study](../tests/claims.gd) used 1,500 seeds per eight-seat mode from 291000. Each finale with multiple claims ran twice from the same snapshot. Only the order of the claims changed. Board choices use bots at the deadline and independent ranks replace arena skill. The change to the running simulation can affect later purchases and disputes.

| Mode | Multi-claim finales before → after | Different balances or totals before → after | Largest net worth shift |
|---|---:|---:|---:|
| Free-for-all | 7,938 → 7,939 | 7 → 0 | 156 → 0 |
| Duos | 5,722 → 5,721 | 21 → 0 | 307 → 0 |

No immediate leader changed in these samples. Ten deterministic cases check both orders of chained payments, tied debts, split claims, bounties and debt priority. Six seasons of each format run with the regular tests. To repeat this comparison, use the study at d3437a9 with the rules at f434c80 (before) or d3437a9 (after) and pass `-- 1500`.

A fresh 0.5 run used the updated ranking fixture and matched stakes. Reversing claims made **zero** difference to wallet balances or totals in 8,103 free-for-all and 5,907 Duo multi-claim finales. The largest shift was zero chips in both modes. Repeat with `./tools/godot.sh --headless --path game --script ../tests/claims.gd -- 1500 0` and again with `1500 1`. The earlier table records the version comparison at the time that ordering bug was fixed.

## Roll-off and high or low

On the first visit to Market Floor, the visitor and the next rival in turn order each get a pair of dice. Partners never face each other. The city rolls after the picks close. Anyone can back either player because neither controls the dice. The higher total wins. A tie returns every stake. The next Market Floor offers the original three-dice forecast, then the two events alternate. There is one seven-second window per visit. A player can pass.

Each event costs 20 chips to enter and returns 40 on a correct call. The winning stake goes straight back to the wallet. Only the 20-chip profit pays down debt. This fixes a case where a correct prediction could use the player's own stake to service a loan. Each seat can make one pick if the wallet can pay. The scorecard shows each seat's prediction and the net for each local wallet exactly once.

[Exhaustive tests](../tests/roll_off.gd) run all 1,296 pairs of throws and all 216 three-dice throws for both individual and shared wallets. Either rival wins 575 of the 1,296 outcomes. There are 146 ties. Low and High win 108 times each. The tests check duplicate attempts, low cash, no predictions, alternating visits, returned stakes, debt, both sides backed within one wallet, post-close replays of a command, damaged updates and statements. [Visual tests](../tests/parts.gd) turn every face toward the camera in each tray. [Input tests](../tests/touch_layout.gd) select players before locking a pick.

In [480 simulated 12-round matches](season.csv), 413 had a roll-off and 260 had both markets. Across the 902 visits there were 578 roll-offs and 324 high-or-low forecasts. For each row, round half the `prop_orders` count up for roll-offs and down for three-dice forecasts. The counter counts visits, including decisions to pass. All players must use the same protocol. Protocol 20 includes the held claim deadline and the current landlord queue.
