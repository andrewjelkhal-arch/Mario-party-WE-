#!/bin/sh
# Render the private gameplay preview with Godot and the game's own score.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
ffmpeg=${FFMPEG_BIN:-ffmpeg}
out="$PWD/build/Capitalist Party - Gameplay.mp4"
# A separate project lets the native highlight export keep its 720p defaults.
cp -R game "$work/game"
cat > "$work/game/override.cfg" <<'SETTINGS'
[display]
window/size/window_width_override=1920
window/size/window_height_override=1080
[movie_writer]
movie_file=""
quality=0.96
SETTINGS
if [ ! -d "$work/game/.godot/imported" ]; then
    ./tools/godot.sh --headless --path "$work/game" --editor --quit
fi
./tools/godot.sh --path "$work/game" --write-movie "$work/source.avi" \
    --fixed-fps 30 --disable-vsync --resolution 1920x1080 --position 40,52 \
    --quit-after 1500 --script "$PWD/tools/reel.gd" -- --booth --tracks "$work" > "$work/render.log" 2>&1 || { cat "$work/render.log"; exit 1; }
cat "$work/render.log"
if grep -Eq 'ERROR:|SCRIPT ERROR' "$work/render.log"; then exit 1; fi
grep -q '1920.*1080 @ 30 FPS' "$work/render.log"
grep -q '^REEL 1326 frames  /  0 errors' "$work/render.log"
# Captions and music follow the same voice cues in this particular render.
dips=$(cat "$work/Music.txt")
"$ffmpeg" -hide_banner -loglevel error -n -i "$work/source.avi" \
    -i game/assets/audio/opening.mp3 -i game/assets/audio/victory.wav -i "$work/Booth.srt" \
    -filter_complex "[0:a]volume=1.35[fx];
      [1:a]volume='0.85-0.38*($dips)':eval=frame,afade=t=out:st=39.52:d=0.6[music];
      [2:a]pan=stereo|c0=c0|c1=c0,volume=0.9,adelay=39700|39700[tail];
      [fx][music][tail]amix=inputs=3:duration=first:normalize=0,
      alimiter=limit=0.83:level=0:latency=1,afade=t=out:st=43.8:d=0.38[mix]" \
    -map 0:v -map '[mix]' -map 3:0 -c:s mov_text -metadata:s:s:0 language=eng \
    -metadata:s:s:0 handler_name="Announcer" -disposition:s:0 0 \
    -vf "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,setparams=range=tv:color_primaries=bt709:color_trc=bt709:colorspace=bt709" \
    -c:v libx264 -crf 17 -preset fast \
    -metadata title="Capitalist Party • Bullion Bay" -movflags +faststart -c:a aac -b:a 192k "$work/final.mp4"
# Read every stream back. A failed or truncated encode keeps the prior movie.
"$ffmpeg" -xerror -nostdin -v error -i "$work/final.mp4" -map 0:v -map 0:a -f null - \
    -map 0:s -f srt "$work/decoded.srt"
cmp "$work/Booth.srt" "$work/decoded.srt"
mv "$work/final.mp4" "$out"
echo "$out"
