# Network and engine decision · 29 December 2026

**Use stock Godot 4.8 with typed GDScript and authoritative native multiplayer for the first playable.** The lead developer chose a shared 3D project for the native and browser builds under the founder’s creative delegation. The local machine has [Godot 4.8 stable](https://godotengine.org/download/macos/) build 6b1d9928d, matching macOS, Windows and Linux export templates and Blender 5.2.5. It can run both the authoritative rules and separate playtest clients headlessly. No commercial account is required for this test. Keep the simulation independent of engine physics, cameras and presentation.

| Path | Value | Risk or next check |
|---|---|---|
| [Godot high-level multiplayer and ENet](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html) | Peer IDs, RPCs and channels for reliable decisions and frequent movement, alongside a local single-process path. | Direct UDP reachability is needed outside LAN. A room code is an admission check, not a NAT relay. |
| [GodotSteam GDExtension](https://store.godotengine.org/asset/godotsteam/godotsteam-gdextension/) and [MultiplayerPeer](https://github.com/GodotSteam/MultiplayerPeer/releases) | Add Steam lobbies, invites and an alternative transport after the playtest. Use normal export templates for the extension. | The peer's published GitHub builds and the SDK wrapper have different version histories. Pin and test compatible binaries on each OS. Do not mix module builds with the extension. No Steam integration is implied by ENet working. |
| [Unity Netcode for GameObjects](https://docs.unity3d.com/jp/current/Manual/com.unity.netcode.gameobjects.html), [FishNet](https://fish-networking.gitbook.io/docs), [Mirror](https://mirror-networking.gitbook.io/docs) | Unity offers an integrated object model. FishNet supports replaceable transports and dedicated servers. Mirror is an alternative high-level Unity stack. | All three still require an authority model, player identity, a transport decision, test harness and reconciliation. A migration would need a measured advantage on real hardware. |
| [Unreal replication](https://dev.epicgames.com/documentation/en-us/unreal-engine/networking-overview-for-unreal-engine) | Established client/server architecture and a high rendering ceiling. | Starting a second native build chain would delay the tests of gameplay. Revisit only with evidence that the chosen engine cannot meet the art or latency budget. |

## Steam migration

[ISteamMatchmaking](https://partner.steamgames.com/doc/features/multiplayer/matchmaking) handles discovery, membership and lobby metadata. It does not synchronize bodies or decide coin transfers. Advertise the protocol version, seat count, owner and mode. Connect gameplay using [Steam Networking Sockets](https://partner.steamgames.com/doc/features/multiplayer/networking) with authenticated identities. [Steam Datagram Relay](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay) can relay peer traffic and supports dedicated servers with additional configuration. A private playtest with reachable hosts is useful today. Public online play needs a tested relay or reachable dedicated endpoint, failure telemetry and abuse handling.

## Test contract

- The owner simulates rules and sends authoritative snapshots. Validate the sender, phase, seat, choices, finite movement and amount on the host. Never trust a client-provided result, roll, balance or position.
- Distinguish a physical peer from a seat. Return a disconnected player's seat via a separate private credential. Bots keep a match moving while a participant reconnects.
- Observe bandwidth and fairness across 2, 4 and 8 seats, reconnects after wagers, delayed traffic, mixed teams, stale inputs and shutdown. Check actual controller layouts independently of simulated input.
- Validate direct networking first. Require a real outside-network session before a public networking claim. A host-authoritative private room is not a competitive anti-cheat service. Do not expose private invitations in captures.
