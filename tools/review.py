"""Build the offline audit page alongside the private videos and player kit."""
import argparse
import base64
import csv
import json
import os
from pathlib import Path
import re
import subprocess
from package import ROOT, VERSION, embed


def opportunities():
    values = {}
    with (ROOT / "qa/opportunities.csv").open(newline="") as stream:
        for row in csv.DictReader(stream):
            if row["policy"] not in ("before", "current"):
                continue
            key = row["seats"] + "-" + row["duo"]
            if key in values and values[key]["games"] != int(row["games"]):
                raise ValueError("Mismatched samples")
            group = values.setdefault(key, {"games": int(row["games"])})
            group[row["policy"]] = int(row["misses"])
            if row["policy"] == "current":
                group.update({k: int(row[k]) for k in ("unvisited", "unchallenged", "overflow", "turns", "waits", "openings")})
                if sum(group[k] for k in ("unvisited", "unchallenged", "overflow")) != group["current"]:
                    raise ValueError("Miss categories do not sum")
    if set(values) != {f"{n}-{d}" for n in (4, 6, 8) for d in range(2)}:
        raise ValueError("Incomplete comparison")
    for value in values.values():
        if value["before"] <= value["current"]:
            raise ValueError("Check the audit headline against new results.")
    return values


def stress():
    samples = [[], []]
    with (ROOT / "qa/clock-stress.csv").open(newline="") as stream:
        for row in csv.DictReader(stream):
            samples[int(row["duo"])].append(int(row["seconds"]))
    if any(len(s) != 96 or min(s) <= 2700 for s in samples):
        raise ValueError("Recheck the conclusion that every last-tick match exceeded 45 minutes.")
    return [max(s) for s in samples]


def captions(movie: Path):
    # Some browsers can play the MP4 but cannot display its mov_text stream.
    # Read it directly so the offline WebVTT cues match the supplied recording.
    vtt = subprocess.check_output([
        os.environ.get("FFMPEG_BIN", "ffmpeg"), "-nostdin", "-loglevel", "error",
        "-i", str(movie), "-map", "0:s:0", "-f", "webvtt", "-",
    ])
    if not vtt.startswith(b"WEBVTT") or vtt.count(b" --> ") != 8:
        raise ValueError("Expected eight announcer calls in the gameplay video")
    return "data:text/vtt;base64," + base64.b64encode(vtt).decode("ascii")


def render(folder: Path):
    page = (ROOT / "design/review.html.in").read_text()
    if VERSION not in ("0.5.0", "0.5.1", "0.5.2"):
        raise ValueError("Refresh the measured results for the new release.")
    page = page.replace("@VERSION@", VERSION)
    page = page.replace("@LANDLORDS@", json.dumps(opportunities(), separators=(",", ":")))
    page = page.replace("@STRESS@", json.dumps(stress()))
    for link in re.findall(r'(?:href|src)="([^"]+)"', page):
        if link.startswith(("#", "../game/")):
            continue
        if not (folder / link.replace("%20", " ")).is_file():
            raise FileNotFoundError(link)
    page = page.replace("@CAPTIONS@", captions(folder / "Gameplay.mp4"))
    page = re.sub(r'\.\./game/assets/([\w./-]+\.(?:ttf|png))', embed, page)
    target = folder / "Audit.html"
    target.write_text(page, encoding="utf-8")
    print(f"Created {target} / six seat comparisons and 192 stress runs")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder", type=Path)
    render(p.parse_args().folder)
