# Joining a native room from a browser

Use [the player instructions](../server/README.md) for a playtest. The host explicitly opens the link on a selected private address. The game on that desktop continues to handle rules, rolls, wallets, admission and inputs. A browser arriving through this link can join the table, play the local game or practice. A separate [standalone service](../server/start.mjs) is still available for groups with a browser organizer.

## What was checked

* [Component checks](../server/link/link_test.go) cover allowed addresses, missing or mismatched assets, cache revalidation, compressed and uncompressed files, socket origin checks, the fixed file list, QR output, parent shutdown and the end of new admissions. The helper reads only its nine game files. Its network endpoint never accepts file paths or a destination for the proxy.
* In the [mixed-room test](../tests/share.gd) the desktop hosted two seats. A direct ENet guest and two WebSocket guests filled the remaining six. It covered cross-device seat moves, blocking room creation, leaving linked users disconnected after sharing stops, rotating the key and QR, readiness, a wager, a disconnect and return during play, all final wallets and winners, a lobby reset, termination and checking that the companion exited. All 48 checks passed on 0.5.2 in a four-round Duo game with 133,777 simulation steps. The browsers used the host's default 30-second timer. This test leaves nearly every decision unanswered to exercise the timeouts. The test uses a real local child process and real sockets with accelerated time. It never opens a LAN route.
* [Desktop and browser](../tests/link.cjs) opened the link from the native lobby in a fresh Chromium desktop, Chromium touch and WebKit touch session. Each waited for a player action, joined, readied, launched, reloaded the game, rejoined and left. It checks the URL fragment disappears, the key stays out of HTTP requests and no external requests are made. The test uses a private pipe for the generated invite.
* The system barcode decoder on macOS read a [fictional invitation](../tests/read_code.swift) from the 960 × 540, 640 × 360, 844 × 390 and 1024 × 768 renders. The masked frames contained no readable code. The host fixture uses a generated test pattern with a dedicated example address. It never opens that address.
* The [ENet test](../tests/network.gd) exposed two old behavior bugs. A closed host left clients reconnecting and a voluntary guest exit reserved two seats. Both now deliver their closing messages, release reservations and allow a fresh host on the same port. An unexpected loss keeps the normal recovery window. A separate service check covers the browser organizer.

These are on one Mac. They do not establish real phone camera readability, mobile browser memory headroom, WAN performance, router configuration or Windows and Linux execution. A browser needs WebGL 2. Use only on trusted networks. The built-in endpoint uses local HTTP.

## Repeat from a checkout

The link is optional. For signed universal Mac and packaged Linux and Windows clients, run `./tools/export.sh --with-link` on macOS with the Godot templates, Go 1.25 or newer and Python 3.9 or newer. The [packaging script](../tools/package.py) checks the helper timestamps and file hashes. The game checks the platform helper before launching it. The helper checks the Web build before listening. Rebuild after changing the game, script or Web shell. The Go build uses the checked-in package from [rsc.io/qr](https://pkg.go.dev/rsc.io/qr) and its included BSD license. This run used the [official Go distribution](https://go.dev/dl/) with checksum verification.

For iteration on a Mac, export only Browser, run `python3 tools/link.py Mac`, then `npm run test:link`. The script also places a development helper in `build`. A matching full rebuild is necessary before packaging. To check actual browser return from that source build, use a separate Playwright installation and run the following from the project root.

```sh
node tests/link.cjs
node tests/link.cjs --touch
node tests/link.cjs --webkit
```

For layout checks, generate the fictional QR with `(cd server/link && PARTY_QR_SAMPLE=1 go test -run TestPrivateInvite -count=1)`, then render `showlink,easymasked` through [show.gd](../tests/show.gd). Pass both PNG paths to `swift tests/read_code.swift` on a Mac with Vision.

## Lifetime and transport

[Godot's pipe API](https://docs.godotengine.org/en/stable/classes/class_os.html#class-os-method-execute-with-pipe) connects the desktop and helper. The private key travels over that pipe only when a code needs rendering. A loopback [WebSocket listener](https://docs.godotengine.org/en/stable/classes/class_websocketmultiplayerpeer.html) attaches to the same table without starting another simulation. Direct peers and linked users occupy separate ID ranges. Existing device permissions and block controls apply to both.

When closing, the helper first [stops accepting HTTP requests](https://pkg.go.dev/net/http#Server.Close). Existing upgraded sockets briefly stay open to carry the last notice. The game closes the pipe at the end of this window. Loss of that pipe also ends the listener after a parent exit. The native path uses [deferred disconnect](https://docs.godotengine.org/en/stable/classes/class_enetpacketpeer.html#class-enetpacketpeer-method-peer-disconnect-later) to flush the leave message. The room ignores all further input from retiring peers.

## Testing shipped files

Run `python3 -B tests/bundles.py build/packages` on the packaging machine. It checks the release manifest, file list, content and executable markers for the three zip files, comparing with the exports and source templates used to build them. To exercise the signed host itself on macOS, unpack the Mac zip, keep the server folder beside the app and run the same three browser checks with `PARTY_GAME` set to the path of the executable inside the app. For example, from the repo with Playwright installed separately, use the following.

```sh
export PARTY_GAME="/path/to/extracted/Capitalist Party.app/Contents/MacOS/Capitalist Party"
node tests/link.cjs --touch
node tests/link.cjs --webkit
node tests/link.cjs
```

The release probe announces readiness on standard error so a buffered log on standard output can't stall the browser. The browser must enter, see its seat, play and reclaim that seat across a page reload. Loopback checks don't exercise Wi-Fi, firewall prompts, camera scanning on a handset or the other desktop operating systems.

## Download and reload

The packaged 0.5.0 launcher returned 32,988,525 bytes of compressed assets on the first local fetch and reused them on revalidation. In [the two-browser test](../tests/browser.cjs), a persistent Chromium profile reported 600 transferred bytes for the large files on the organizer's reload. The private context transferred 32,979,638 bytes for the guest. Both recovered the same seats. A private browser may discard cache entries under its own storage policy. Give everyone time to load on the intended network and prefer an ordinary tab for a long session.
