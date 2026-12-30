# Capitalist Party on iPad

The private iPad build runs the same game as the Mac. Choose the native app for Bluetooth controllers. To try it immediately with touch, have the desktop host choose **Invite browsers** and open the private link on the same Wi-Fi. The host needs to keep the game open. Some browsers block gamepads on a local HTTP page. The game displays a notice when it detects that limit. [Godot web controller notes](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html#gamepads)

## Install the native game

Use a Mac with Xcode and an iPad running iPadOS 16 or later with an A12-class chip or newer. This is an unsigned developer project. There is no App Store or TestFlight download.

1. Keep the iPad folder together. On the Mac, open **CapitalistParty.xcodeproj** in Xcode. Complete any requested iOS platform setup.
2. Select the blue **CapitalistParty** project, then its **CapitalistParty** target. In **Signing & Capabilities**, keep automatic signing enabled and select your own team. If the identifier is unavailable, change the bundle identifier to one unique to you. No Apple identity is stored in this project.
3. Connect your iPad, accept the trust prompt and select it as the run destination. If prompted, enable Developer Mode in **Settings → Privacy & Security** on the iPad and follow Apple’s prompts.
4. Press **Run** in Xcode. Play in landscape. For a first check choose **Practice** or **Play Local**. Multiplayer needs Local Network access. A local match works offline.

See Apple’s [device setup](https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device) and [Developer Mode instructions](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device). Xcode handles the app signature and provisioning for your device.

## Pair an Xbox controller

Turn on the controller. Hold the small pairing button until the Xbox logo flashes. On your iPad, select the controller in **Settings → Bluetooth**. On Mac use **System Settings → Bluetooth**. Xbox Series X|S controllers, the Bluetooth Xbox One model 1708, Elite Series 2 and Adaptive Controller are among [Apple’s supported models](https://support.apple.com/en-us/111101).

Open **Settings → Keys & pads → Test controller** in the game. Move the left stick or D-pad and press A and B on the same controller. Look for **Ready**. Press Menu (☰) or tap **Done**. The test does not spend money, change the seat or commit any control changes.

| Action | Default control |
|---|---|
| Move, steer, select or change a wager | Left stick or D-pad |
| Confirm or primary action | A |
| Back or secondary action | B |
| Take over a touch seat or add a player during setup | Menu (☰) |
| Pause a local match | Menu (☰) |
| Inspect nearby lots | LB and RB |
| React or flag a live highlight | X to react, Y to mark |

Use **Play Local** with A on the first controller. Press Menu on each additional controller **during setup**, before entering the lobby. Up to four people can share a screen with distinct controls. One person can play by touch. Set at least as many players as people joining.

If a single controller disconnects during a local match, touch takes over and the match pauses. Reconnect and press Menu once to take the seat back. Resume when ready. A shared screen keeps the other assignments intact. In an online game the clock keeps running.

## Play with a Mac

Use the same game version on both devices on a trusted private network. On Mac choose **Host Online → Open room** and **Copy invite**. On the native iPad game choose **Join Room**, paste the direct invitation or use the keypad, then join. Keep the host in the foreground. Browser guests need the separate browser link or QR code from the desktop host. Do not post either invitation publicly.

## Rebuild from the repository

The prebuilt Xcode project already contains the game, icon, engine, libraries and both resource packs. It does not need Godot installed to run from Xcode. For a source rebuild use Godot 4.8 with the matching iOS export templates, Xcode and Python 3.9+ on macOS.

```sh
npm run import
npm run typecheck
python3 -B tools/ipad.py --verify
```

The builder recreates `build/iPad`. Copy it elsewhere before making personal signing changes. The template's placeholder team is removed. Verification compiles unsigned generic targets without requesting access to a developer account. This does not install an app or register devices.

The stock 4.8 simulator archive may be missing its advertised arm64 slice. See [Godot issue 126450](https://github.com/godotengine/godot/issues/126450). For Apple silicon simulator checks, run the following in a clean Godot 4.8-stable source tree with SCons and the iOS SDK. The production device build keeps the official engine archive.

```sh
scons -j6 platform=ios target=template_release arch=arm64 simulator=yes \
  vulkan=no metal=no opengl3=yes accesskit=no debug_symbols=no lto=none \
  optimize=size module_jolt_physics_enabled=no module_lightmapper_rd_enabled=no \
  module_gltf_enabled=no module_fbx_enabled=no module_openxr_enabled=no
```

From the game repository, point `--sim-library` to that build.

```sh
python3 -B tools/ipad.py --verify --sim-library /path/to/godot/bin/libgodot.ios.template_release.arm64.simulator.a
python3 -B tests/ipad/prepare.py
```

The second command builds a separate, simulator-only test app in `build/Derived-ControllerFixture`. Run that app on an isolated iPad simulator (17+) with the arguments `--audio-driver Dummy --log-file user://input.log -- --test-controller`. Inspect `Documents/input.log` for the input steps and the final PASS. The fixture creates an [Apple virtual controller](https://developer.apple.com/documentation/gamecontroller/gcvirtualcontroller). The public game has no virtual input injector. To exercise a four-round match use the separate arguments `--audio-driver Dummy --log-file user://match.log -- --verify-local`.

The physical iPad pack targets Metal. The simulator uses a GLES pack with reduced 3D resolution because the 4.8 simulator engine disables Metal. Software rendering can be very slow. Use a real device to judge frame rate, pairing, vibration and the feel of the game.
