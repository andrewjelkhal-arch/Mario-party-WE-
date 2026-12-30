# Who actually gets to be the house?

Choosing a cut or a rig is the central decision. One featured duel per round limits the length of a match, but the first challenge often went to a player who had already made that choice. This was especially common when two partners owned the same property.

## What changed

* A Duo's property belongs to both partners. A person takes precedence over a CPU on their team. When both partners are playing, the one who has yet to make a house decision gets a turn ahead of one who already has.
* At six or more seats or in [mixed rooms](mixed.md), a repeat landlord can wait up to two board turns while other people keep playing. This only happens when a first-time landlord could be reached from a public position with a legal roll. In a mixed lobby that person has to be present. The check never draws or inspects a future roll.
* The original tenant can still pay immediately. A held challenge keeps its property, opponents, rent, fee rate and bounty. If a newcomer gets challenged first, the held dispute is settled by ranks in the finale. Otherwise the original duel starts as soon as there are no remaining opportunities within the two-turn limit. An introductory sponsored duel always runs immediately.
* The offer describes the choice before the player commits. On hold opens the list of pending rents. When a held duel resumes, the board points at the original tenant, even if someone else just rolled.

## Simulated 12-round matches

A miss means one seat had no landlord decision during a match. Each column uses the same starting seeds. CPU decisions run at their deadlines. Arena finishes are randomized by a separate seeded shuffle, giving every side an equal chance. This measures how the board rules distribute the role. It omits human strategy and the effects of actual skill, coordination or rig advantages on the results.

| Seats | Mode | Seats observed per policy | Misses before | With partner rotation alone | With shipped rules |
| --- | --- | ---: | ---: | ---: | ---: |
| 4 | Solo | 720 | 120 | — | 120 |
| 4 | Duo | 720 | 184 | 119 | 119 |
| 6 | Solo | 1,350 | 296 | — | 201 |
| 6 | Duo | 1,350 | 391 | 197 | 148 |
| 8 | Solo | 3,600 | 988 | — | 683 |
| 8 | Duo | 3,600 | 1,142 | 645 | 489 |

For eight solo players, misses fell from 27.4% to 19.0%. Of 5,057 duels, 1,947 were held for 1.68 additional turns on average. A new landlord took 447 of them. For eight in Duos, misses fell from 31.7% to 13.6%. Of 4,851 duels, 1,374 were held for 1.64 turns on average. A new landlord took 272. The hold adds no extra turn, game or timer. A longer wait improved coverage further but separated a landing from its outcome for much of a round. Four players keep immediate resolution.

The simulations treat every seat as eligible, as at a full human table. An actual mixed table gives available people priority. Headless results cannot establish whether players understand or prefer this trade. Check whether the original tenant knows who they face after a hold in the next group playtest.

## Reproduction

Run from the project root with `./tools/godot.sh --headless --path game --script ../tests/priority.gd -- 450 8`. Repeat with `225 6` and `180 4`. The first seed is 291000. [All tested caps](landlord-waits.csv) use the live match logic with just the maximum wait and partner rotation changed. The `turns` column sums elapsed turns across holds. The `swaps` column counts replacements by a newer landlord. Outcomes can diverge after an earlier choice changes.

[Preliminary screening](landlord-selection.csv) reassigns a fixed set of original challenges after the fact without changing the rest of the game. Reproduce with `../tests/appearance.gd -- 500` in the same command. Its full-round and halfway policies informed the cap experiment. They are excluded from the table above.

[Standby](../tests/standby.gd) and [restore](../tests/saves.gd) cover human priority, misses, acceptance on either turn, property transfers, simultaneous claims, partner availability, seats taken over by bots and saved states. [The ledger](ledger.md) explains what happens when several rents fall due together.
