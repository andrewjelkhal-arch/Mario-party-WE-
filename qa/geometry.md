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

The merged models lowered the number of draws but made the first city expensive to build. Preparing faces every four menu frames helped on the early board. The more detailed districts, dice and clothing increased the work again. We [compared three strategies](loading.csv) on an Apple M5 at 1280 × 720. These figures are medians of six fresh Godot runs per row.

| Method | Menu p95 | Build | Setup through the first two frames |
|---|---:|---:|---:|
| Generate characters gradually, city on demand | 11.8 ms | 149.7 ms | 186.8 ms |
| Also prepare one site or lot every other frame | 16.8 ms | 85.6 ms | 124.4 ms |
| Load the prepared meshes | 9.4 ms | 37.9 ms | 85.8 ms |

The opening includes an eight-seat room, an ordinary first round and one local player. The menu runs 42 or 80 frames before opening the room, with two additional lead-in frames omitted from the statistics. The staggered experiment used 80 to finish the queue. The 35.7 ms median of the slowest menu frames in the prepared case includes an early window hitch. Timing starts after the game node loads. It excludes program startup, the initial file read, Web downloads and shader compilation on other devices.

The board comparison used 118 meshes totaling 1,267,342 bytes. The [current resource](../game/assets/first_table.res) also prepares 48 pieces for the mine and the race, totaling 1,965,486 bytes for all 166 meshes. It contains no match state or animated transforms. Use `npm run build:models` with a visible graphics device after changing a builder. The editor falls back to live construction with stale input stamps. The type and export checks reject stale stamps and the graphics suite rebuilds and compares every stored surface array. The headless party service skips the library.

Repeat one opening with the [loading test](../tests/loading.gd). Run the command again with `source` after the frame count for the first row. This empties the model cache before the first menu frame. Use a fresh process each time.

```sh
./tools/godot.sh --path game --resolution 1280x720 --disable-vsync --audio-driver Dummy --script ../tests/loading.gd -- 80
```

## What changed

Faces, shoes, eyes, jackets, arms and equipment keep separate joints. Each rigid piece now carries its original surface color, metal, gloss and emission through one mesh. The same technique joins building floors, vehicle bodies, barriers and tools. The cave updates six stone colors per wall in a single instance group. Sixty dust motes share one draw per camera. Animated parts, transparent shadows and in-world text remain separate.

The fixed-pose cast capture exposed a shared index array being offset twice. Each adjusted list now starts with a private copy. [Geometry tests](../tests/parts.gd) compare source indices, material data, normals, bounds and joint counts, including substitutes. The [frame profiler](../tests/performance.gd) accepts `cold` after `--` to omit menu preparation.

## Mesh cost and WebGL

The second pass removed unused subdivisions on straight shafts, shared rocks of different heights, used finer bevels only where visible, and replaced transparent contact spheres with one disc at the combined opacity. The [course camera script](../tools/course_art.gd) produced 13 fixed 640 × 360 views before and after. Mean RGB SSIM was 0.9979 and the lowest was 0.9898. Compare the screenshots as well as the numbers. These views omit the HUD.

The browser exports use a single depth and material pass for the overhead cameras. The [Godot depth prepass setting](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-rendering-driver-depth-prepass-enable) trades extra geometry for reduced overdraw. On this game, skipping that pass helped most on the racetrack. A separate experiment removing two directional lights made the rooftop darker without reducing geometry. The three original lights remain.

