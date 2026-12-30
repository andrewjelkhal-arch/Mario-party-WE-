"""Create the private iPad project, without credentials, provisioning or upload.

Use with matching Godot iOS templates. An optional simulator archive adds
Apple silicon Simulator support when the stock 4.8 slice is x86_64 only.
See design/ipad.md for the exact build procedure.
"""
import argparse
import filecmp
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
TOOLS = Path(os.environ.get("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer"))
LIPO = TOOLS / "Toolchains/XcodeDefault.xctoolchain/usr/bin/lipo"
NAME = "CapitalistParty"
PACK = NAME + ".pck"
VERSION = json.loads((ROOT / "package.json").read_text())["version"]


def export(game, folder, preset, kind="release"):
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / (PACK if kind == "pack" else NAME + ".ipa")
    result = subprocess.run([ROOT / "tools/godot.sh", "--headless", "--path", game,
                             "--export-" + kind, preset, target], cwd=ROOT, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode or "ERROR:" in result.stdout or not (folder / PACK).is_file():
        raise RuntimeError("Godot export failed\n" + result.stdout[-3200:])


def architectures(archive):
    return subprocess.check_output([LIPO, "-archs", archive], text=True).split()


def simulator(project, additional):
    lib = next((project / (NAME + ".xcframework")).glob("ios-*-simulator/libgodot.a"))
    if "arm64" not in architectures(lib):
        if not additional:
            return False
        if architectures(additional) != ["arm64"]:
            raise ValueError("Expected a thin arm64 iOS simulator library")
        combined = lib.with_suffix(".universal")
        subprocess.run([LIPO, "-create", lib, additional, "-output", combined], check=True)
        combined.replace(lib)
    return True


def clean_project(folder, with_sim):
    # Godot requires a team to export even an unsigned Xcode project. Never
    # present a placeholder as a real team or archive signing identity.
    pbx = folder / (NAME + ".xcodeproj/project.pbxproj")
    data = re.sub(r"^[ \t]*(?:DEVELOPMENT_TEAM|DevelopmentTeam) = UNASSIGNED;\n",
                  "", pbx.read_text(), flags=re.M)
    data = data.replace('CODE_SIGN_IDENTITY = "Apple Distribution";',
                        'CODE_SIGN_IDENTITY = "Apple Development";')
    if "UNASSIGNED" in data or 'TARGETED_DEVICE_FAMILY = "2";' not in data or (
            "MARKETING_VERSION = " + VERSION + ";") not in data:
        raise ValueError("Review the iPad export preset")
    if with_sim:
        # Each platform bundles exactly one pack. Device uses Metal while
        # the 4.8 simulator library only implements Compatibility (GLES).
        reference = 'path = "' + PACK + '";'
        if data.count(reference) != 1:
            raise ValueError("Unexpected Xcode resource layout")
        data = data.replace(reference, 'path = "$(PLATFORM_NAME)/' + PACK + '";')
    pbx.write_text(data)
    options = folder / NAME / "export_options.plist"
    if options.exists():
        options.unlink()  # No distribution workflow in this private project.
    info = folder / NAME / (NAME + "-Info.plist")
    properties = plistlib.loads(info.read_bytes())
    for key in ["NSCameraUsageDescription", "NSPhotoLibraryUsageDescription", "NSMicrophoneUsageDescription"]:
        if not properties.get(key):
            properties.pop(key, None)
    for key in ["GCSupportsControllerUserInteraction", "GCSupportedGameControllers",
                "NSLocalNetworkUsageDescription", "UISupportedInterfaceOrientations~ipad"]:
        if not properties.get(key):
            raise ValueError("Missing iPad metadata " + key)
    info.write_bytes(plistlib.dumps(properties))
    for framework in folder.glob("libgodot_camera.visionos.*.xcframework"):
        if framework.name not in data:
            shutil.rmtree(framework)


def check(folder, sdk, with_sim, config="Release"):
    platform = "iOS Simulator" if sdk == "iphonesimulator" else "iOS"
    derived = BUILD / ("Derived-" + folder.name)
    log = BUILD / (folder.name + "-" + sdk + "-" + config + ".log")
    with log.open("w") as stream:
        result = subprocess.run([TOOLS / "usr/bin/xcodebuild", "-project", NAME + ".xcodeproj",
                                 "-scheme", NAME, "-configuration", config, "-sdk", sdk, "-destination",
                                 "generic/platform=" + platform, "-derivedDataPath", derived,
                                 "-disableAutomaticPackageResolution", "ARCHS=arm64", "DEVELOPMENT_TEAM=",
                                 "CODE_SIGNING_ALLOWED=NO", "CODE_SIGNING_REQUIRED=NO", "build"], cwd=folder,
                                stdout=stream, stderr=subprocess.STDOUT)
    if result.returncode:
        raise RuntimeError("Xcode build failed. See " + str(log))
    app = derived / "Build/Products" / (config + "-" + sdk) / (NAME + ".app")
    info = plistlib.loads((app / "Info.plist").read_bytes())
    if info["UIDeviceFamily"] != [2] or info["CFBundleShortVersionString"] != VERSION:
        raise ValueError("Unexpected iPad device family or version")
    if not info.get("GCSupportsControllerUserInteraction") or not info.get("NSLocalNetworkUsageDescription"):
        raise ValueError("Missing input or LAN metadata in built app")
    expected = (folder / sdk if with_sim else folder) / PACK
    if not filecmp.cmp(expected, app / PACK, shallow=False) or architectures(app / NAME) != ["arm64"]:
        raise ValueError("Unexpected iPad architecture or pack")
    print("Verified", config, sdk, VERSION, "arm64", flush=True)


def build(additional, verify):
    BUILD.mkdir(exist_ok=True)
    destination = BUILD / "iPad"
    with TemporaryDirectory(dir=BUILD) as temp:
        project = Path(temp) / "iPad"
        export(ROOT / "game", project, "iPad")
        with_sim = simulator(project, additional)
        if with_sim:
            (project / "iphoneos").mkdir()
            (project / PACK).rename(project / "iphoneos" / PACK)
            export(ROOT / "game", project / "iphonesimulator", "iPad Simulator", "pack")
        clean_project(project, with_sim)
        if destination.exists():
            if destination.is_symlink() or not (destination / "Generated.txt").is_file():
                raise FileExistsError("Move the existing build/iPad project aside first")
            destination.rename(Path(temp) / "previous")
        (project / "Generated.txt").write_text(
            "Capitalist Party " + VERSION + " • Personal playtest\n"
            "Open CapitalistParty.xcodeproj in Xcode. For a physical iPad, select the "
            "CapitalistParty target, Signing & Capabilities and your own Team. "
            "Use a unique bundle identifier if needed. Select your iPad and press Run.\n"
            + ("Includes an Apple silicon simulator slice. Use a real iPad for performance tests.\n"
               if with_sim else "Device project. Apple silicon simulator library missing.\n"))
        project.rename(destination)
    print("Unsigned Xcode project", destination, flush=True)
    if verify:
        check(destination, "iphoneos", with_sim)
        if with_sim:
            check(destination, "iphonesimulator", True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sim-library", type=Path, help="Additional Godot arm64 iOS simulator archive")
    parser.add_argument("--verify", action="store_true", help="Run unsigned Xcode builds")
    args = parser.parse_args()
    build(args.sim_library, args.verify)
