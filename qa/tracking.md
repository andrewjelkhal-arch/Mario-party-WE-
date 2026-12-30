# Keeping player numbers visible

The [reference run](tracking.csv) used twelve eight-seat simulations. For each seed, we rendered positions with the same Godot cameras used in a live game, recorded their projected anchors and ran the previous placement logic at `33e9ea3` and the new one on those traces. The first method tried a short list of offsets and sometimes painted a circle over the car. The second finds the nearest available label center with a preference for its previous offset. Each car gets one card. The two badges on a shared car exchange places when the driver and gunner switch.

| Metric | Before | After |
|---|---:|---:|
| Placements | 175,414 | 175,414 |
| Pairwise intersections of label rectangles | 222 | 0 |
| Changes of more than 24 design pixels relative to a moving anchor in one tick | 8,685 | 1,959 |
| Labels more than 110 pixels from their anchor | 2,240 | 247 |

Coordinates are in the 1600 × 900 design surface at 60 Hz. A shift measures the distance between two offsets on consecutive samples of a visible player or car. One run at each seed covers regular rules and one combines alternate scoring and hazards for each of the rooftop, individual racing and shared racing. No initial label is counted as a shift. For the earlier in-car marker we used its 36-pixel inner circle's bounding square. Outlines and connector strokes are excluded in both versions. This measures rectangles and motion, not human recognition.

Run `npm run test:tracking` after `npm run import` to repeat the current side of the comparison. It also checks actor bounds, the start and swap notices, the top and bottom interface strips, local seat indication and both occupants' labels before and after the swap. The test uses actual camera projections in a headless scene. Mac Metal captures were also reviewed at 960 × 540. Development used a separate seed, 582017.

## Closer rooftop camera

That reference comparison predates the randomized starting marks and the new zoom. The [first zoom measurements](tracking-zoom.csv) follow each animated head in the current camera transform and protect a projected rectangle through the lower torso. At the end of a fight the field of view falls to about 26° instead of 33°. Reduced motion stays fixed at the original 39.59°. The scoreboard, knockout feed and expanded automatic handoff sign now have dedicated exclusion areas.

Across 175,706 placements, there were no tag intersections, body rectangle hits or out-of-bounds labels. There were 1,859 jumps and 190 long offsets. Counts differ from the original comparison because seats can start in different positions and the last frame before a player returns no longer shows a label for an invisible fighter. The final figures use the same two seeds and the same 12 layouts as the reference. `npm run test:tracking` now checks the larger protected area below.

## First-person signs

`tests/signs.gd` projects the central area of each number, star, gap, open door or lock through real tunnel cameras. Each of four courses runs in solo, two-, three- and four-window configurations. Samples use 60, 30, 20 and 15 visual updates per second with fixed-rate simulation. Two-window cameras run at low resolution and three-window cameras with reduced movement. An entire band across the screen reserves space for the progress meters and another for active banners, including the raised touch warnings. A separate box tests the selection triangle.

In the original framing, the selector intersected the reserved digit box 10,492 times in the upper windows and some door labels projected into another player's view. The top two cameras now leave more room above the wall. Open doors signal in the entrance. The cost and star labels use debris-free space, and a track under a cave-in warning replaces its Go sign and green arrows with a warning. The close-up cues appear only on the current row.

The repeat checked 161,366 signs in 49,010 camera updates including 1,191 open tracks under a hazard. No tested sign touched a panel, selector, active warning band or viewport edge. The smallest arrow clearance for the selected sign was 10.89 design pixels at 1600 × 900. This is a projection test of gameplay symbols in a fixed set of runs. It does not assess the readability of tiny screens or reaction time.

## Gem finish

The final four rows send a shared audio and text warning. Each tunnel has its own clockwork vault. Clearing the last numbered wall drops the tool and puts the player on a short automatic run. A miner with time to reach the gem before a collapse sees progress. If the collapse could still interrupt the run, they keep the lane controls and get a warning. Pay Dirt still ranks the total gold, including any bonus for finishing.

* `tests/actions.gd` compares 302 last-row runs at two route lengths. It moves the collapse across both sides of each possible arrival tick. Every prediction matched both the guest packet and the simulation. The collapse resolves first on the same tick. A small allowance covers floating point precision at a tick boundary.
* `tests/treasure.gd` projects gem vertices after the reveal begins through each of the ten splits across one to four players. It sweeps three lanes, 70 distances and two motion settings. The original upper rank panel could cover the gem. The compact dash card and separate hazard alert cleared the 147,000 projected vertices across 4,200 views, including low resolution. This checks the gem against the HUD and viewport, not other scenery or moving fragments.

## Model bounds

The previous live tests protected a region around the head and torso or car center. That allowed some tall ears and gun orientations outside the region. The current projector uses corners of each animated head and suit, including hats and parachutes, and separately considers car bodies, turrets and barrels. This conservatively reserves some empty space near the corners too. We sample the corners again through Godot's camera projection every 23 ticks to check the orthographic shortcut.

