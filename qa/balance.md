# Rent Duel calibration

The landlord can hire a temp and collect a fee, or enter the arena with a visible perk. The question is whether the perk changes enough outcomes to make the choice interesting while leaving room for a comeback. Bot matches measure the mechanics. Ask real challengers whether the choice felt fair.

## Paired trials

For each game, 1,500 independent seeds set the same two seats, bot styles, hazards and starting layout twice. Only the owner perk changes. These [9,000 contests](paired-duels.csv) ran at 60 Hz using the shorter duel layouts and Regular difficulty. Ties have their own columns in the data. They return all stakes and cost ordinary rent. The two rightmost counts below exclude any pair that had a tie.

| Game | Owner wins, ordinary | Owner wins, rigged | Perk | Loss to win | Win to loss |
|---|---:|---:|---|---:|---:|
| Hostile Takeover | 746 (49.7%) | 994 (66.3%) | First fall becomes a parachute and landing shockwave. Counter on landing to absorb it. | 398 | 168 |
| Gem Rush | 738 (49.2%) | 1,014 (67.6%) | Two extra rows in a 31-row mine | 283 | 20 |
| Two-Seater | 732 (48.8%) | 924 (61.6%) | Engine is 2% faster | 349 | 156 |

Ordinary duels averaged 30.0, 31.0 and 30.0 seconds. The rigged mine averaged 30.0 seconds. A previous 4% engine boost was too strong in the shorter races. In an earlier set of 1,000 rooftop pairs with seed 42976187 the owner won 707 rigged duels. After adding a landing warning and teaching some Regular bots when to counter, that count fell to 678. The table above uses fresh seeds.

The timing of one shove, turn or landing can make a perk turn a win into a loss. For a 70-chip rent, a 15-point increase in the probability of a win is worth about 21 more chips of expected double rent. The guaranteed cut is 22 chips. A guest with little cash, a large betting pool, leader bounty, wagers and differences in player skill can change this comparison.

## Repeat

```sh
./tools/godot.sh --headless --path game --script ../tests/balance.gd -- 1500 -1 816203741 | python3 tools/summarize.py
```

Each trial uses two bots. Selfish play, input latency and learning curves need observation in real matches. Ask what tipped the decision, whether the challenger understood the perk and whether the other players wanted to keep betting.

## Twelve duel courses

Repeat rent duels now draw their own sequence of the four courses in each game. The order is standard rules, new hazard, new scoring, then both. The all-player rotation is independent.

The [36,000-course trial](duel-courses.csv) uses the same 1,500 randomly drawn seat pairs and worlds in each row, once with the owner on even terms and once with the advertised perk. The seed is 71300941. The percentages use all 1,500 outcomes. The last column is the count of ties without and with a perk.

| Duel | Owner advantage | Ordinary wins | Rigged wins | Ties |
|---|---|---:|---:|---:|
| Hostile Takeover | Parachute | 47.4% | 65.5% | 25 / 20 |
| Wrecking Crew | Parachute | 49.6% | 67.7% | 14 / 14 |
| Market Share | First 4 ring ticks count twice | 45.3% | 65.1% | 65 / 57 |
| Market Share + crane | First 4 ring ticks count twice | 43.8% | 64.9% | 92 / 57 |
| Gem Rush | 2-row lead | 49.5% | 70.3% | 24 / 14 |
| Vault Lockdown | 1-row lead and a spare blast | 48.6% | 65.7% | 10 / 9 |
| Pay Dirt | 2 rows and 2 gold | 46.8% | 63.9% | 65 / 44 |
| Pay Dirt + vault | 2 rows and 2 gold | 47.3% | 66.2% | 66 / 33 |
| Two-Seater | 2% engine boost | 49.5% | 65.7% | 0 / 1 |
| Rush Hour | 2% engine boost | 49.8% | 63.7% | 2 / 2 |
| Express Lane | 1 gate credit | 50.7% | 65.9% | 0 / 0 |
| Express Lane + traffic | 1 gate credit | 49.3% | 64.5% | 0 / 0 |

Across these equally weighted layouts, landlords won 8,663 of 18,000 ordinary contests (48.1%) and 11,837 rigged ones (65.8%). Ties fell from 363 to 251. The same 1,500 worlds repeat across layouts. These are paired comparisons, not independent samples of 18,000 groups. First-time players will see the ordinary layouts more often than the combined ones.

In exploratory trials the two-row lead on Vault Lockdown won 73.1%. A one-row lead won 60.7%. A one-row lead with a single extra blast came out at 65.5%. The table shows the separate validation run. Gate credits and ring multipliers affect the score only. Drivers still need to approach the first gate and fighters have to enter the ring.

### Order independence

On rooftop duels at `d4def3b`, reversing only the dictionary insertion order changed the finish in 347 of 768 paired contests. A later fighter could see earlier fighters' new movements and attack starts. All inputs are now gathered before anyone moves. The first collision pair rotates and exact ties in target choice are deterministic. The same audit now finds **zero changed finishes and zero changed fighter states**. The regression also checks full eight-seat fights and attempts to react to a human on the same tick.

```sh
python3 tools/courses.py > qa/duel-courses.csv
./tools/godot.sh --headless --path game --script ../tests/actions.gd -- 96
```

## Keyboard strategy probes

Each cell gives first-place percentages with two players, first for a simple strategy, then for a more deliberate one. A tied first counts. Every strategy uses the same 128 seeds per layout, eight directions and two buttons. The second player always uses the Regular bot. The standard column uses duel length. Other columns use full contests.

| Game | Standard | Hazard | New objective | Both |
|---|---:|---:|---:|---:|
| Hostile Takeover | 39.8 / 64.1 | 39.1 / 69.5 | 30.5 / 82.8 | 33.6 / 77.3 |
| Gem Rush | 37.5 / 99.2 | 65.6 / 99.2 | 47.7 / 96.1 | 60.2 / 96.9 |
| Two-Seater | 36.7 / 98.4 | 39.8 / 100.0 | 46.9 / 98.4 | 46.1 / 99.2 |

The simple strategy samples every 15 frames and uses little anticipation. The deliberate one samples every nine frames, reads the game state precisely, and uses counters, explosives or pulses. The latter can exploit a very predictable driving line. It is a useful challenge for the higher bot levels. It overstates the ability of a new player to read cues. An idle strategy won zero of 1,536 games. Holding primary without steering only placed first on the plain and crane roofs and in the combined mine, at most 3.9% in any layout.

Express Lane initially rewarded bot steering too heavily. The simple strategy scored about 22 gates against the bot’s 30 in the first pass. After slowing Regular alignment, the simple strategy averaged 22.90 with a deficit of 0.24 against its opponent. This does not establish the right difficulty for friends on a couch or a remote connection.

```sh
mkdir -p build
for layout in std alt special both
do
  ./tools/godot.sh --headless --path game --script ../tests/field.gd -- 128 2 -1 "$layout" 927811 1 > "build/field-$layout.csv"
done
python3 tools/field.py build/field-*.csv
```
