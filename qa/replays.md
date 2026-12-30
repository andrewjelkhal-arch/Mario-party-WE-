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

## Keeping a play

Use **Keep replay** to store up to eight plays on this device. The in-memory reel holds up to five manual bookmarks and the best uncovered clip from each sport. The browser combines those with local keeps, shows each one once and never silently evicts a saved play. A separate confirmation removes the local game data. Video exports are independent. Replays in a browser require persistent site storage. The same browser profile and site origin, including port, must be available later.

The file contains seat portraits, a course recipe, a selected moment, the observed public frames and the outcome when known. The reader checks the local file length, integrity digest, version, cast, sides, course, index ranges, event types and sample continuity before restoring a shot. The renderer recreates the course from the seed. It never loads the stored match engine or a scene tree. A digest detects accidental corruption. It does not prove who made the file. An unreadable file stays in place. Keep video copies for long-term use since the save format may change in a future build.

- [Round-trip and file tests](../tests/kept.gd) cover 69 cuts and 9,074 individually compared frames with 27,731 checks across all courses, duels, alternate sample rates, interrupted footage and unreadable files. The largest tested payload was 204,176 bytes. Each file has a 1 MiB payload ceiling.
- [Input tests](../tests/library.gd) cover one to sixteen clips, controller navigation, touch, window closure, unavailable storage, cancel and remove, returning to the same match and keeping the current reel distinct from older saves. The full run exercised 208 controls, 14,252 text draws and 634 checks. Both tests use dedicated temporary directories.
- [Desktop render checks](../tests/export.gd) exercise the native movie writer. On the test Mac, three advanced-course clips exported at 1280 × 720 and 30 fps. They lasted 7.83, 7.27 and 13.13 seconds at automatic, normal and half speed. Decoding each entire file found audio and no black interval of at least 140 ms.
- [Browser test](../tests/webclip.cjs) runs a practice game, bookmarks live action, keeps it, reloads the page, chooses it in Browse, cancels a first recording and downloads a second. A separate player opens the resulting file and seeks 62% into it. Browser recording uses wall time and can slow down under load.

## Recording quality in the 0.5.0 browser build

The exported Web player was served on loopback and tested in temporary browser profiles on the M5 Mac. Each 960 × 540 recording below came from a separate practice session. A seek test alone can pass even on a very choppy recording. The accelerated Chromium runs therefore also measured playback through the end in a second muted player.

| Renderer and sport | Seconds | Decoded frames | During playback |
|---|---:|---:|---|
| Chromium with Metal, Hostile Takeover | 8.504 | 254 | 0 dropped |
| Chromium with Metal, Gem Rush | 8.501 | 254 | 3 dropped |
| Chromium with Metal, Two-Seater | 8.504 | 253 | 0 dropped |
| Chromium software, Hostile Takeover | 8.502 | 52 | Seek checked |
| Chromium software, Gem Rush | 8.501 | 135 | Seek checked |
| WebKit, Two-Seater | 8.473 | 250 | Seek checked |

FFmpeg decoded all six WebMs with VP8 video and stereo Opus audio. No black interval lasting at least 140 ms was detected at the tested thresholds. Dropped frames in the table refer to the second player, separate from frames missing at capture time. These are single observations. The browser asks for 30 fps, but a slow renderer may supply far fewer pictures. For reliable 30 fps footage, play on desktop and use the fixed-step AVI exporter. A browser bookmark is local to the browser that kept it.

Use [the package commands](README.md#private-package-checks) to repeat. For example, check the downloaded file with

```sh
ffmpeg -xerror -hide_banner -nostats -i clip.webm -vf blackdetect=d=0.14:pix_th=0.06:pic_th=0.98 -af volumedetect -f null -
```