On the original two seeds the tightened test covering [175,706 labels](tracking-models.csv) had no protected-area hits, tag collisions or out-of-bounds tags. Making more room for models cost some motion. There were 2,249 jumps above 24 px and 733 offsets longer than 110 px. Four additional seeds tested 350,111 placements with no intersections against the protected rectangles. Across all six seeds, 6,653 jumps and 1,746 long offsets remained. Lines connect displaced tags to the people or vehicles under them. The tests cover boxes, not line segments, hands, briefcases or particle effects.

Repeat with `npm run test:tracking` for the reference pair and `./tools/godot.sh --headless --path game --script ../tests/tracking.gd -- 334129 561042 29035 152228` for the four additional seeds.

## Two-person fights

The [live lens](../game/view/duel_camera.gd) keeps the direction of the controls fixed. It follows the pair, with some extra space on the right for touch buttons. It anticipates a shove, the next scoring zone and the approach to a crane crossing. The landlord’s canopy opens over 0.29 seconds. Reduced motion still uses the stationary camera and an open canopy. Replays have their own director.

The [duel test](../tests/duel_lens.gd) uses the real Godot camera and projects the same animated bodies through the prior wide camera for comparison. Six seeds and four courses give 61,920 live frames, with 60 Hz rigged duels and 20 Hz rendering of longer two-player finales. Simulation runs at 60 Hz. The median of the paired early height ratios was **1.343** over the first nine seconds. That measures a projected head and torso rectangle, including accessories. It cannot measure whether the user can read a pose.

The forced probes add 33,696 frames with opposed starts, close pairs, 48 directions of high-speed throw at three roof sizes and 64 directions of parachute descent. The lens never exceeded 3.81 scene units per second of pan or 0.901 per second of absolute log change in projection scale. These figures exclude the brief hit shake. Across all 174,555 on-screen body checks the sampled rectangles remained inside the designated area, with the nearest rim point visible in 9,330 edge checks. The scoring circle has eight perimeter samples per frame. The crane check uses the center of the moving safe during its dangerous crossing. The tests exclude falling players and do not check every possible trajectory.

```sh
./tools/godot.sh --headless --path game --script ../tests/duel_lens.gd -- 352610 80941 110284 710330 200167 813113
```

## Foreground hazards

[The cutaway](../game/view/cutaway.gdshader) opens a narrow window through the safe or its cable only when it is in front of a fighter. The hazard keeps its striped exterior, floor shadow and warning strip. The [graphics check](../tests/cutaway.gd) places the safe directly over each face in two- and eight-player scenes. It compares the central pixels with the safe hidden, the ordinary opaque object, and the cutaway. Each pass includes the live camera and an orbiting replay angle.

On the Apple M5 at 864 × 486, the opaque safe changed 81,741 samples across 20 filtered overlaps. With the cutaway, 71 samples differed from the unobstructed crop in the same run. Without multisampling or screen-space anti-aliasing, the respective counts were 80,789 and zero. A difference means the sum of the absolute RGB differences exceeds 0.18 on a 0–1 scale. The filtered count varies slightly between renders. We also check the visible exterior separately so that an invisible hazard cannot pass.

## Finding your player in a crowd

A filled white badge singles out your player when you play on one device by yourself. If several people share the device, local numbers have their own colors and a white outline. Each local fighter or car has a directional arrow. Both seats stay together on a shared car, driver first. The arrow points to a face or turret, even when the tag has to move to the side.

[The paired comparison](markers.csv) covers regular and combined layouts in a rooftop fight, a solo race and a shared race at each of six seeds. Each column uses the same 526,746 placements. The original four-local measurement used the graphics at `1eb5807`. With one local player, the chosen seat is the seed modulo eight, counting from zero. A car counts as local for either occupant.

| Per-frame incidents | Original, four local | Current, four local | Current, one local |
|---|---:|---:|---:|
| Badge over another badge, protected body or outside the play area | 0 | 0 | 0 |
| Offset changed by more than 24 pixels | 6,455 | 6,035 | 6,035 |
| More than 110 pixels to the original anchor | 1,736 | 978 | 978 |
| A line went behind another badge | 26,783 | 152 | 66 |
| A line crossed a face or turret | 36,908 | 193 | 105 |
| Local placements | 262,759 | 262,759 | 80,386 |
| A local line went behind another badge | 7,366 | 23 | 1 |
| A local line crossed a face or turret | 17,818 | 31 | 27 |

A placement is one visible tag on one simulation step. One prolonged obstruction can count several times. The badge test uses rectangles and the connector test uses line centers. Heads and turrets are projected circles with a 2.25 pixel allowance. Sharp changes in pointer direction count where successive directions have a dot product below 0.55. The `route_changes` column restricts that to tags whose offsets moved less than 16 pixels. The arrow check estimates a nine-pixel radius along the end of a local line. Dense packs can still briefly obscure a line or an arrow. These checks do not measure recognition speed. Watch for players who lose their character after a fall or role change during the group test.

Repeat both current columns with the [tracking script](../tests/tracking.gd).

```sh
./tools/godot.sh --headless --path game --script ../tests/tracking.gd -- 582017 790123 920140 152228 528227 319248
./tools/godot.sh --headless --path game --script ../tests/tracking.gd -- --single 582017 790123 920140 152228 528227 319248
```
