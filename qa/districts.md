# Does a full district earn its keep?

Three lots in one wallet double the rent on that district and add five percentage points to the house cut, capped at 30%. Leaving the bonus unchanged is deliberate. In the 900 games at each table size below, an eight-seat free-for-all seldom completed a district. Four players and Duos could exploit one far more often. Across all formats the larger source of extra income was rent. The purchase, auction, deed and standings views make that multiplier visible.

| Mode | Made a set | Mean first round | Visited | Paid rent | Paid fee | Extra income | Rent above normal | Extra fees |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 2 FFA | 776 | 6.9 | 470 | 351 | 525 | 562 | 30,576 | 2,689 |
| 4 FFA | 670 | 6.3 | 566 | 506 | 295 | 514 | 87,452 | 1,681 |
| 4 Duo | 850 | 5.4 | 687 | 599 | 574 | 688 | 96,549 | 5,180 |
| 6 FFA | 422 | 6.2 | 379 | 347 | 161 | 352 | 78,713 | 680 |
| 6 Duo | 758 | 5.0 | 683 | 640 | 435 | 654 | 191,928 | 5,913 |
| 8 FFA | 221 | 6.4 | 184 | 173 | 48 | 173 | 47,070 | 406 |
| 8 Duo | 569 | 5.3 | 515 | 493 | 268 | 497 | 179,213 | 4,029 |

Counts are games with at least one occurrence, including a set broken later. The third column averages the first completion round only among games with a set. The two rightmost columns total chips. A wallet can be visited, earn rent and take a fee in the same game. Extra income counts games with a payment above the normal rate.

* Rent measures the amount actually paid above an unmultiplied bill for the same result. A declaration can be larger than the chips in the tenant's wallet. A dodge pays no rent. If the tenant challenges and loses, the comparison bill also uses double-or-nothing.
* The fee comparison keeps the same tickets, winners, refunds and guaranteed minimum. Only the five-point bonus changes. The landlord must take the cut or host a finale. A void pool or guaranteed fee can leave no bonus at all.
* A claim belongs to the guest's original landing, even if the lot trades hands before settlement. The measurements hold choices and other outcomes fixed. They cannot predict behavior, the effect of different choices or how much a particular set changed the ultimate winner.

Run `./tools/godot.sh --headless --path game --script ../tests/districts.gd -- 900 603812` for the [raw records](districts.csv). These 6,300 simulated 12-round games use automated board decisions and independently shuffled arena ranks. For other seeds and real minigame simulation, see the [permit study](holdings.md), which counts sets still held at the end.
