# Who gets to be the house?

The choice between a cut and playing rigged only happens in the featured duel. Most rounds have more claims than slots. Getting a deed helps, but if the same landlords always host, a player can wait the whole game for that choice.

## How to read a hold

* A Duo shares a property. A person has priority over their CPU partner. When both play, the partner who hasn't hosted yet goes first.
* A repeat owner or a bot can wait if an upcoming player could land on a first-time landlord's lot. In a [mixed room](mixed.md), that landlord has to be present. This uses public positions and legal moves. No future dice are read.
* The tenant sees the limit before accepting. Pay immediately or keep the original opponents, lot, rent, fee and bounty on hold. **On hold** opens the claims list. The turn strip identifies the tenant and shows how many turns are still possible. A held challenge becomes an ordinary duel as soon as there are no eligible arrivals left in that window. If a new landlord takes the stage, the held claim goes to the all-player finale instead.
* In Quick Match and at the start of a standard game, the limit is two turns at six seats or more or in mixed play. Other tables resolve immediately. Starting in round four of standard matches with four or more people or bots, the limit is four turns. In the last four rounds it extends to the end of that round. A hold never adds a turn, countdown or minigame. The agreed deadline persists through disconnects and saves.
* [Permits](holdings.md) can also offer a busy lot near rivals to a player who hasn't had a first opportunity. It costs the full price and the player can still keep the money.

## What changed in 12,600 simulated games?

A miss means a seat never got the choice. For each policy and format we used the same starting seeds, automatic board decisions and a separate seeded shuffle for sport rankings. That isolates the board from differences in skill or the advantage of a rig. It cannot tell us how often humans will challenge or whether they enjoy the wait. Each seat is eligible, as at an all-human table.

| Seats | Format | Seats per policy | Prior rule | New permits alone | Current rules | Current miss rate |
|---|---|---:|---:|---:|---:|---:|
| 4 | Free-for-all | 1,200 | 221 | 201 | 151 | 12.6% |
| 4 | Duo | 1,200 | 168 | 164 | 117 | 9.8% |
| 6 | Free-for-all | 1,800 | 303 | 217 | 166 | 9.2% |
| 6 | Duo | 1,800 | 162 | 141 | 96 | 5.3% |
| 8 | Free-for-all | 3,600 | 705 | 546 | 311 | 8.6% |
| 8 | Duo | 3,600 | 430 | 384 | 242 | 6.7% |

At eight individual seats, 28 of the 311 missed landlords had no visit, 123 had a visit without a challenge and 160 had a challenge without a host choice. The last group previously numbered 482. In Duos the two players share visits and challenges while choices are counted individually.

The cost is a longer gap before some rent outcomes. Of 5,087 eight-seat free-for-all duels, 2,037 were held for an average of 3.36 board turns, up from 1.66. A new landlord took 825 slots. In Duos, 1,464 of 4,895 were held for 3.42 turns and a newcomer took 549. Allowing a whole round from the opening bell reduced those miss counts to 297 and 199 but stretched waits early, when the players are learning the rules.

During a live test, check if the tenant can identify their opponent after a hold, whether the fall-back settlement is understood and whether someone who missed their first chance still wants another game. See [pacing](pacing.md) for 60 Hz timing with actual sports and the [ledger](ledger.md) for simultaneous claims.

## Reproduction

Run `./tools/godot.sh --headless --path game --script ../tests/chances.gd -- 450 8 353021` from the project root, then repeat with `300 6 353021` and `300 4 353021`. [All six variants](opportunities.csv) use the same partner rotation. **before** uses the previous permits and zero or two turns. **traffic** changes just the permits. **four** and **open** use the new permits and uniform four-turn or rest-of-round limits. **late** extends only the last four rounds. **current** runs the live code. Outcomes can diverge after an earlier choice changes.

`openings` counts featured duels. `waits`, `replaced`, `turns` and `longest` count holds, new hosts taking those slots, cumulative delay and maximum delay in turns. `vacant` counts permits led by an empty lot and `traffic` sums reachable rivals at those lots. `switched` and `extras` count changed and lengthened offer lists. [Offer tests](../tests/debuts.gd), [standby](../tests/standby.gd) and [restore](../tests/saves.gd) check real decisions and state validation.

Earlier [screening](landlord-selection.csv) reassigned a fixed set of challenges after the fact. The [follow-up comparison](landlord-waits.csv) at `53477eb` tested partner rotation and fixed limits before these offer changes. Both are historical.
