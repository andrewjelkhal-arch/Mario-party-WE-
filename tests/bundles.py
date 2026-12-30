"""Check the actual private downloads without executing the Windows or Linux builds."""
from hashlib import sha256
import json
from pathlib import Path
import plistlib
import stat
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from package import BUILD, DEST, GAME, NAME, VERSION, WEB, guide
import link


def check(ok, why):
    if not ok:
        raise ValueError(why)


def contents(os_name):
    """Expected files from the last build, content hashes and executable bits."""
    wanted = {}
    programs = set()

    def take(path, source):
        wanted[str(path)] = sha256(source if isinstance(source, bytes) else source.read_bytes()).digest()

    for name in GAME[os_name]:
        base = BUILD / os_name
        src = base / name
        if src.is_dir():
            for child in src.rglob("*"):
                if child.is_file() and child.name != ".DS_Store":
                    take(child.relative_to(base), child)
        else:
            take(name, src)
    if os_name == "Mac":
        programs.add(NAME + ".app/Contents/MacOS/" + NAME)
    elif os_name == "Linux":
        programs.add(NAME + ".x86_64")
    for file in WEB:
        take("server/Web/" + file, BUILD / "Web" / file)
    for file in ["README.md", "start.mjs"]:
        take("server/" + file, ROOT / "server" / file)
    take("Start Here.html", guide().encode())
    take("Match Timing.html", ROOT / "design/pacing.html")
    take("Playtest Scorecard.html", ROOT / "design/playtest.html")
    notices = (BUILD / "Notices.txt").read_bytes()
    if link.STAMP.is_file():
        notices += b"\n\n" + (link.OUTPUT / "Notices.txt").read_bytes()
        companion = "server/" + link.name(os_name)
        take(companion, link.binary(os_name))
        if os_name != "Windows":
            programs.add(companion)
    take("Notices.txt", notices)
    launcher = "server/Browser playtest."
    if os_name == "Windows":
        take(launcher + "cmd", (ROOT / (launcher + "cmd")).read_text().replace("\n", "\r\n").encode("ascii"))
    else:
        dest = launcher + ("command" if os_name == "Mac" else "sh")
        take(dest, ROOT / (launcher + "command"))
        programs.add(dest)
    return wanted, programs


def verify(folder):
    sums = {}
    for line in (folder / "SHA256SUMS.txt").read_text().splitlines():
        digest, file = line.split("  ", 1)
        check(file not in sums, "duplicate manifest entry")
        sums[file] = digest

    for system in GAME:
        expected, executables = contents(system)
        label = f"{NAME} {VERSION} {system}"
        archive = folder / (label + ".zip")
        check(sha256(archive.read_bytes()).hexdigest() == sums.get(archive.name), archive.name)
        with ZipFile(archive) as zipped:
            entries = zipped.infolist()
            check(len(entries) == len(expected), label + " file count")
            for entry in entries:
                file = entry.filename.removeprefix(label + "/")
                check(file != entry.filename and file in expected, entry.filename)
                mode = entry.external_attr >> 16
                check(stat.S_ISREG(mode), "not a regular file " + file)
                check(file not in executables or mode & stat.S_IXUSR, "not executable " + file)
                data = zipped.read(entry)
                check(sha256(data).digest() == expected.pop(file), "mismatch " + file)
                if file.endswith("Info.plist"):
                    check(plistlib.loads(data)["CFBundleShortVersionString"] == VERSION, label)
                if file.endswith(".exe"):
                    check(data[:2] == b"MZ", file)
                if file in executables and file != "server/Browser playtest.sh" and system == "Linux":
                    check(data[:4] == b"\x7fELF" and data[4] == 2 and data[18:20] == b"\x3e\x00", file)
            check(not expected, label + " missing files")
        print(f"PASS {system} / {len(entries)} files compared / modes, contents, version and manifest")


if __name__ == "__main__":
    verify(Path(sys.argv[1]) if len(sys.argv) > 1 else DEST)
