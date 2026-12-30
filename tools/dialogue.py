"""Measure all game voice calls in the Movie Maker capture from tests/dialogue.gd."""
import argparse
import csv
import os
import re
import statistics
import subprocess
import sys
from pathlib import Path

RATE = 48000
SECOND = RATE * 2 * 4  # Stereo 32-bit floats.
FFMPEG = os.environ.get("FFMPEG_BIN", "ffmpeg")


def measure(samples):
    if len(samples) != SECOND * 3:
        raise ValueError("Incomplete three-second cue")
    command = [
        FFMPEG, "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
        "-af", "ebur128=peak=true:framelog=verbose", "-f", "null", "-",
    ]
    log = subprocess.run(command, input=samples, capture_output=True, check=True).stderr.decode()
    return [float(re.search(key + r":\s*([-.\d]+)", log).group(1)) for key in ("I", "Peak")]


def capture(movie, tags):
    command = [
        FFMPEG, "-nostdin", "-v", "error", "-i", str(movie), "-vn", "-f", "f32le", "-ac", "2",
        "-ar", str(RATE), "-",
    ]
    with subprocess.Popen(command, stdout=subprocess.PIPE) as decoder:
        try:
            decoder.stdout.read(SECOND)
            voice = [measure(decoder.stdout.read(SECOND * 3)) for _ in tags]
            baseline = measure(decoder.stdout.read(SECOND * 3))
            mix = [measure(decoder.stdout.read(SECOND * 3)) for _ in tags]
            trailing = len(decoder.stdout.read())
        except BaseException:
            decoder.kill()
            raise
        if decoder.wait() or trailing > SECOND // 5:
            raise ValueError("Unexpected audio duration or decoder failure")
    return voice, baseline, mix


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("movie", type=Path)
    parser.add_argument("log", type=Path)
    args = parser.parse_args()
    log = args.log.read_text()
    tags = re.search(r"^VOICES (.*)$", log, re.M).group(1).split(",")
    if len(set(tags)) != 40 or "DIALOGUE 80 calls, 0 errors" not in log or "ERROR:" in log:
        raise ValueError("Check the engine log for missing or repeated voice calls")
    voice, baseline, mix = capture(args.movie, tags)
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["tag", "loudness", "peak", "mixed", "mixed_peak"])
    for tag, solo, paired in zip(tags, voice, mix):
        writer.writerow([tag, *solo, *paired])
    for name, values in [("voice", voice), ("mixed", mix)]:
        levels, peaks = zip(*values)
        print(f"{name} {min(levels):.1f} to {max(levels):.1f} LUFS, "
              f"SD {statistics.stdev(levels):.2f}, peak {max(peaks):.1f} dBTP", file=sys.stderr)
        if max(peaks) >= -0.5 or max(levels) - min(levels) > 5.0:
            raise ValueError(f"Check {name} peaks or loudness range")
    print(f"Music reference {baseline[0]:.1f} LUFS", file=sys.stderr)


if __name__ == "__main__":
    main()
