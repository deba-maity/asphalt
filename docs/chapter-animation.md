# The Bow and the Bough · Chapters 1–3

Open the Windows build and choose **Begin in Mithila** to see the whole performance, starting with the three travellers on the river road. **Play the golden deer** goes directly to Sita's sighting and the playable forest encounter. The **Display and sound** menu offers Normal, High and Extreme graphics, an independent 30 or 60 FPS cap, and adaptive resolution. A fresh profile starts on Normal at 30 FPS with adaptive resolution enabled.

The local exports contain the Windows executable and recorded preview. [Windows game](../exports/Ramayana/Ramayana.exe) ? [Chaptered gameplay preview](../exports/Ramayana/Chapters-1-3-Animation.mp4) ? [Measurements](evidence/ramayana/chapters-1-3-animation.json)

## The performances

| Chapter | Moments to watch |
| --- | --- |
| Mithila | Lakshmana turns to ask his question while the trio keeps walking. Vishvamitra plants his cane between steps. In Janaka's hall, hold the first action to lift the bow, release, then hold again to draw. Its limbs load, break and settle. At the wedding, Sita and Rama meet each other's hands before looking back up. |
| Ayodhya and exile | Kaikeyi counts the wishes on her fingers. Dasharatha reaches for her and withdraws. Bharata accepts the sandals and places them on the raised rails at Nandigrama. In the forest years, Sita shifts the weight of a clay pitcher against her hip as she speaks, Lakshmana looks up at the roof and Rama indicates the trees across the river. |
| Panchavati | The chital browses and hears the approach before it bolts. Brake or change direction to see Rama shift his weight and plant a foot. At the water, his fingers reach the print and disturb the surface. During a draw, one reed leaves the quiver as his bow hand settles. Jatayu tears the chariot canopy, then speaks to Rama on the riverbank. |

![Four frames from the recorded game showing the road, the forest home, the bow draw and Jatayu](evidence/ramayana/chapter-performances.webp)

The bespoke body takes were authored at 48 samples per second and compressed for playback. Near shots use individual fitted faces, cheek and brow expressions, and transitions between speech shapes driven by the recorded line. The process fits the limbs, fingers, costume and props to the same skeleton. Walking cadence follows distance travelled. In the grove, the detailed and reduced models share a live pose so the actor keeps moving through a change of detail.

**Controls.** In Mithila, hold Space to lift the ceremonial bow. Release it, then hold again to draw. In Panchavati, move with WASD, run with Shift, and listen with E. At the fork, hold Space or the left mouse button, aim, and release. On a touchscreen, the left thumb steers and the right thumb listens, draws and aims. Escape or the Pause button holds the scene.

The opening camera tracks the walkers across an extended river panorama. The floor moves in perspective under their steps. The pavilion uses a separate photographic projection, with filtered texture detail to keep its floor and foliage steady as the camera lowers toward the sandals. The first cast and staff prepare before Lakshmana starts speaking.

## Pose checks

| Measurement | Result |
| --- | --- |
| Maximum planted heel or toe drift across the three walkers | 4.49 mm |
| Vishvamitra’s staff tip distance from the road while planted, 95th percentile | 1.94 mm |
| Chital planted hoof drift during the turn, 95th percentile | 8.55 mm |
| Initial arrow-to-quiver socket separation at 30 FPS, 60 FPS and irregular frame intervals | 0.00 mm in all three tests |
| Largest intersection of the ceremonial bow grip with Rama’s hand during approach and lift | 4.34 mm |
| Largest gap between Sita’s hand and the pitcher across 26 sampled poses | 1.33 mm on the left, 2.19 mm on the right |

The arm check samples 11 finished clips at 120 Hz. During development the drawing elbow jumped 191 mm between adjacent samples while reaching back for an arrow. A curved reach and a stable elbow bend reduced the largest movement anywhere in the finished shot to 57 mm. The largest step across the entire running clip was 16 mm, and across Vishvamitra?s smiling walk it was 11 mm. These corrections are baked into the animation.

The hand measurements use the posed skin and prop surfaces. Nine cast members also passed a speech and listening check against their recorded lines. Each used 9–14 distinct mouth shapes during the sample. The largest difference in a mouth-shape weight between the 30 and 60 FPS simulations at the same audio time was 0.061 on a 0–1 scale.

## Laptop settings

Normal caps the 3D height at 720 pixels before applying a 75% scale. High uses 900 pixels and 92%. Extreme uses 1080 pixels and 100% with 2× MSAA. At a 1280 × 720 output, their initial gameplay render sizes are approximately 960 × 540, 1178 × 662 and 1280 × 720. Captions and controls stay at output resolution.

