"""Assemble an isolated iOS Simulator input test. Never modify the release."""
import shutil
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "tools"))
import ipad


def prepare():
    source = ipad.BUILD / "iPad"
    if not (source / "iphonesimulator" / ipad.PACK).exists():
        raise RuntimeError("Build the dual-platform iPad project first")
    with TemporaryDirectory(dir=ipad.BUILD) as staging:
        game = Path(staging) / "game"
        shutil.copytree(ipad.ROOT / "game", game)
        shutil.copy2(HERE / "controller.gd", game)
        prefs = game / "project.godot"
        prefs.write_text(prefs.read_text().replace("[application]", "[application]\nrun/flush_stdout_on_print=true"))
        main = game / "main.gd"
        entry = 'if "--test-controller" in args:\n\t\tawait preload("res://controller.gd").new().run(self)\n\telif check_link:'
        if main.read_text().count("if check_link:") != 1:
            raise ValueError("Review the simulator test entry point")
        main.write_text(main.read_text().replace("if check_link:", entry))
        dest = Path(staging) / "ControllerFixture"
        shutil.copytree(source, dest)
        ipad.export(game, dest / "iphonesimulator", "iPad Simulator", "pack")
        cpp = dest / ipad.NAME / "dummy.cpp"
        marker = "void godot_apple_embedded_plugins_initialize() {"
        if cpp.read_text().count(marker) != 1:
            raise ValueError("Review the Godot plugin entry point")
        init = marker + """
    if (@available(iOS 17.0, *)) {
        dispatch_async(dispatch_get_main_queue(), ^{ startControllerTest(); });
    }"""
        cpp.with_suffix(".mm").write_text((HERE / "controller.mm").read_text() + "\n" +
                                          cpp.read_text().replace(marker, init))
        pbx = dest / (ipad.NAME + ".xcodeproj/project.pbxproj")
        pbx.write_text(pbx.read_text().replace("dummy.cpp", "dummy.mm")
                       .replace("sourcecode.cpp.cpp", "sourcecode.cpp.objcpp")
                       .replace('OTHER_LDFLAGS = "', 'OTHER_LDFLAGS = "-framework GameController '))
        ipad.check(dest, "iphonesimulator", True)
        print("Run build/Derived-ControllerFixture/Build/Products/Release-iphonesimulator/"
              "CapitalistParty.app in a disposable iPad simulator with -- --test-controller")


if __name__ == "__main__":
    prepare()
