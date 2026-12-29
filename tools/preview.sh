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
    --quit-after 1500 --script "$PWD/tools/reel.gd" -- --booth > "$work/render.log" 2>&1 || { cat "$work/render.log"; exit 1; }
cat "$work/render.log"
if grep -Eq 'ERROR:|SCRIPT ERROR' "$work/render.log"; then exit 1; fi
grep -q '1920.*1080 @ 30 FPS' "$work/render.log"
grep -q '^REEL 1326 frames  /  0 errors' "$work/render.log"
# Short dips leave a little room for the voiceover without hard edits.
dips=0
for range in 0:2.19 11.5:13.27 20.72:22.5 25.12:27.24 28.76:30.51 32.7:34.44 36.75:38.93; do
    dips="$dips+clip(min((t-${range%:*})*9,(${range#*:}-t)*5),0,1)"
done
"$ffmpeg" -hide_banner -loglevel error -n -i "$work/source.avi" \
    -i game/assets/audio/opening.mp3 -i game/assets/audio/victory.wav \
    -filter_complex "[0:a]volume=1.35[fx];
      [1:a]volume='0.85-0.38*($dips)':eval=frame,afade=t=out:st=39.52:d=0.6[music];
      [2:a]pan=stereo|c0=c0|c1=c0,volume=0.9,adelay=39700|39700[tail];
      [fx][music][tail]amix=inputs=3:duration=first:normalize=0,
      alimiter=limit=0.93:level=0:latency=1,afade=t=out:st=43.8:d=0.38[mix]" \
    -map 0:v -map '[mix]' -c:v libx264 -crf 17 -preset fast -pix_fmt yuv420p \
    -metadata title="Capitalist Party • Bullion Bay" -movflags +faststart -c:a aac -b:a 192k "$work/final.mp4"
mv "$work/final.mp4" "$out"
echo "$out"
