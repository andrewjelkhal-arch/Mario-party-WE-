# Guest motion

Run `./tools/godot.sh --headless --path game --script ../tests/motion.gd` to repeat the comparison. This check is also part of `npm test`.

At 60 steps per second, the simulation has three positions per 20 Hz update. The original client held each remote sample until a newer one arrived. The updated client uses velocity to fill the gap. It stops after four steps, about 67 ms. Local controls use a separate, bounded replay of at most 12 unacknowledged samples. All contacts, inventory, scoring, lane changes, role assignments and money stay on the host.

The comparison reuses the same snapshots and the same smoothing rates as the three views. The clean feed delivers a sample every three steps. The loss feed waits two to six steps, drops roughly 8% of updates and discards out-of-order frames. This is a deterministic simulation of display positions. It does not measure GPU performance or controller-to-screen delay.

| Course | Feed | Samples | RMS change in displacement per frame, before → after | RMS distance to current host position, before → after |
| --- | --- | ---: | ---: | ---: |
| Roof | Clean | 10,314 | 0.10257 → 0.03242 | 0.26065 → 0.13795 |
| Roof | Loss | 10,157 | 0.11995 → 0.06533 | 0.75316 → 0.52870 |
| Mine | Clean | 14,240 | 0.07351 → 0.03098 | 0.27017 → 0.17783 |
| Mine | Loss | 14,240 | 0.08632 → 0.05282 | 0.68999 → 0.51990 |
| Race | Clean | 14,240 | 0.14672 → 0.02288 | 0.40127 → 0.22086 |
| Race | Loss | 14,240 | 0.17625 → 0.06029 | 1.17737 → 0.79676 |

Both columns use world units and lower values are better within each row. The first includes legitimate turns and impacts. The second guards against gaining smoothness by falling further behind. Each run uses eight bot competitors, the alternate objective and the moving hazard. The test skips the first 20 frames of a track and starts a fresh track after every fall. The separate input test covers two seats on one device, release during a menu, four consecutive dropped sends, late frames and single-use dynamite.

## Two-Seater handoff

Both players keep their controls. The car assigns its previous gunner to the wheel on the half-time tick. Holding Fire across that tick no longer spends Turbo. Release the button and press again to boost. A press that begins exactly at the switch still works. A held aim initially follows the bend for up to 380 ms. Changing direction or letting go immediately cancels the assist. Either seat can pulse throughout.

Room protocol 15 introduced the held button and direction for two-person cars. Solo vehicles keep their previous layout. The [input tests](../tests/actions.gd) exercise held and fresh presses, backward aim, the steering cutoff, a pulse at the handoff and bot takeover. The [snapshot test](../tests/snapshots.gd) drives four human input slots on all four courses. A guest skips from the start to the switch frame and receives a delayed pre-switch snapshot. A second guest joins on the switch frame. Both must see the host's assignments, aim and boost state. The test also checks prediction and rejects inconsistent crew records. The [packet check](../tests/wire.gd) reconstructs 7,200 independent frames and rejects 76 malformed updates without partial changes. These are scripted checks. A live controller handoff with two friends still belongs on the playtest sheet.
