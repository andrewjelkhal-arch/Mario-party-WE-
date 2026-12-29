# Rendering the private build

On an Apple M5 at 1280 × 720, the same nine camera setups produced the following median draw calls per frame. Each sample used 60 warmup and 240 measured frames after scene construction. The quality profile uses MSAA, shadows and the mobile renderer on Metal.

| Scene | Local seats | Before | After | Reduction |
|---|---:|---:|---:|---:|
| Daytime city | 2 | 1,491 | 853 | 43% |
| Night city | 2 | 1,492 | 854 | 43% |
| Hostile Takeover | 2 | 971 | 485 | 50% |
| Wrecking Crew | 4 | 1,016 | 530 | 48% |
| Gem Rush | 1 | 370 | 201 | 46% |
| Vault Lockdown | 2 | 749 | 389 | 48% |
| Vault Lockdown | 4 | 1,452 | 750 | 48% |
| Two-Seater | 1 | 628 | 312 | 50% |
| Rush Hour | 4 | 489 | 329 | 33% |

The baseline is commit `abbc965`. The optimized sample follows the character and scenery batching changes. Both sets averaged close to the display's 120 Hz cadence. These counts measure renderer work. There is no evidence here that frame rates doubled. Other hardware and WebGL may behave differently.

## Loading cost

Building a city with cold geometry rose from 65 ms to 157 ms during implementation. The menu now prepares at most one executive every four frames. Index offsets for identical parts are reused. Measured city construction after 42 menu frames took 75 ms, and the first two frames including construction took 132 ms versus 122 ms in the baseline. Re-entering a parked city cost a median of 3.15 ms of CPU time for nine returns. These are individual observations and exclude first shader compilation on a new device.

## What changed

Faces, shoes, eyes, jackets, arms and equipment keep separate joints. Each rigid piece now carries its original surface color, metal, gloss and emission through one mesh. The same technique joins building floors, vehicle bodies, barriers and tools. The cave updates six stone colors per wall in a single instance group. Sixty dust motes share one draw per camera. Animated parts, transparent shadows and in-world text remain separate.

The fixed-pose cast capture exposed a shared index array being offset twice. Each adjusted list now starts with a private copy. [Geometry tests](../tests/parts.gd) compare source indices, material data, normals, bounds and joint counts, including substitutes. The [frame profiler](../tests/performance.gd) accepts `cold` after `--` to omit menu preparation.
