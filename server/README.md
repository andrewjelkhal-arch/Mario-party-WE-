# Play with friends in a browser

## From the desktop game

1. Extract the complete package. Keep **server** beside the app. On Linux the executables are `Capitalist Party.x86_64` and `server/Party Link`. If your extractor stripped their executable bits, restore both.
2. Choose **Host Online → Open room → Invite browsers**. Check the selected network. Choose **Start sharing** on a trusted private network. This starts a companion on this computer. No Node installation or account is required for this option.
3. Have friends on that network scan the QR code, or use **Copy link** and send it privately. If you see **This computer only**, the game sees no eligible LAN address. You can test in another tab here. Players with the app can use **Copy address** instead.
4. The link opens the guest setup with the room key filled in. Check the input, tap **Join room**, choose a character and tap **Ready up**. On a phone turn sideways. The browser needs WebGL 2. For one local player choose touch, mouse, keyboard or controller.
5. The desktop organizer starts the game. Keep the host running and the browser in the foreground. Use **Link & QR** in the lobby to see the invitation again. **Stop sharing** disconnects linked devices and replaces the key. Direct desktop connections stay in the room. Leaving the room ends the game for everyone.

**Give the browser time to load.** The first download is about 33 MB for version 0.5.0. Use a regular browser tab. A private tab may download everything again during a refresh. Keep the same tab open and let the game reconnect first. If a refresh is necessary, use that tab promptly. Closing it loses the temporary seat receipt. Start the game after every guest has joined.

The companion serves one table on one private IPv4 address. Anyone who can reach that address can load the game. The invitation lets someone take open seats. Keep it off streams and out of public chats. Streamer mode hides the code, URL and address. It still lets you copy the invitation privately.

This is local HTTP and WebSocket traffic. There is no public relay, automatic port forwarding, encryption of LAN traffic or host migration. Avoid public Wi-Fi. A guest network that isolates devices can prevent a connection. Use a shared private network with permission to communicate. An organizational firewall can still block incoming connections.

## Standalone launcher for a browser organizer

The alternate launcher serves the same 3D game and runs the rules on a separate local Godot process. Each invitation is for one private room. One service can run up to twelve rooms, subject to machine capacity.

In the server folder, open **Browser playtest.command** on macOS or **Browser playtest.cmd** on Windows. On Linux, run **Browser playtest.sh** in a terminal. Press Enter for this computer only. Choose a listed private address only to host on a trusted network. Anyone who can reach the selected address can load the game and create a new room. Keep the terminal open. Press Control+C in that terminal to end every room on the service.

1. Choose **Host Online**, set your seats and open the room.
2. Click **Copy invite**. Send the link privately. Friends on the same network can open it in a browser. Guests with the matching desktop game can also paste the link in **Join Room**. A guest on the same website can type the eight-character key.
3. Let everyone choose their executives. The organizer starts the match and controls the return to the lobby. Leaving closes the room. A brief network interruption reserves the disconnected group's seats for 40 seconds after the service detects the drop. Keep the tab in front. A same-tab reload can restore seats from a short-lived session receipt when the browser allows it. Leave explicitly when done. A new tab or a closed browser may lose the receipt.
4. Select **Match report** at the end of a board game to download a JSON file. Use the replay shelf to watch or export a clip. Browser recording depends on local media support. The desktop game can export an AVI.

The launcher needs Node.js 22 or newer and the matching native executable. Guests need WebGL 2. Each player can use a keyboard or gamepad. One player per device can also use touch or mouse. There are no third-party runtime packages. Launching on loopback is a useful two-window test. A loopback URL cannot be shared with another computer.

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
