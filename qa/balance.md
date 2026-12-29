# Rent Duel calibration

The house can sit out and collect a guaranteed fee, or give it up and play with a visible perk. The point of this test was to see if the perk could change a close result. No player sentiment is inferred.

## Method

Each pair runs the same guest, owner, AI styles, geometry and random seed twice at 60 physics ticks per second. One run uses regulation play. The other gives the owner a perk. A first pass through 168 pairs per contest showed that two more explosives in the mine never changed the winner. Some fast cars overwrote their free boost at the start, and a single rescue often gave a brawler no lasting advantage. The first skill formula also correlated miners' behavior with lineup order.

We revised the perks, made bot behavior independent of starting order and calibrated on 420 more pairs per contest. The results below use [fresh seeds](paired-duels.csv) after the adjustments. Each row covers 600 pairs or 1,200 contests.

| Game | Standard owner wins | Rigged owner wins | Perk | Changed from loss to win | Changed from win to loss |
|---|---:|---:|---|---:|---:|
| Hostile Takeover | 49.8% | 69.0% | First fall becomes a parachute and a landing shockwave. A counter blocks it. | 169 | 54 |
| Gem Rush | 50.7% | 63.2% | A two-row head start in a 39-row mine | 83 | 8 |
| Two-Seater | 45.7% | 64.3% | Upgraded engine, 4% faster | 133 | 21 |

A save or earlier arrival can change the next hit or hazard, so a boost can also turn some wins into losses. Ordinary duels averaged 39.0, 35.8 and 42.0 seconds respectively. The decision depends on the potential rent, pool size, other players' skills and an owner's confidence. A difference of 15 percentage points is worth about 21 chips in expected additional double rent on a 70-chip lot, close to the 22-chip minimum fee. This simple comparison ignores insolvency, the bounty, wagers and the counterparty's wealth.

## Repeat from the repository root

```sh
./tools/godot.sh --headless --path game --script ../tests/balance.gd -- 600 -1 9594019 | python3 tools/summarize.py
```

Run this comparison again when changing a contest. The highest priorities with real people are understanding why a landlord picked a side, checking whether the disadvantage felt recoverable and seeing whether the other players wanted to keep betting.
