"""Prepare an isolated Netlify deployment without uploading any files."""
import argparse
import gzip
from pathlib import Path
import shutil
from package import ROOT, BUILD, WEB, NAME


def stage(dest):
    dest = dest.resolve()
    if dest == ROOT or ROOT in dest.parents:
        raise ValueError("Choose a new folder outside the Git checkout so Netlify finds the server manifest.")
    if dest.exists() and any(dest.iterdir()):
        raise FileExistsError("Use an empty folder. Keep previous deploys until tested.")
    config = ROOT / "server/netlify"
    linux = BUILD / "Linux"
    exe = linux / (NAME + ".x86_64")
    with exe.open("rb") as f:
        header = f.read(20)
        if header[:4] != b"\x7fELF" or header[18:20] != b"\x3e\x00":
            raise ValueError("Expected a Linux x64 release executable")
    public = dest / "public"
    backend = dest / "netlify/server"
    runtime = backend / "runtime"
    public.mkdir(parents=True)
    runtime.mkdir(parents=True)
    for asset in WEB:
        shutil.copy2(BUILD / "Web" / asset, public)
    shutil.copy2(BUILD / "Notices.txt", public)
    for asset in ["robots.txt", "_headers"]:
        shutil.copy2(config / asset, public)
    for asset in ["package.json", "package-lock.json", "netlify.toml"]:
        shutil.copy2(config / asset, dest)
    shutil.copy2(config / "index.mjs", backend)
    (dest / ".gitignore").write_text(".netlify/\nnode_modules/\nnetlify/server/runtime/\n")
    for source, name in [(exe, "party.gz"), (linux / (NAME + ".pck"), "party.pck.gz")]:
        with source.open("rb") as src, (runtime / name).open("wb") as file:
            with gzip.GzipFile(filename="", mode="wb", compresslevel=1, mtime=0, fileobj=file) as output:
                shutil.copyfileobj(src, output)
    print("Prepared web client and private server runtime in", dest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    stage(parser.parse_args().destination)
