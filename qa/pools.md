# Who risks what in a finale?

## Why change anything?

When you can only back your own side, a bigger stake used to risk more for exactly the same upside. It was always better to put in 10 than 100 as the only player on a side. A Duo with one bot also had an unintended advantage. The bot leaves the shared betting budget to its human partner. Other teams were frequently putting in twice as much money with the same chance of winning it.

## What a player sees

In a duel where spectators can choose either side, the ordinary pari-mutuel pool remains. Winning tickets share all losing stakes after the house cut in proportion to their backing. The landlord can hire a temp and back either side at three or more seats.

Finales and two-seat duels use matched stakes. Add the tickets backing each side. From **each** losing side, the pot takes at most the winning side's stake. Players get the excess back in proportion to what they put in. The house takes a cut of actual losses. Winners share what remains in proportion to their tickets. Integer remainders go to the largest fractions, with seat number breaking exact ties. Ties at the top, no backing on the winner, or no opposition return every stake. A promised minimum for a hired temp still applies.

For three sides putting up 10, 100 and 50 chips and a 10% cut, the arithmetic is as follows.

| Winning stake | Amount lost by other sides | Extra chips returned | House | Winning profit |
|---:|---:|---:|---:|---:|
| 10 | 10 + 10 | 90 + 40 | 2 | 18 |
| 100 | 10 + 50 | 0 | 6 | 54 |
| 50 | 10 + 50 | 50 | 6 | 54 |

Before fees, if every side is equally likely to win, each pair of sides exchanges exactly the smaller of their two stakes in either direction. This cancels the advantage of a small ticket at the **side** level. A group can still have better skill, a special perk, a property fee or a rent dispute. These affect net worth separately.

The quote shows possible profit if locked now and the maximum loss. Both the quote and the house estimates use the settlement calculation. Winners get their original stake back. The receipt shows original stake and actual betting profit or loss separately. The refund figure counts unmatched chips returned to losers, without counting winning stakes a second time. A refunded part of a losing ticket returns to cash. It does not count as new income, and does not charge a second loan fee. A void returns the original borrowing and reverses the interest. Saved markets that had already opened retain their original terms.

## Comparison against the alternative

The [trial](../tests/partner_study.gd) repeats solo and two-person teams against three bot teams over 12 rounds. Player seats make scripted decisions. See [the mixed-room study](mixed.md) for outcome assumptions. The first wallet's win share includes ties. The chip column subtracts the mean betting result of the other three teams from that wallet's betting result. Each row below uses 2,400 new matches starting at seed 132229.

| Seats on the first team | Rule | Team win share | Relative betting result |
|---|---|---:|---:|
| Player + bot | Former open pool | 33.2% | +393 |
| Player + bot | Matched stakes | 25.8% | +91 |
| Two players | Former open pool | 26.6% | +48 |
| Two players | Limit bot teams to one shared ticket | 20.9% | −330 |
| Two players | Matched stakes | 27.7% | +44 |

The one-ticket bot rule transferred the disadvantage to people playing together. The matched rule addresses both cases while preserving optional partner bets and the human's control of the shared budget. It leaves a smaller residual difference. Opening priority, rig selection, choices in spectator markets, actual skill and differences in spending still matter. These results do not establish human win rates.

[Raw data](pools.csv) includes a first screening with 1,900 trials per row, starting at seed 819390. Policy 0 predates mixed-table booking. Policy 1 uses the open pool everywhere. Policy 2 also randomizes the opener. Policy 3 allows a bot to spend its partner’s shared betting money in the simulator. Policy 4 tests one shared bot ticket. Policy 5 combines that with a random opener. Policy 6 uses the game rules. All chip columns are signed differences from the average rival wallet. Rent received and rent paid are separate. The last three columns are the standard error of the net worth difference and the standard deviations of the first and rival wallets.

```sh
for policy in 0 1 2 3 4 5
do
  ./tools/godot.sh --headless --path game --script ../tests/partner_study.gd -- 1900 "$policy" 8 12 1 819390 1
done
for policy in 1 6
do
  for people in 1 2
  do
    ./tools/godot.sh --headless --path game --script ../tests/partner_study.gd -- 2400 "$policy" 8 12 1 132229 "$people"
  done
done
./tools/godot.sh --headless --path game --script ../tests/partner_study.gd -- 2400 4 8 12 1 132229 2
```

The [matching tests](../tests/matching.gd) run 87,387 checks over 640 generated books and targeted cases. They exercise every possible winner and a draw, odd stakes, team splits, reversing the order of tickets, fee and loan calculations, unbacked winners, public snapshots, earlier contracts and archived receipts.