Acted shots follow the selected frame rate. The shot camera and gameplay camera each respond to a sustained frame-time overrun by reducing their own internal image size. Close-up materials and the character skeleton stay active at every setting. Establishing illustrations and loading screens target 30 FPS. Menus and pause target 20 FPS, and an unfocused game targets 5 FPS. Pausing a story holds its cast and camera in position. Changing graphics quality while paused rebuilds the shot at its saved time.

The forest uses one skinned colour atlas per travelling body and distance-selected foliage. The contact shadow projects the animated body and planted feet onto the ground. Its shader runs inside a rectangle fitted to that pose. On Web, the chapter frame cap schedules presentations on browser refreshes so the renderer can sleep between them. The native build uses Godot's OS frame limiter.

## Measured performance

The tests rendered the game at 1280 × 720 in Chromium’s dedicated headless shell on the laptop’s Intel Iris Xe GPU through Direct3D 11. The laptop has an i7-1185G7, 31.7 GiB of RAM, graphics driver 32.0.101.7085 and the Windows Balanced power plan. The native executable has a separate headless progression check.

### Same encounter before and after

Both Normal/30 runs repeatedly played the golden-deer encounter at 1280 × 720. The previous build contributed 8,205 gameplay frames and the finished build contributed 8,201. Power, temperature and CPU averages use the final five minutes of each run, including scene transitions.

| Measurement | Previous Ramayana build | Chapter animation build |
| --- | ---: | ---: |
| Average frame rate | 29.87 FPS | 30.05 FPS |
| 95th / 99th percentile frame interval | 34.37 / 38.84 ms | 34.58 / 35.41 ms |
| Longest gameplay frame | 942.04 ms | 62.68 ms |
| Gameplay frames over 100 ms | 7 | 0 |
| Average processor package power | 22.58 W | 15.81 W |
| Average Windows thermal-zone reading | 76.09 °C | 60.45 °C |
| Peak thermal-zone reading | 81.05 °C | 76.05 °C |
| Average CPU cores used by the browser processes | 0.861 | 0.485 |
| Peak browser working set | 1,132 MiB | 1,233 MiB |

The previous run started at 51.05 °C and the finished build started at 50.05 °C. Mean total system CPU usage was 31.68% and 18.92% respectively. Other laptop activity contributed to power and temperature. An intermediate repeat that started at 51.05 °C averaged 18.35 W and 65.12 °C. The Windows sensor reports an internal thermal zone. Case temperature and fan noise were unmeasured.

![Processor package power and Windows thermal-zone readings during the two Normal/30 deer encounters](evidence/ramayana/chapter-normal-30.png)

The finished build’s median shadow rectangle in the Normal/30 hunt covered 3.59 m². Earlier in development every pose used the same 18.49 m² rectangle.

### All six settings on this laptop

Each row covers repeated runs of the playable deer encounter. Normal/30 used a five-minute test. The five shorter runs each covered at least 90 seconds. Package averages cover the available measurement interval. Rows run sequentially with cooldowns.

| Graphics | FPS cap | Measured FPS | 95th percentile | Longest frame | Frames >100 ms | Mean package power | Peak thermal zone |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Normal | 30 | 30.05 | 34.58 ms | 62.68 ms | 0 | 15.81 W | 76.05 °C |
| High | 30 | 30.03 | 34.57 ms | 80.39 ms | 0 | 16.85 W | 76.05 °C |
| Extreme | 30 | 30.04 | 34.59 ms | 58.60 ms | 0 | 15.87 W | 73.05 °C |
| Normal | 60 | 58.13 | 20.09 ms | 73.75 ms | 0 | 19.85 W | 74.05 °C |
| High | 60 | 56.94 | 21.55 ms | 67.94 ms | 0 | 20.25 W | 73.05 °C |
| Extreme | 60 | 59.74 | 18.00 ms | 82.00 ms | 0 | 18.21 W | 76.05 °C |

During the 60 FPS trials, High used an internal scale of 77%?92% and Extreme used 100%?100%. Mean system CPU usage was 24.2% on High and 21.8% on Extreme. Each of these shorter trials used one starting condition and one traversal pattern. Normal/30 has the longer thermal measurement.

### Campaign and controls

Each full offscreen journey visited all 18 scenes in order, from the river road to Jatayu’s testimony. Normal/30 took 363.9 seconds. High/60 took 363.4 seconds. The packaged Windows executable also completed the route in headless mode, and a fresh import of the staged source passed its accelerated progression checks.

On Normal/30 the initial cast took 1.55 seconds to prepare before the first line. The longest frame during the spoken road scene was 217 ms. The first golden-deer scene included a 435 ms frame. Across the entire journey the slowest interval was 533 ms during `preparing/road`. On High/60 the longest interval was 543 ms during `preparing/road`. The table above measures play within the hunt, so it excludes these campaign transitions.

Keyboard and mouse passed 10 input checks. The two-finger touchscreen route passed 12 checks. Every one of the twelve excerpts in the 54.0-second video was checked after encoding for moving game imagery and audible game sound.
