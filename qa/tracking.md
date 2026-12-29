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

That reference comparison predates the randomized starting marks and the new zoom. The [current measurements](tracking-zoom.csv) follow each animated head in the current camera transform and protect a projected rectangle through the lower torso. At the end of a fight the field of view falls to about 26° instead of 33°. Reduced motion stays fixed at the original 39.59°. The scoreboard, knockout feed and expanded automatic handoff sign now have dedicated exclusion areas.

Across 175,706 placements, there were no tag intersections, body rectangle hits or out-of-bounds labels. There were 1,859 jumps and 190 long offsets. Counts differ from the original comparison because seats can start in different positions and the last frame before a player returns no longer shows a label for an invisible fighter. The final figures use the same two seeds and the same 12 layouts as the reference. To repeat, run `npm run test:tracking`.
