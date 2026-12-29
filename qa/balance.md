# Rent Duel calibration

The landlord can hire a temp and collect a fee, or enter the arena with a visible perk. The question is whether the perk changes enough outcomes to make the choice interesting while leaving room for a comeback. Bot matches measure the mechanics. Ask real challengers whether the choice felt fair.

## Paired trials

For each game, 1,500 independent seeds set the same two seats, bot styles, hazards and starting layout twice. Only the owner perk changes. These [9,000 contests](paired-duels.csv) ran at 60 Hz using the shorter duel layouts and Regular difficulty. Ties have their own columns in the data. They return all stakes and cost ordinary rent. The two rightmost counts below exclude any pair that had a tie.

| Game | Owner wins, ordinary | Owner wins, rigged | Perk | Loss to win | Win to loss |
|---|---:|---:|---|---:|---:|
| Hostile Takeover | 742 (49.5%) | 990 (66.0%) | First fall becomes a parachute and landing shockwave. Counter on landing to absorb it. | 417 | 175 |
| Gem Rush | 738 (49.2%) | 1,014 (67.6%) | Two extra rows in a 31-row mine | 283 | 20 |
| Two-Seater | 732 (48.8%) | 924 (61.6%) | Engine is 2% faster | 349 | 156 |

Ordinary duels averaged 30.0, 31.0 and 30.0 seconds. The rigged mine averaged 30.0 seconds. A previous 4% engine boost was too strong in the shorter races. In an earlier set of 1,000 rooftop pairs with seed 42976187 the owner won 707 rigged duels. After adding a landing warning and teaching some Regular bots when to counter, that count fell to 678. The table above uses fresh seeds.

The timing of one shove, turn or landing can make a perk turn a win into a loss. For a 70-chip rent, a 15-point increase in the probability of a win is worth about 21 more chips of expected double rent. The guaranteed cut is 22 chips. A guest with little cash, a large betting pool, leader bounty, wagers and differences in player skill can change this comparison.

## Repeat

```sh
./tools/godot.sh --headless --path game --script ../tests/balance.gd -- 1500 -1 816203741 | python3 tools/summarize.py
```

Each trial uses two bots. Selfish play, input latency and learning curves need observation in real matches. Ask what tipped the decision, whether the challenger understood the perk and whether the other players wanted to keep betting.
