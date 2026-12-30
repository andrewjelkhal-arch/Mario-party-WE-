# Learning the controls

Practice → Learn on a sport opens three optional, solo exercises. The first move starts the timer after the menu button is released. The exception is Counter, which starts with a warning and a staged attack. Learn uses the current bindings and the current Dig setting. It never runs inside an online room or consumes a turn, save slot, clip slot or table report.

| Sport | Successes the coach looks for |
| --- | --- |
| Hostile Takeover | Hit a rival, reflect a windup on time, earn a knockout while staying on the roof |
| Gem Rush | Break the one-hit rock, blast a locked lane, avoid a cave-in and mine the starred seam by hand |
| Two-Seater | Turbo through a crate, land a close pulse, then aim and stun the rival from the gunner’s seat |

The exercises arrange starting positions, rivals, hazards and time. They use the same 60 Hz movement, collisions, item limits, damage and scoring as regular play. Rivals generally stand still here. A button press on its own cannot pass the lesson. Retry restores the initial situation, including tools. Passing a set offers the standard bot round. Partial sets can resume on this device. Finished sets are available to replay. See [solo challenges](challenges.md) for scores and persistence.

## Reproduce

Run `npm run import`, then `npm test` on the development checkout.

* `tests/drills.gd` exercises held confirmations, inactivity, deliberate mistakes, retries, restoring the starting state, solving each situation, rehearsing again and ending the set. There are 110 checks.
* `tests/app.gd` drives the menus and keyboard. It includes walking off the roof, restarting from pause, restoring the prior couch assignments, preserving the last table's highlights, and moving into a regular team race.
* `tests/surface.gd` clears all nine moves with Godot mouse events and again with Godot touch events, including concurrent movement and actions.

These are scripted inputs. With fresh players, check whether the counter cue, distinction between locks and soft rock, and driver to gunner handoff make sense without the host explaining them. Watch the next regular round for transfer. Real controller feel, mobile ergonomics and human learning require device and group playtests.
