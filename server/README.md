# Browser playtest

The desktop game runs on its own. This optional launcher serves the **same 3D game** in a desktop browser and runs the rules on a separate local Godot process. Each invitation is for one private room. One service can run up to twelve rooms, subject to machine capacity. Players can also choose local play without joining a service.

## Start from a playtest package

In the server folder, open **Browser playtest.command** on macOS or **Browser playtest.cmd** on Windows. On Linux, run **Browser playtest.sh** in a terminal. Press Enter for this computer only. Choose a listed private address only to host on a trusted network. Anyone who can reach the selected address can load the game and create a new room. Keep the terminal open. Press Control+C in that terminal to end every room on the service.

1. Choose **Host Online**, set your seats and open the room.
2. Click **Copy invite**. Send the link privately. Friends on the same network can open it in a browser. Guests with the matching desktop game can also paste the link in **Join Room**. A guest on the same website can type the eight-character key.
3. Let everyone choose their executives. The organizer starts the match and controls the return to the lobby. Leaving closes the room. A brief network interruption reserves the disconnected group's seats for 40 seconds after the service detects the drop. Keep the tab in front. Closing or reloading a page loses its in-memory credential.
4. Select **Match report** at the end of a board game to download a JSON file. The browser can review instant replays. Use a desktop build for AVI export.

The launcher needs Node.js 22 or newer and the matching native executable. Guests need a keyboard or gamepad and WebGL 2. There are no third-party runtime packages. Launching on loopback is a useful two-window test. A loopback URL cannot be shared with another computer.

## Run from source or a bundled playtest

For a packaged build, extract the entire folder, open a terminal in the folder containing the game and run

```sh
node server/start.mjs --choose --launch
```

Keep the executable next to the server folder. The static files live in `server/Web`. On Linux, if extraction dropped the executable bit, restore it with `chmod +x "Capitalist Party.x86_64"`.

From the project root after exporting **Browser**, run

```sh
node server/start.mjs --source --port 8787
```

The source option uses Godot from `tools/godot.sh` or `GODOT_BIN`. Without that option, a development checkout prefers an exported game at `build/Mac`, `build/Windows` or `build/Linux`, plus the static files under `build/Web`. Supply paths explicitly with `--game` and `--web`. The default listener is `127.0.0.1`. With `--choose` the launcher asks for the listening address. Use `--list` to find eligible addresses, then supply the intended address with `--bind`. Add `--launch` to open your browser. Each game uses a WebSocket on the same host and port as the page.

For an existing, access-controlled HTTPS service, set `--origin` to its full HTTPS origin without a trailing slash. The launcher then binds only to loopback. An existing reverse proxy must preserve the original Host and forward upgrades at `/room` to that same port. Use dedicated access controls for that network. The launcher has no account system, billing, directory or persistence. No internet deployment or relay is included. Direct LAN play sends traffic in the clear. Use only with people and networks you trust.

The launcher serves only the named game files. Invite keys live in the URL fragment until the game reads them. The server keeps the current game, admission and rejoin information in memory. No room key, address or player identity belongs in a match report. A removed device loses its reconnect credential and the invitation changes. A shut-down process loses all matches.

## Repeat the checks

With the launcher running on the default loopback port, use a second terminal in the repository root.

```sh
./tools/godot.sh --headless --path game --script ../tests/gateway.gd -- http://127.0.0.1:8787
node tests/browser.cjs --full
```

The optional browser test uses a separate Playwright installation and Chromium. It keeps the clipboard inside a test page. Set `CHROMIUM_BIN` to select a browser executable, `PARTY_ORIGIN` for a different loopback port or `CAPTURES` for local screenshots.

[Godot Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) and [WebSocketMultiplayerPeer](https://docs.godotengine.org/en/stable/classes/class_websocketmultiplayerpeer.html) document the browser target and the transport. Desktop direct play uses a separate ENet path.
