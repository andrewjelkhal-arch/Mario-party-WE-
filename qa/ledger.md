# Wallet ledger

From **Standings** or the closing bell, choose **Ledger**, then select an executive or Duo. Newest entries appear first. Use the arrows to page through a match and **Latest** or **Oldest** to jump to either end. Select a Rent Duel or finale to open the contest receipt. Its rent button lists individual disputes, including a capped payment, normal rent on a tie and any bounty. Back returns to the selected row. The match clock keeps running online.

The cash, property and debt columns show changes. Net worth changes by cash plus property minus debt. An ordinary purchase changes the first two by opposite amounts. Income first retires any debt, so cash can stay flat on a profitable turn. A forecast or contest appears once settled, measured from the wallet before its first ticket. An outstanding stake remains part of net worth.

An earlier format-2 checkpoint can still have up to eight aggregate receipts. It keeps them on resume. The ledger starts at the first whole transaction recorded by the new build. Earlier unrecorded transactions and individual disputes cannot be recovered. When a saved market lacks a starting balance, it can still settle, but there is no invented ledger entry.

The Bullion Post shows the settled wallet impact for a headline. For a merger the numbers are the two changes in property value. With a grant, only a sold permit generates cash. If an inspector is open the headline moves to the side until the inspector closes. Cash labels above the wallets show the combined change when passing Payday and drawing a bill. Coins still travel separately for each payment. The forecast result counts each local wallet once, even if both partners are sitting at this screen.

## Repeatable checks

- [Ledger tests](../tests/ledger.gd), part of `npm test`, run twenty 15-round schedules across all table sizes and both modes. Arenas are shortened for this accounting check. An independent set of balances must match each purchase, sale, transfer, grant, loan, contest settlement and end-of-round total. All ten event cards and both grant and merger fallbacks have dedicated fixtures. The 496 archived receipts matched their originals. The largest result in this sample was 44,912 bytes before compression.
- A separate deliberate load case uses 30 contests, 120 claims, 190 ledger entries, populated logs and all projectile slots for the driving game. This combination stresses storage independently of legal turn order. Before sparse change storage and compact older receipts, an earlier load case without the extra projectiles reached 65,644 bytes on the 65,536-byte receiving limit. The larger test with full projectiles now reaches 60,324. The test checks both packet sizes and a byte-for-byte decompression. It is a regression fixture, not a mathematical upper bound.
- [Save tests](../tests/saves.gd) restore real files in a temporary user directory, including two 15-round final settlements. [Guest tests](../tests/snapshots.gd) cover truncated and inconsistent updates. [Full matches](../tests/fulltable.gd) use actual 60 Hz contest steps over eight local WebSockets. All 54 contests settled identically for all eight clients. The largest uncompressed results were 38,776 bytes in the 12-round free-for-all and 38,660 in the 15-round Duo run. These are local simulations, separate from the human playtest gate.

## Shared betting control

A bot teamed with a human cannot place a shared bet or a shared forecast. It can still bet against its active partner using its personal fund. Two humans keep separate tickets under one 25% team cap, including the confirmation required when a partner's choice changes the draft. Teams of two bots remain active. This rule concerns wagering. The bot still manages its regular board turns.

[Partner tests](../tests/partner.gd) start with 23 fixed balances from 0 to 2,250 chips, 20 seeds and both seat orders. The 1,840 cases intentionally over-sample scarce cash. At two seconds the old bot had reduced the human's available pool ceiling in 680 of 920 open windows and left 324 unable to place a stake. It also spent the last available forecast in 120 of 800 funded windows. All three counts went to zero. A separate 576 duels included 86 personal bot wagers. These counts are regression coverage, not prevalence estimates.

## What the ticket means

The locked pool and yellow house amounts only use accepted tickets. The amount under each possible winner is the entire house payout if that side wins. The fee comes out of losing stakes. A hired temp receives a city top-up to the guarantee on behalf of the owner, even on a void. The finale shares the pool fee by deed, without a top-up. Draft tickets preview the specific bet if accepted, assuming no further orders. Risk is the possible loss including interest on borrowed chips. House fees, prizes and rent are separate lines in the bill. A tied or unmatched pool refunds the stake and cancels unused credit. Biggest bet profit now deducts interest.

[Terms tests](../tests/terms.gd) compare 1,728 combinations of ticket size, winning side, ownership, fee and minimum against an independent expected cut and the sum paid to all landlords. Four credit cases verify that the displayed after-interest profit matches both the wallet and the award.
