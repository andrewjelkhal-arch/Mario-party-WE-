# Checking the replay director

The replay reads public simulation frames from the completed round. A highlight can show an earlier exchange and still include the eventual result. Playback labels these cases “Final result”. An interrupted bookmark has no winner. A normal moment marker selects the first recorded frame showing the event, even at a lower receive rate. Messages such as a gate, counter or exit bonus wait for that frame.

The close rooftop view chooses one angle before the clip starts. It examines three instants near the action from 30 candidate views, favoring clear faces, space between rivals, and a view past the crane. The orbit stays continuous when the player pauses or jumps in time. Wide view and reduced motion bypass the traveling lens. The team camera follows the active scorer when the lead changes. A shared car displays both names. Either partner can fire a pulse and a shot may still be traveling during the handoff.

## Reproduce

Run `npm run test:tracking` for one replay seed plus all live-view suites. Use these two invocations for the larger sample.

```sh
./tools/godot.sh --headless --path game --script ../tests/orbit.gd -- 186536 920140 37001 72598
./tools/godot.sh --headless --path game --script ../tests/orbit.gd -- 48071 69783 525382 1000000 830412
```

Each seed runs rooftop and driving contests on four layouts, in free-for-all, teams and rent duels. The tests use actual actor rigs and camera transforms at 30 frames per second. The close view uses the video-export layout. The two other passes use the in-game controls, wide view or reduced motion. These are geometry checks. A separate render pass checks native and browser recordings.

| Measure | Reference four seeds | Additional five |
|---|---:|---:|
| Replay frames | 82,256 | 102,866 |
| Name plates | 145,183 | 181,582 |
| Shared car tags | 25,998 | 32,436 |
| Name plates intersecting protected boxes | 0 | 0 |
| Active primary subjects missing their tag within 120 ms of the action | 0 of 5,249 | 0 of 5,942 |
| Close rooftop pointer samples through another face area | 0 of 21,661 | 0 of 27,627 |
| Close rooftop faces near another face around the action | 239 of 2,867 | 154 of 3,788 |

The original orbit put two face centers closer than 0.93 projected meters in 480 of 2,862 reference samples near the event. Choosing the angle approximately halved that rate. It is still possible for the fighters to obscure one another. Offstage players can intentionally have no name. The previous pointer crossed another face area in 1,397 of 21,653 reference placements. The new path tries a free edge and disappears behind a foreground face if needed. The check reserves a projected circle around each head center with room for the ink. It does not measure every hair, arm or rotating briefcase.

`tests/highlights.gd` also checks alternate speeds, manually saved plays, dropped connections, marker positions, role changes, sender privacy, final captions, repeated seeks and ensuring that playback cannot change the result.
