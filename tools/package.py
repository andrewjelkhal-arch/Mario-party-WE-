"""Package the private playtest exports together with the offline field guide.

Run from the checkout after ./tools/export.sh. Requires Python 3.9+.
Packages remain local in build/packages. Only explicitly listed files ship.
"""
import base64
import hashlib
import json
import link
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
DEST = BUILD / "packages"
VERSION = json.loads((ROOT / "package.json").read_text())["version"]
NAME = "Capitalist Party"
GAME = {
    "Mac": [NAME + ".app"],
    "Linux": [NAME + ".x86_64", NAME + ".pck"],
    "Windows": [NAME + ".exe", NAME + ".pck"],
}
WEB = ["index.html", "index.js", "index.wasm", "index.pck", "index.icon.png",
       "index.apple-touch-icon.png", "index.png", "index.audio.worklet.js",
       "index.audio.position.worklet.js"]


def verify():
    if link.STAMP.is_file():
        link.verify()
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", VERSION):
        raise ValueError("Invalid version")
    if f'config/version="{VERSION}"' not in (ROOT / "game/project.godot").read_text():
        raise ValueError("Package and game versions disagree")
    mac = BUILD / "Mac" / GAME["Mac"][0]
    info = plistlib.loads((mac / "Contents/Info.plist").read_bytes())
    if info.get("CFBundleShortVersionString") != VERSION:
        raise ValueError("Please rebuild the application")
    if sys.platform == "darwin":
        subprocess.run(["codesign", "--verify", "--deep", "--strict", str(mac)], check=True)
    # Detect stale exports without requiring equal PCKs across targets.
    sources = [p for p in (ROOT / "game").rglob("*") if p.is_file() and
               ".godot" not in p.parts and p.suffix in (".gd", ".gdshader", ".tscn",
               ".png", ".ttf", ".mp3", ".ogg", ".wav", ".godot", ".html", ".tres", ".res", ".import", ".cfg")]
    latest = max(p.stat().st_mtime for p in sources)
    if link.STAMP.is_file():
        for os_name, item in (("Mac", mac / "Contents/Resources"), ("Linux", BUILD / "Linux"), ("Windows", BUILD / "Windows")):
            if (item / (NAME + ".pck")).stat().st_mtime + 2 < link.STAMP.stat().st_mtime:
                raise ValueError(f"Re-export {os_name} with the latest browser link")
    packs = [mac / "Contents/Resources" / (NAME + ".pck"), BUILD / "Web/index.pck"]
    packs.extend(BUILD / os_name / (NAME + ".pck") for os_name in ("Linux", "Windows"))
    for pack in packs:
        if pack.stat().st_size < 1_000_000 or pack.stat().st_mtime + 2 < latest:
            raise ValueError(f"Export missing or older than game sources: {pack}")
    for platform in GAME:
        for item in GAME[platform]:
            if not (BUILD / platform / item).exists():
                raise FileNotFoundError(item)


def embed(match):
    file = ROOT / "game/assets" / match.group(1)
    mime = {".png": "image/png", ".ttf": "font/ttf"}[file.suffix]
    return f"data:{mime};base64," + base64.b64encode(file.read_bytes()).decode("ascii")


def guide():
    page = (ROOT / "design/start.html").read_text()
    page = page.replace("playtest.html", "Playtest%20Scorecard.html")
    page = page.replace("pacing.html", "Match%20Timing.html")
    page = page.replace("../server/README.md", "server/README.md")
    page = page.replace("PRIVATE PLAYTEST", "PRIVATE PLAYTEST &nbsp; " + VERSION)
    return re.sub(r'\.\./game/assets/([\w./-]+\.(?:ttf|png))', embed, page)


def shared(dest):
    (dest / "Start Here.html").write_text(guide())
    shutil.copy2(ROOT / "design/playtest.html", dest / "Playtest Scorecard.html")
    shutil.copy2(ROOT / "design/pacing.html", dest / "Match Timing.html")
    shutil.copy2(BUILD / "Notices.txt", dest)
    if link.STAMP.is_file():
        with (dest / "Notices.txt").open("a") as note:
            note.write("\n\n" + (link.OUTPUT / "Notices.txt").read_text())
    server = dest / "server"
    web = server / "Web"
    web.mkdir(parents=True)
    for file in ("start.mjs", "README.md"):
        shutil.copy2(ROOT / "server" / file, server)
    for file in WEB:
        shutil.copy2(BUILD / "Web" / file, web)


def copy_game(os_name, dest):
    if link.STAMP.is_file():
        shutil.copy2(link.binary(os_name), dest / "server" / link.name(os_name))
    for item in GAME[os_name]:
        src = BUILD / os_name / item
        if src.is_dir():
            shutil.copytree(src, dest / item, ignore=shutil.ignore_patterns(".DS_Store"))
        else:
            shutil.copy2(src, dest)
    suffix = {"Mac": "command", "Linux": "sh", "Windows": "cmd"}[os_name]
    script = "Browser playtest." + suffix
    template = ROOT / "server" / ("Browser playtest.command" if suffix == "sh" else script)
    target = dest / "server" / script
    if os_name == "Windows":
        target.write_bytes(template.read_text().replace("\n", "\r\n").encode("ascii"))
    else:
        shutil.copy2(template, target)


def package(folder, target):
    with zipfile.ZipFile(target, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for path in sorted(folder.rglob("*")):
            if path.is_symlink():
                raise ValueError(f"Unexpected symlink in export {path.name}")
            if path.is_file() and path.name != ".DS_Store":
                z.write(path, path.relative_to(folder.parent))
    with zipfile.ZipFile(target) as z:
        failed = z.testzip()
        if failed:
            raise ValueError(f"Archive verification failed for {failed}")
    digest = hashlib.sha256(target.read_bytes()).hexdigest()
    print(f"Verified {target.name} ({target.stat().st_size / 1048576:.1f} MiB)", flush=True)
    return digest + "  " + target.name + "\n"


def main():
    verify()
    DEST.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=DEST) as stage:
        temp = Path(stage)
        common = temp / "common"
        common.mkdir()
        shared(common)
        sums = ""
        archives = []
        for platform in GAME:
            base = f"{NAME} {VERSION} {platform}"
            folder = temp / base
            shutil.copytree(common, folder)
            copy_game(platform, folder)
            target = temp / (base + ".zip")
            sums += package(folder, target)
            archives.append(target)
        for file in archives:
            file.replace(DEST / file.name)
        (DEST / "SHA256SUMS.txt").write_text(sums)
        for file in ("Start Here.html", "Playtest Scorecard.html", "Match Timing.html"):
            shutil.copy2(common / file, DEST)


if __name__ == "__main__":
    main()