Only in **Performance** in the browser, a sustained rendering rate below 22 fps now reduces [3D resolution](https://docs.godotengine.org/en/stable/tutorials/3d/resolution_scaling.html). The monitor ignores the first second in each world, considers at least 10 frames over 1.6 seconds and discards interrupted spans. Once active it stays on for that session to avoid oscillation. It leaves small views at native resolution and requests at least 360 pixels of vertical detail on larger ones, never less than 62% of either dimension. The HUD and inputs keep the full viewport. Switching to Quality restores native resolution. The menu, game clock and rules are independent of this decision.

### Browser observations

The [Playwright probe](../tests/webperf.cjs) counts submitted WebGL triangles, not front-facing pixels or GPU time. It samples 10.5 seconds of actual practice play per game at 960 × 540, including UI and animation. Here are single runs using a software graphics backend in Chromium on the same Mac. The initial sample was taken at `2a054e1`. Stages are cumulative. Gameplay can vary between samples.

| Course | Initial triangles | After changes | Initial FPS | Meshes | Skip depth pass | Adaptive 3D | Final p95 frame gap |
|---|---:|---:|---:|---:|---:|---:|---:|
| Hostile Takeover | 404,936 | 124,900 | 7.38 | 8.06 | 8.20 | 16.68 | 67 ms |
| Gem Rush | 287,470 | 87,782 | 9.98 | 8.75 | 11.30 | 16.59 | 67 ms |
| Two-Seater | 232,224 | 89,086 | 12.59 | 13.04 | 16.61 | 25.50 | 50 ms |

In the hardware runs, Chromium with ANGLE Metal and WebKit each presented 630 frames over 10.5 seconds of Hostile Takeover (60 fps). Their 95th percentile frame gaps were 17 and 18 ms respectively. Both kept the original 960 × 540 render target.

The slower 3D viewport settled at 640 × 360 in all three cases. The 960 × 540 output remained intact. The board averaged 19.56 fps during a separate 7.6 second slow-device sample. Software rasterization remains a poor fit for competitive timing. Check that hardware acceleration is working or use a desktop build.

To repeat, start a private loopback host. Use a separate Playwright installation with both browsers installed. Pass `hd` for 1920 × 1080 or `b` to select the city. Set `CAPTURES` to a private directory to retain frames.

```sh
node tests/webperf.cjs 0 1 2 b
node tests/webperf.cjs metal 0
node tests/webperf.cjs webkit 0
```

### Two-Seater's stands

The circuit now has a curved curb, a pit island and four stands with 160 spectators. [The geometry probe](../tools/geometry.gd) counts nominal triangles and visible mesh groups before culling at the six-second mark in an eight-player solo race. This measures scene complexity separately from GPU time and renderer draw calls.

| Version | Triangles | Visible mesh groups |
|---|---:|---:|
| Before the new infield | 103,526 | 155 |
| First pass with spectators | 133,456 | 166 |
| Revised spectators, curbs and vehicles | 94,392 | 140 |

The [sightline test](../tests/sightlines.gd) uses 384 angles, 13 lanes and five body points in each of the gameplay and replay cameras. It expands each grandstand's silhouette by 0.055 m to either side and up to 0.265 m vertically to cover a full wave. No scenery covered any of the 49,920 samples. Cars can still hide one another.

```sh
./tools/godot.sh --headless --path game --script ../tools/geometry.gd -- detail
./tools/godot.sh --headless --path game --script ../tests/sightlines.gd
```

### The rooftop

The old scene used 167,992 triangles in 176 visible mesh groups in the fixed probe. The new version with an extended skyline and vault floor uses 128,808 in 166 groups. Building façades share a box mesh with one set of custom parameters per tower. The rooftop keeps a single solid top. Its new concentric marks and edge lights use the shrinking surface coordinates. The light rims on shields distinguish a counter from protection on return while keeping faces clear.

An initial pass through 360 airship positions found 214 potential building intersections per lighting setup. With a flight corridor in the two closest rows and a vertical allowance for pitch, the [parts check](../tests/parts.gd) found zero for both. This uses conservative bounding boxes. The signs, camera framing and reduced-motion cutoff were checked separately.

### Through the mine

The old camera repeated the entire excavation set every two rows. Arches could move and crystals could disappear instantly. Each of the ten new sections advances on a continuous track, wraps behind the eye and reappears beyond the fog. Profiles at both ends join their neighbors. The lights fade out before wrapping. The ten opaque meshes and their source geometry are shared across couch cameras.

The [travel check](../tests/travel.gd) holds the foremost row and clock fixed while moving 0.74 mm across 15 boundaries at 864 × 486. It counts pixels whose mean absolute RGB change reaches 16 out of 255. At `2b6f252`, 18.11–21.20% changed across the 11 even boundaries compared with 0.026–0.030% at odd rows. After joining the supports, pipes and arch the range was 0.039–0.094% across all rows on the same Mac. The test flags any crossing over 1% or a mean change of more than one channel value across the frame.

The [parts check](../tests/parts.gd) verifies the rock profiles, section bounds, advances and wraps. Flying particles now use a single mesh group per camera with only the active instances submitted. The geometry tool counts that active subset. In the same six-second probe the rooftop fell to 144 mesh groups and the racetrack to 116 with no change in triangle counts. In Gem Rush the original 82,800 triangles and 71 mesh groups fell to 50,044 and 51 with the new tunnel, before ore changes.

```sh
./tools/godot.sh --path game --audio-driver Dummy --resolution 864x486 --script ../tests/travel.gd
```

Each rock wall now uses six cut pieces in one geometry buffer. The material moves the pieces apart along local directions and adds fractures based on remaining durability. Shapes share four profiles. This brings the same solo probe to 28,660 triangles and 40 visible mesh groups. A star and streaks of gold mark bonus ore. The striped crate has a different hue and a refill symbol.

## First visits to an arena

A 1280 × 720 run caught a 194.10 ms wait through the first two frames of Gem Rush. The next two mine scenes took 33.03 and 39.23 ms. An isolated run spent 64 ms preparing the ten sections of track in the tunnel and under 1 ms reading those sections back. The first row of the following table prepares them, the tools, doors, vehicles and roadblocks in advance. The second row also batches static scenery before it enters the live world and skips work for vehicles already in the cache.

| Implementation | Gem Rush, generate → load | Two-Seater, generate → load |
|---|---:|---:|
| Prepared art | 177.81 → 68.24 ms | 102.62 → 84.19 ms |
| Prepared art and scenery batching | 173.97 → 68.80 ms | 117.32 → 97.57 ms |

Each entry is the median time to build and show two frames, with six fresh processes per case. The two visits in each process occur in order, mine then race. The [timings](first-arenas.csv) also include the build portion. The baseline forgets the 48 prepared arena meshes before the first visit. It still uses the original prepared board. This isolates on-demand generation and excludes the initial read of the larger file. The two groups ran at different times, so compare within a row. There is no clear evidence for a faster cold transition due to batching alone.

The batching change reduced warm work. In a separate paired check of track build and refresh in one process, the new version beat the prior implementation in 12 of 12 runs, with medians of 11.11 and 13.89 ms excluding the cold pair. Twelve scenes on the original and updated paths matched across 17,276 placements, comparing transforms rounded to 0.001, visibility, instance colors, lights and labels. These are local checks on one M5. They do not predict mobile load time.

Run both commands six times, alternating which one goes first. Use the [performance script](../tests/performance.gd) without the `visits` arguments for the regular nine-stage profile.

```sh
./tools/godot.sh --path game --resolution 1280x720 --disable-vsync --audio-driver Dummy --script ../tests/performance.gd -- visits source
./tools/godot.sh --path game --resolution 1280x720 --disable-vsync --audio-driver Dummy --script ../tests/performance.gd -- visits prepared
```

### 0.5.0 renderer

[Fresh measurements](renderer-0.5.csv) use nine views in three profiles, each with 60 warmup frames and 240 timed frames. Across 6,480 timed frames, the slowest 95th percentile in any scene was 9.37 ms. The slowest observed frame was 13.66 ms. At 1920 × 1080 the first two frames of the mine took 55.26 ms including construction. All 27 city returns reused the parked board. At 1280 × 720 in quality mode, initial construction and presentation remained as high as 117.39 ms for the fully built city. Treat these as local samples with a warmed graphics driver, separate from the duration of downloads or real player inputs.
