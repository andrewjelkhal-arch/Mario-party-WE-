# How soon do the rules change?

The old rules could show the same course in a duel and a finale in the first few rounds. None of the four-round schedules in this test reached a second win condition. A regular roof fight and a fight for time in the moving ring are very different ways to use the same shove. The change needed to arrive sooner.

The first appearance of each sport starts with standard rules. A return looks up previous courses across both types of contest. It prefers an unused course, a different goal and then a different hazard. It keeps one of each layout for the first four finales in each sport. This protects players who never challenge rent. A player who only plays finales sees both objectives by the second finale of that sport in the tested orders. A landlord sees the course and perk before deciding. The choice stays fixed for both players.

In a free-for-all with an even number of at least four players, try one paired race and one solo race per scoring rule. A shared car still needs a legal pairing. Unresolved rent opponents never race as teammates. Duos always stay together. A hand-picked practice course or a fixed solo challenge never uses the draw.

## Observed order

Each row compares the same 24,576 schedules, using the first 4, 8, 12 or 15 rounds of each. **Exact repeat** means the same layout on the next appearance of that sport, including a switch from a duel to a finale. **Repeated goal** includes returning to the same objective with a different hazard.

| Rounds | Average contests | Distinct courses before → now | Exact repeat rate before → now | Repeated goal before → now |
| ---: | ---: | ---: | ---: | ---: |
| 4 | 6.33 | 4.45 → 6.33 | 46.4% → 0% | 100% → 7.7% |
| 8 | 12.33 | 8.42 → 11.24 | 27.4% → 0% | 72.5% → 12.6% |
| 12 | 18.33 | 12 → 12 | 21.9% → 0% | 66.0% → 16.4% |
| 15 | 22.83 | 12 → 12 | 19.4% → 0% | 57.9% → 13.9% |

The four-round comparison covers 81,920 returns to a sport. It dropped from 37,978 exact repeats to zero. Every eight-round schedule included both scoring rules for all three sports in the finales. Every standard 12-round schedule granted the full set of 12 courses in the finales. Later visits can and do revisit an older course, including 6,532 repeats among the first four visits to a sport when the last unused layout needed to remain available for an all-player round.

[Source counts](course-order.csv) come from [the schedule test](../tests/course_order.gd). It enumerates all 15-round duel-presence patterns with at least one duel in the first two rounds, drawing sports once per pattern with seed 29127 plus the bit mask. Each pattern receives the same weight. It reads recent and packed receipts through the actual course selector. The driving assignment check assumes legal pairing. Separate [pairing tests](../tests/rotation.gd) exercise every arrangement of conflicts for four players. The schedule study measures the order of play. It cannot predict player decisions or how different the courses feel.

```sh
./tools/godot.sh --headless --path game --script ../tests/course_order.gd -- all
```

The regular suite runs a shorter sample. [Full-table integration](../tests/fulltable.gd) checks the actual courses on connected clients, including a rejoin. Existing saves with incomplete early history retain the older counter-based selection where the new selector would need missing evidence.
