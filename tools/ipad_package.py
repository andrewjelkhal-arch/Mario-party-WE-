"""Package a clean unsigned iPad export with offline setup and notices.

Run after tools/ipad.py --verify and tools/export.sh. Does not sign anything,
contact Apple, or include the separate controller integration fixture.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED
import re

from ipad import BUILD, NAME, PACK, ROOT, VERSION
from package import embed


def package():
    project = BUILD / "iPad"
    target = BUILD / "packages"
    target.mkdir(exist_ok=True)
    title = "Capitalist Party " + VERSION + " iPad"
    archive = target / (title + ".zip")
    scheme = NAME + ".xcodeproj"
    pbx = (project / scheme / "project.pbxproj").read_text()
    if any(tag in pbx for tag in ["DevelopmentTeam =", "DEVELOPMENT_TEAM =", "dummy.mm", "UNASSIGNED"]):
        raise ValueError("Package a clean project without signing information or tests")
    if ("MARKETING_VERSION = " + VERSION + ";") not in pbx:
        raise ValueError("Run the current iPad export first")
    # Include only the expected Godot/Xcode outputs from a fresh build.
    resources = ["AccessKit.xcframework", NAME, NAME + ".xcframework", scheme,
                 "Generated.txt", "MoltenVK.xcframework", "PrivacyInfo.xcprivacy"]
    resources.extend(["iphoneos", "iphonesimulator"] if (project / "iphoneos").exists() else [PACK])
    files = {}
    for item in resources:
        source = project / item
        if not source.exists():
            raise FileNotFoundError(source)
        for path in source.rglob("*") if source.is_dir() else [source]:
            if path.is_dir() or "xcuserdata" in path.parts or path.name == ".DS_Store":
                continue
            if path.is_symlink() or path.suffix in (".p12", ".mobileprovision", ".pem", ".key", ".mm"):
                raise ValueError("Unexpected file in iPad export " + path.name)
            files[str(path.relative_to(project))] = path
    if (ROOT / "game/assets/ipad/icon.png").read_bytes() != files[
            NAME + "/Images.xcassets/AppIcon.appiconset/Icon-1024.png"].read_bytes():
        raise ValueError("Incorrect iPad icon")
    setup = (ROOT / "design/ipad-start.html").read_text().replace(
        ">Private playtest<", ">Private playtest " + VERSION + "<")
    setup = re.sub(r'\.\./game/assets/([\w./-]+\.(?:ttf|png))', embed, setup)
    if "../game/" in setup:
        raise ValueError("Unresolved setup dependency")
    notices = (BUILD / "Notices.txt").read_text()
    if "APACHE LICENSE, VERSION 2.0" not in notices:
        raise ValueError("Missing Apache license in notices")
    notices += "\n\nMoltenVK\n  https://github.com/KhronosGroup/MoltenVK\n  Apache-2.0 (above)\n"
    with TemporaryDirectory(dir=target) as tmp:
        result = Path(tmp) / archive.name
        with ZipFile(result, "w", compression=ZIP_DEFLATED, compresslevel=5) as output:
            for name, source in sorted(files.items()):
                output.write(source, title + "/" + name)
            output.writestr(title + "/Start on iPad.html", setup)
            output.writestr(title + "/Notices.txt", notices)
        with ZipFile(result) as saved:
            if saved.testzip() or len(saved.infolist()) != len(files) + 2:
                raise ValueError("Incomplete iPad archive")
        result.replace(archive)
    print("Verified", archive.name, "with", len(files) + 2, "files")


if __name__ == "__main__":
    package()
