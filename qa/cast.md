# Executive animation and visibility

A character choice changes presentation only. Each fighter shares the same contact rules, attack reach, cooldowns and movement. Tail shapes appear in the solo studio, where there is room behind the dancer. The smaller figures use the same clothing and faces on the board, in the rooftop arena and in their portraits. The temporary stand-in has a separate coat. Teams share a wallet and keep individual visual identities.

| Executive | Detail | Stance or greeting |
|---|---|---|
| Hampton | Pinstripe suit and tie clip | Winds up and holds a fist out |
| Vix | Scarf with a jeweled clasp | Bows, then waves |
| Cash | Pocket watch and chain | Checks the time |
| Pip | Bow tie | Hops and throws a second fist pump |
| Chomp | Captain’s stripes | Salutes |
| Penny | Pearls | Curtsies and presents the case |
| Rocco | Coveralls | Shakes the case for loose change |
| Gus | Bolo | Tips his chin and sweeps an arm out |

[Animation](../game/view/showtime.gd) evaluates each pose from the turntable clock. A planted heel stays in the same place while the body moves. A winning jump uses a parabolic arc. Team poses limit arm reach and reserve the front of each face. Winners on the same tier get the same height. Reduced motion freezes the display and removes the foil shower.

[Shoves](../game/view/shove.gd) use the simulated release tick. The wrist controls the briefcase, keeping the grip attached on a run, windup, hit and recovery. A stun cancels the arc and a recovery cannot show a second swing from the interrupted cooldown. The tip of the case is a visual cue. The tinted sector underfoot is the gameplay area.

## Checks

* [Showtime](../tests/showtime.gd) samples 4,496 individual dance frames and 12,672 cast positions, including seeks, reduced motion, the ground under each tier and hand clearance from the eye line. The minimum measured case clearance was 0.0508 scene units. The closest raised hand to the projected eye line was 0.624 character units.
* [Shove](../tests/shove.gd) samples 8,064 poses, including the stand-in, running windups, counters, stuns and landings. It compares extension to the release tick, checks the bag against the floor and checks shoe support. The tests bound the sampled poses. They cannot guarantee zero intersections between costume details during every transition.
* [Rivals](../tests/rivals.gd) measures the visible pixels of both portraits for every ordered pair of different executives in both quality settings, with and without a substitute. There are 672 frames.
* [Tracking](tracking.md) covers on-screen numbers, both live cameras and the swinging safe. The camera and the contact model run separately.

Use `npm test`, `npm run test:graphics` and `npm run test:tracking` to repeat these checks. Review animation in motion, especially the brief transition after a late network update. The tests do not establish how distinct each executive feels to players.
