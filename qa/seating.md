# Does the first chair win?

We found two separate effects. In a room of two, the city assigned the first player to challenge for rent whenever it needed a sponsored duel. In a full room, the opening rolls had a lead in buying vacant property. Duos compounded it because both people sharing a wallet got a turn before the next pair.

The host now draws the opener among the people playing, so a single human still goes first. Everyone in a group has a chance to open. A separate random stream sets the order without consuming a die roll. Each wallet gets one turn before its partner. Each even round reverses its preceding round. At eight in free-for-all, an independent draw rotates the remaining openers. In a standard game, the first permit round favors later starters inside the order. [Turn order trials](turn-draw.md) describe the changes by table size. A sponsored match draws two competing wallets independently of who just rolled. Bids on a tied auction favor the lower net worth and then the next bidder in turn order. Controller assignments and currency stay fixed.

## What changed by physical seat

Each entry compares the first and last **lobby wallet** with the old rules and with the new ones. The numbers are mean net worth in whole chips, rounded. All players in these trials had equal chances in a minigame. We used the same seed range for each row.

| Seats | Rounds | Earlier first / last | Current first / last | Largest difference among all wallet means, earlier → current |
|---|---:|---:|---:|---:|
| 2 | 12 | 2,680 / 2,741 | 2,720 / 2,718 | 61 → 2 |
| 4 | 12 | 2,485 / 2,465 | 2,490 / 2,482 | 35 → 24 |
| 8 | 12 | 2,219 / 2,083 | 2,163 / 2,142 | 148 → 42 |
| 8 | 4 | 1,643 / 1,569 | 1,634 / 1,632 | 108 → 22 |
| 8 in Duos | 12 | 3,567 / 3,331 | 3,474 / 3,475 | 236 → 15 |

In the two-player test, the city assigned P1 as the tenant in 83.9% of all matches and P2 in 0%. Now those figures are 41.3% and 42.6%. With eight individuals, P1 used to get a first-round purchase offer in 83.9% of matches and P8 in 23.6%. Now the range across all eight chairs is 46.9–49.1%.

## What still matters

Drawing an early turn can still help. At eight, sorting by **first-round turn** instead of lobby seat gives an opener lead of 15 chips over 12 rounds. In Quick Match the opener finished about 5 chips ahead of the last draw. The first rotation tested gave a 108-chip lead in 12 rounds. An experimental 100-chip grant on a later purchase for early tenants reversed the lead in quick play. We kept the same opening cash. Watch whether early tenants feel locked out, especially in the first two rounds. The standard error on individual 12-round, eight-player wallet means is about 10 chips. These samples cannot show exact parity or predict whether people will enjoy the game.

## Method

[Raw results](seating.csv) show 3,000 trials per configuration starting at seed 108357. The [simulation](../tests/position.gd) runs the board, contracts, prize rules and bets, advances decisions at the deadline, and gives each side an equal chance using a shuffled finish order. It skips action physics, perks and time pressure to study the board in isolation. An empty human list permits any opener. The paired seeds are reused across views. A shared first place counts fractionally. Income includes rent and fees. First-turn columns are per wallet, so two partners can get two offers in a round.

- `fixed` describes the pre-draw board at `f87db7d`. Use the same harness with no `draw` argument.
- `drawn` describes results by numbered wallet after the changes, including the first-deed and district permits and the [matched stakes rules](pools.md). The historical comparison includes all board changes since the fixed order.
- `order` groups the two eight-person free-for-all samples by first-round turn. These are the same matches as their `drawn` rows.

```sh
./tools/godot.sh --headless --path game --script ../tests/position.gd -- 3000 2 std 108357
./tools/godot.sh --headless --path game --script ../tests/position.gd -- 3000 4 std 108357
./tools/godot.sh --headless --path game --script ../tests/position.gd -- 3000 8 duo 108357
./tools/godot.sh --headless --path game --script ../tests/position.gd -- 3000 8 std 108357
./tools/godot.sh --headless --path game --script ../tests/position.gd -- 3000 8 std 108357 quick
./tools/godot.sh --headless --path game --script ../tests/position.gd -- 3000 8 std 108357 draw
./tools/godot.sh --headless --path game --script ../tests/position.gd -- 3000 8 std 108357 draw quick
```
