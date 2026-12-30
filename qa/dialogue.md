# Can you hear the house?

The softest lines were difficult to hear over the board music. The announcer now uses small level adjustments on 21 of 40 original clips. Each one still responds to the same volume setting. The mix lowers music and effects promptly when a voice starts. It brings them back after the line ends, even if a short caption stays up for reading.

| In-game output | Before | After |
|---|---:|---:|
| Voice only, full volume, integrated range | −23.0 to −15.2 LUFS | −19.2 to −16.7 LUFS |
| Standard deviation, voice only | 1.52 | 0.54 |
| Highest voice-only true peak | −2.7 dBTP | −1.7 dBTP |
| Default voice and board music, integrated range | −25.6 to −21.9 LUFS | −24.7 to −22.1 LUFS |
| Standard deviation, default mix | 0.95 | 0.63 |
| Highest mixed true peak | −6.6 dBTP | −6.1 dBTP |

[Before](dialogue-before.csv) and [after](dialogue.csv) come from the engine's stereo output. Each call has a three-second window. The second pass uses the opening music at 61 and voice at 65. Its music-only lead-in measured −25.8 LUFS. No gameplay effects play in this diagnostic. Short phrases, music and pauses all influence integrated loudness. This check cannot predict local speaker quality or intelligibility during a busy match.

The [announcer tests](../tests/announcer.gd) also cover pausing speech with a couch game, changing voice levels mid-line, enabling captions mid-sentence, muting while keeping text, and avoiding a drop in music when speech is turned back on during a silent caption.

Run the following from the project root. FFmpeg needs its ebur128 filter. Set `FFMPEG_BIN` to the local binary if needed.

```sh
mkdir -p build
./tools/godot.sh --path game --write-movie "$PWD/build/dialogue.avi" --fixed-fps 30 --disable-vsync --quit-after 7820 --script ../tests/dialogue.gd > build/dialogue.log 2>&1
python3 tools/dialogue.py build/dialogue.avi build/dialogue.log > build/dialogue.csv
```
