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
