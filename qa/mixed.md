# Who gets the first duel when some seats are bots?

We measured what the player gets to do. A table can be busy and still let two bots make most of the interesting decisions.

## Rules in mixed matches

* The first featured duel involves a person. Two bot rivals can still challenge each other. If the opening show is reserved or both seats were bots in the previous round's show, that claim goes to the all-player finale at the locked rent.
* If a bot lands on a human's property and the human can take their first turn as landlord, the bot challenges. Players can still pay or challenge. When a Duo has a person and a bot, the person makes the house choice.
* A returning landlord or a bot can wait when a first-time landlord is reachable. [The limit](landlords.md) starts at two turns. From round four of standard games at four or more seats, it can extend to the end of the round. The hold ends as soon as the opportunity passes. Pending rents and the final receipt keep their original landing order.
* If the second round would close without a featured duel in either round, the city draws a lease. A player challenges a bot for a rent of 65 if a completely bot-controlled rival wallet exists. Otherwise the draw includes two people on opposing teams. The lease lasts for one duel.
* After the opener, an empty slot can introduce a new human landlord. Only a bot-only wallet can be the guest. The rent is 38, the lowest on the board, or 65 at a two-seat table. The regular head start or house cut, rent multiplier and leader bounty apply. These leases give no permanent property. A natural duel takes precedence.
* One dedicated duel per round still applies. All-human and all-CPU tables keep their ordinary draw. A player sending a temp in a game of three or more can now back either side. Active players stay on their own side. At two seats the landlord backs the temp so both sides can have action.

## Before and after

These [53,800 simulated matches](mixed.csv) span 19 table compositions. Both sides of each comparison use the same start seeds, [matched stakes](pools.md), [current turn order](turn-draw.md) and [priority for first-time landlords](landlords.md). The difference is whether the game takes human presence into account when arranging a duel. Solo Quick Match uses 6,500 games per rule set. The two rows with two people use 3,400 each. Other rows use 850. Misses count player seats that never got the cut or rig decision. Neither means the seat was never a featured guest or landlord. Those players still took their board turns and played every finale.

| People / seats | Rounds | Missed the house choice | Neither role | Bot-only share of featured duels |
|---|---:|---:|---:|---:|
| 1 / 4 | 4 | 50.3% → 5.6% | 25.2% → 0% | 50.1% → 19.8% |
| 2 / 4 | 4 | 52.8% → 14.3% | 24.8% → 4.0% | 16.9% → 5.9% |
| 2 / 4 | 12 | 11.0% → 0.03% | 0.9% → 0% | 16.3% → 11.5% |
| 1 / 8 | 12 | 7.6% → 0% | 2.2% → 0% | 74.3% → 49.2% |
| 4 / 8 | 12 | 8.5% → 1.7% | 1.4% → 0.3% | 20.2% → 14.0% |

All rows above are free-for-all. In a four-round, eight-seat free-for-all with four people, **42.1%** still missed the house choice. There are only four possible featured spots. The guided duel gives each person a way to try the role immediately. The 12-round game is better for sharing the role.

The tradeoff for solo Quick Match was roughly 25 seconds of additional simulated play at full decision clocks. The seat backed by a person won 25.7% → 25.8% under the script. The share with no opportunity to back either side went from 24.1% to 25.4%. Every opener in the new sample involved a person. No two successive rounds featured only bots.

## How to read the data

[The study](../tests/mixed_study.gd) supplies the same bot decision logic to designated player seats. Both human partners may use a shared wallet, while a bot playing alongside a person refrains from shared wagers. The full first-round order, dice, deeds, decisions, bills and settlements use the game rules. Policy 0 disables the mixed booking rules. Policy 1 enables them. In the table, seats represent people for purposes of role assignment only. No human play is recorded.

Arena places use a separate seeded permutation. In a rigged duel a challenger win is flipped in 32% of such draws, approximating a 66% chance for the landlord across the [measured layouts](balance.md). Every place is checked against the engine result. No ties are simulated in an arena. This exercise excludes sports skill differences, player collusion and feedback on the fun of waiting. Different actions can change subsequent random draws. The seconds column is a sum of phase durations with full clocks. For response-time models and pacing assumptions see [pacing](pacing.md).

The mask is a bit per player seat, beginning at bit 0. The file counts matches featuring a person in the first duel, player seats first hosting by round two (early), total bot-only duels (spectating), sponsored duels (leased), holds, cuts taken by player seats, direct plays, seats with none (inactive), opportunities to choose either side (picks), seats with none (nopicks), and the maximum consecutive rounds of bot-only duels (streak). A pick measures side eligibility only. It does not require cash. Wins are split among tied seats, including both seats of a winning Duo. A lone person with a bot in Duos gets half a win for a team win.

From the repository root, run each row below for both policies.

```sh
for policy in 0 1
do
  ./tools/godot.sh --headless --path game --script ../tests/mixed_study.gd -- 6500 "$policy" 0 711006
  ./tools/godot.sh --headless --path game --script ../tests/mixed_study.gd -- 3400 "$policy" 12,2 711006
  ./tools/godot.sh --headless --path game --script ../tests/mixed_study.gd -- 850 "$policy" 1,3,4,5,6,7,8,9,10,11,13,14,15,16,17,18 711006
done
```

[Mixed regression tests](../tests/mixed.gd) cover every possible mix of bot and human seats, partner representation, choosing to pay, stale holds, two simultaneous reservations, claim order, rival checks and repeat prevention.
