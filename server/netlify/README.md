# Hosted private rooms

[Play Capitalist Party](https://capitalist-party.netlify.app/) on iPad, desktop or phone. Turn the device sideways. The site is reachable by anyone with the URL. A private room requires its own invitation. No matchmaking or account registration is needed.

1. The organizer selects **Host Online**, chooses the total table size and chooses **Open room**. Start with four rounds for a short test.
2. Tap **Copy invite** and send the copied URL to friends privately. Opening the home page alone does not join a specific room.
3. Friends open the invitation in a regular browser tab and tap **Join room**, then **Ready up**. The organizer starts the match. Keep the game in the foreground.
4. For an interruption, return to the same tab promptly. A refresh in that tab can restore the seat during the 40-second reconnect window. A server restart can end the room.

## Deployment

The standalone project uses Netlify Server with one small instance capped at one replica. The client uses the same host for HTTPS and the `/room` WebSocket. Only the fixed loopback port of the game process receives game traffic. The host creates a private invitation with an eight-digit hexadecimal key in the URL fragment. Never include player links, keys or session tokens in logs.

The Linux x64 game and its matching resource pack are compressed separately in the server bundle. They never enter the static directory. The process receives only a temporary home, a locale and a Godot option. Startup unpacks into an isolated temporary directory and binds to loopback. The headless hub caps tables, connections, upstream messages and downstream buffering. Rooms are held in memory and cleared on instance replacement. Do not deploy during an active playtest.

Use matching Godot exports from the same commit. Run on a Mac with a current Node 24+ installation and Netlify CLI 27.17.0 or newer. Stage outside the Git checkout so the CLI resolves the generated server manifest from the correct root.

```sh
./tools/export.sh Browser Linux
python3 -B tools/netlify_game.py ../party-deploy
cd ../party-deploy
npm ci --ignore-scripts --no-fund --no-audit
netlify link --name capitalist-party
netlify deploy --dir public --json
```

Use the preview URL returned by the CLI. A request to `/room/status` should return JSON with `ready` true. From the game repository, set `PARTY_ORIGIN` to the preview URL and run `node tests/browser.cjs` with Playwright available. Then run `netlify deploy --dir public --prod --json` from the staged directory for an authorized release. The local build is needed for the server bundle. Deploying the static files alone removes room support. No Git auto-publishing is configured.

The December 30 production browser run verified private links, separate host and guest sessions, moving a guest, joining, launching, rolling, and reloading each seat. WebKit also opened the hosted lobby through iPad-sized touch controls. These are browser tests. Physical iPad and controller checks are still pending.

The platform may recycle connections during longer games. See [Netlify Server limits](https://docs.netlify.com/build/server/limits/) and monitor the account's usage before promoting the link to a larger audience.
