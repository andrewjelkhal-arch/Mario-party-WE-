"""Build the optional private browser link. Requires Go 1.25+ and a Web export.

All dependencies are vendored. No accounts, installation or fetching required.
Run before the desktop exports to include the helper and Web digests in them.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "server/link"
BUILD = ROOT / "build"
OUTPUT = BUILD / "Link"
STAMP = ROOT / "game/web/local-host.json"
WEB = ["index.html", "index.js", "index.wasm", "index.pck", "index.icon.png",
       "index.apple-touch-icon.png", "index.png", "index.audio.worklet.js",
       "index.audio.position.worklet.js"]
PLATFORMS = {"macOS": "Mac", "Linux": "Linux", "Windows": "Windows"}
GO = os.getenv("GO_BIN", "go")


def name(target):
    return "Party Link.exe" if target == "Windows" else "Party Link"


def digest(file):
    return hashlib.sha256(file.read_bytes()).digest()


def content():
    return hashlib.sha256(b"".join(digest(BUILD / "Web" / f) for f in sorted(WEB))).hexdigest()


def run(*args, **env):
    subprocess.run(args, cwd=SRC, check=True, env={**os.environ, "GOTOOLCHAIN": "local",
                   "GOPROXY": "off", **env})


def binary(target):
    return OUTPUT / target / name(target)


def compile_for(platform, arch, dest):
    flags = "-s -w -buildid="
    if platform == "windows":
        flags += " -H=windowsgui"
    run(GO, "build", "-mod=vendor", "-buildvcs=false", "-trimpath",
        "-ldflags", flags, "-o", dest, ".", GOOS=platform, GOARCH=arch, CGO_ENABLED="0")


def build(target):
    dest = binary(target)
    dest.parent.mkdir(parents=True, exist_ok=True)
    print("Building desktop room helper for", target, flush=True)
    if target == "Mac":
        if sys.platform != "darwin":
            raise RuntimeError("A Mac with lipo and codesign is required for the universal helper")
        arches = ("amd64", "arm64")
        parts = [OUTPUT / ("mac-" + arch) for arch in arches]
        for arch, file in zip(arches, parts):
            compile_for("darwin", arch, file)
        run("lipo", "-create", *parts, "-output", dest)
        run("codesign", "--force", "--sign", "-", "--timestamp=none", dest)
        run("codesign", "--verify", "--strict", dest)
    else:
        compile_for(target.lower(), "amd64", dest)
    return digest(dest).hex()


def local_target():
    return {"darwin": "Mac", "linux": "Linux", "win32": "Windows"}.get(sys.platform)


def check_local():
    target = local_target()
    if not target:
        raise SystemExit("Party Link tests need a desktop build on macOS, Linux or Windows")
    try:
        manifest = json.loads(STAMP.read_text())
        if content() != manifest["web"]:
            raise RuntimeError("The Web files changed after the helper was built")
        key = next(key for key, item in PLATFORMS.items() if item == target)
        if digest(BUILD / name(target)).hex() != manifest.get(key):
            raise RuntimeError("The local helper differs from the one in the desktop build")
    except (OSError, ValueError, RuntimeError, TypeError, KeyError) as error:
        raise SystemExit(f"Party Link needs a matching local build. {error}.\n"
                         f"Run ./tools/export.sh Browser && python3 tools/link.py {target}") from None


def verify():
    manifest = json.loads(STAMP.read_text())
    if content() != manifest["web"]:
        raise RuntimeError("Rebuild the browser link after exporting the matching Web build")
    latest = max(p.stat().st_mtime for p in SRC.rglob("*") if p.is_file() and
                 (p.suffix == ".go" or p.name in ["go.mod", "go.sum", "modules.txt"]))
    for os_name, target in PLATFORMS.items():
        file = binary(target)
        if file.stat().st_mtime + 2 < latest or digest(file).hex() != manifest.get(os_name):
            raise RuntimeError(f"Rebuild {target} helper and desktop before packaging")
    if not (OUTPUT / "Notices.txt").is_file():
        raise RuntimeError("Missing license for the browser helper")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("targets", nargs="*", help="any of Mac, Linux or Windows (default all)")
    parser.add_argument("--check-local", action="store_true", help="verify this machine's test bundle without compiling")
    args = parser.parse_args()
    if args.check_local:
        return check_local()
    chosen = args.targets or list(PLATFORMS.values())
    if set(chosen) - set(PLATFORMS.values()):
        raise ValueError("Unknown build target")
    mark = {"web": content()}
    OUTPUT.mkdir(parents=True, exist_ok=True)
    run(GO, "test", "-mod=vendor", "-timeout", "45s", "./...")
    run(GO, "vet", "-mod=vendor", "./...")
    for os_name, target in PLATFORMS.items():
        if target in chosen:
            mark[os_name] = build(target)
    native = local_target()
    if native in chosen:
        shutil.copy2(binary(native), BUILD / name(native))
    goroot = Path(subprocess.check_output([GO, "env", "GOROOT"], cwd=SRC, text=True).strip())
    notices = ["Party Link", "Go runtime and standard library", (goroot / "LICENSE").read_text(),
               "QR encoder, rsc.io/qr v0.2.0", (SRC / "vendor/rsc.io/qr/LICENSE").read_text()]
    (OUTPUT / "Notices.txt").write_text("\n\n".join(notices))
    stamp = json.dumps(mark, sort_keys=True) + "\n"
    if not STAMP.exists() or STAMP.read_text() != stamp:
        STAMP.write_text(stamp)
    print("Browser bundle verified. Export matching desktop builds.")


if __name__ == "__main__":
    main()
