# Mithila · Chapter 1

Walk with Rama, Lakshmana and Vishvamitra to Mithila. Explore Janaka’s courtyard and take up the bow. You control the lift and draw, and the chapter ends at Rama and Sita’s wedding. The road, palace, cast, bow and pavilion are three-dimensional. The distant hills are a painting that surrounds the playable set. [Watch the recorded playthrough with game audio](evidence/mithila/chapter-1.mp4) · [Full-draw gameplay frame](evidence/mithila/bow-trial.png)

## Rama on the opening road

Rama wears the teal shoulder wrap and saffron dhoti from his painted design. Turn the camera during the opening conversation to see the swept hairline, exposed ear, tied curls and fitted quiver. When Lakshmana speaks, Rama turns to him. When Rama asks Vishvamitra about the bow, he opens his hand on the recorded line. Holding Shift gives him a separate running arm swing. [Painted reference and 3D comparison](evidence/mithila/road-rama-profile.jpg) · [Four poses from the engine](evidence/mithila/road-rama-poses.jpg)

The 33-second review film opens with a turntable of the playable model, then shows a walk, jog and turn. The final sequence uses the normal road camera, controls and recorded game audio. [Watch Rama in motion](evidence/mithila/road-rama.mp4)

### Opening-road performance

The Windows test machine had an Intel Core i7-1185G7, Iris Xe graphics and 32 GB of RAM. The release Web build ran through the normal menu in a hardware-accelerated, windowless Chromium shell at a 1440 × 810 output size. Each preset was sampled separately with adaptive resolution enabled. Rama repeatedly walked, ran and turned before the palace gate. Temperatures come from the Windows ACPI thermal zone on this machine. Performance and GPU temperature on the Ryzen 5 5500U remain unmeasured.

| Graphics | Cap | Time on road | Average FPS | 95th-percentile frame interval | Median / peak thermal zone |
| --- | ---: | ---: | ---: | ---: | ---: |
| Smooth | 30 | 22m 00s | 29.98 | 33.34 ms | 62 / 75 °C |
| Smooth | 60 | 2m 00s | 45.91 | 33.34 ms | 66 / 69 °C |
| HD | 30 | 3m 00s | 30.00 | 33.34 ms | 67 / 69 °C |
| HD | 60 | 6m 00s | 49.70 | 33.34 ms | 73 / 79 °C |
| Ultra HD | 60 | 3m 00s | 44.12 | 33.34 ms | 68 / 72 °C |

The rig check sampled 180 poses at 30 and 60 FPS, including an interrupted line, a stop and a reversal. Both elbows stayed at least 22 cm below their shoulders through the running cycle. The Windows package also passed a headless startup and movement check. [Frame times, temperatures and rig measurements](evidence/mithila/road-rama-performance.json)

To measure the same route on the Ryzen laptop, use the local release Web export and the headless shell installed for this repository. The command writes frame intervals, observed animations and available Windows thermal readings to `exports/ramayana-evidence/rama-local/road.json`.

```powershell
node tools/review_ramayana.cjs --road-rama --mithila-preview --web-build=mithila-road-review --viewport=1440x810 --quality=0 --cap=30 --seconds=120 --single-compiler --thermal-ceiling=82 --label=rama-local
```

A fresh Web export from `tools/build_mithila.ps1 -Web` uses `--web-build=ramayana-web-mithila`. The Windows player can also show recent frame timing under **Pause → Display and sound → Last played**.

## Play on Windows

Open the local export at `exports\Mithila\Mithila.exe`, or run these commands in PowerShell from the existing checkout.

```powershell
git switch ramayana-first-three
.\Play-Mithila.cmd
```

The source launcher verifies the pinned Godot engine and prepares Chapter 1 on first use. Later launches reuse the import. `Play-Mithila.cmd -PrepareOnly` prepares the project without opening a window. Checkpoints and display settings live in `%APPDATA%\RamayanaBowAndBough\mithila.cfg`.

| Action | Controls |
| --- | --- |
| Walk | WASD, arrow keys or the left stick. On touch, drag on the left half of the scene. |
| Run | Hold Shift while moving. |
| Orbit | Right-drag, J/L and I/K, the right stick, or drag on the right half of a touch screen. |
| Zoom and recenter | Scroll to zoom. Press V or click the right stick to return to the directed camera. On touch, double-tap the right side. |
| Lift and draw | Hold Space, gamepad A or the Lift button to approach and lift. Release early to lower the bow. After the lift latches, release and hold again to draw. |
| Story | Dialogue advances with the voices. Next advances a line and Skip scene advances the scene. Reach the palace gate to finish the road. |
| Pause | Escape, the controller’s Start button or Pause. Display and sound allows changes during the chapter. |

## Graphics and frame rate

Start with **Smooth, 30 FPS and adaptive resolution on** for the Ryzen 5 5500U and Radeon integrated graphics. A new save starts at these settings. Existing saves keep the last selection. The frame cap and graphics preset are independent. After a few seconds of play, pause and open **Display and sound**. *Last played* shows the recent average FPS, 95th-percentile frame interval and 3D render dimensions on your own machine. At 30 FPS, each frame has 33.3 ms. At 60 FPS it has 16.7 ms.

| Preset | Maximum 3D resolution at 16∶9 | Lighting and edges |
| --- | --- | --- |
| Smooth | 1152 × 648 | Baked architecture and leaf shadows with inexpensive moving character shadows |
| HD | 1600 × 900 | The same baked light plus a 320 × 320 map of the moving cast and props |
| Ultra HD | 1920 × 1080 | A 512 × 512 moving shadow map and 2× multisample antialiasing |

Adaptive resolution can reduce each 3D dimension to 70% of the current preset ceiling. UI text renders at the output resolution. The principal performances follow the chosen frame rate. Distant witnesses update less frequently. Pausing holds the 3D scene and switching away lowers the frame cap.

## Character performances

Walking advances with distance travelled. Rama’s planted foot holds its ground through a stop, and sharp reversals use an authored crossing step. The road dialogue layers gestures onto the moving arm. Vishvamitra’s staff follows his grip through walking, rest and turns. Rama’s long hair, garments and quiver respond to movement.

Holding Lift guides Rama around the witnesses and bow supports. The approach uses his actual distance travelled to advance the walk cycle. The bow has separate rising, latched, drawing and broken states. Releasing the input releases the load. Rama’s drawing arm clears the chest and returns the broken lower half to its cradle. Sita and Janaka react at different points in the lift. Rama and Sita’s wedding performance brings their hands together and shifts their gaze between the hands and each other.

At 1.70 m/s in a simulated 60 Hz walk, the lower heel or forefoot marker sat a median of 4.0 mm above the road during support. The first 3D gait in this pass measured 28.7 mm against the same contact plane. Its 90th-percentile horizontal speed fell from 0.249 to 0.033 m/s. During the wedding, the palm centres stayed within 7.8 cm for 4.1 seconds.

From five starting positions at each frame cap, all 10 assisted approaches reached the bow without contacting a witness or support. The longest took 5.6 seconds.

## Windowless measurements

The hardware-accelerated tests ran at 1920 × 1080 on an Intel Core i7-1185G7 with Iris Xe and 32 GB of RAM. Dialogue and audio played at normal speed with adaptive resolution enabled. Each mean covers the five active scenes. Smooth at 30 FPS ran for half an hour. Each other combination covers one complete chapter. The p95 column gives the slowest of the five scene percentiles. The Ryzen 5 5500U and Radeon integrated graphics still need a direct measurement.

| Graphics | Cap | Mean active FPS | Highest scene p95 | Active intervals over 100 ms | Browser log |
| --- | ---: | ---: | ---: | ---: | --- |
| Smooth | 30 | 29.95 | 35.0 ms | 12 | Allocator error |
| Smooth | 60 | 55.63 | 26.1 ms | 0 | No error recorded |
| HD | 30 | 29.93 | 35.1 ms | 2 | No error recorded |
| HD | 60 | 53.14 | 28.8 ms | 2 | No error recorded |
| Ultra HD | 30 | 29.87 | 36.9 ms | 2 | No error recorded |
| Ultra HD | 60 | 49.10 | 33.4 ms | 2 | No error recorded |

Smooth at 30 FPS completed 21 chapters in 30.1 minutes. The Windows thermal zone recorded a median of 68 °C and a peak of 79 °C. Median package power was 19.0 W. These are whole-machine readings. Two earlier runs stopped during startup when the already-warm host crossed the 86 °C test cutoff.

Across 52,363 active frames, 12 intervals exceeded 100 ms. The longest was 883 ms. Godot logged a worker-group allocator error at browser shutdown after successful chapter completion on Smooth at 30 FPS. Full-run validation therefore failed at shutdown. The Windows executable exited with code zero and clear logs after both one chapter and 12 consecutive chapters in accelerated headless checks.

While the road was paused, the measured engine rate fell to 20.2 FPS. Simulated loss of application focus reduced it to 5.3 FPS. The test also checked that the 3D viewport stopped updating and that the same pose survived a settings change.

The browser's peak working set was 1.21 GiB. At the same road section across 20 repeat visits, the engine reported 94 nodes and 358 resources.

The keyboard/mouse run passed 14 input checks and the touch run passed 13. They cover camera orbit, movement, the interrupted lift and draw, a mid-trial graphics change, checkpoint reload, wedding contact and replay. Each run also checked 11 rendered frames. The playthrough video was recorded separately from the timing runs.

In separate traced cold runs, the largest active road interval fell from 491 to 100 ms. Moving a reverse-angle render behind the opening artwork reduced slow shader-link queries during the walk from 6 to 0. Opening preparation in those runs took 5.4 and 5.2 seconds respectively.

A separate browser check waited for the engine's exit callback after 7 accelerated chapter runs. The callback returned 0. The browser recorded these diagnostics: ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE

The Windows package and a separately prepared source cache both completed the chapter using the headless renderer. These progression checks do not measure GPU frame time. [Frame intervals and scene-by-scene results](evidence/mithila/performance.json)

## Reproduce a run

To check the opening character rig, run this in a prepared checkout. It samples the collar, shoulder, facial expressions, wrist loop and settling cloth through the road poses at both frame caps.

```powershell
. .\tools\common.ps1
$engine = Resolve-Godot
& $engine --headless --audio-driver Dummy --path .\ramayana --script (Resolve-Path .\tools\mithila\river\check_rig.gd).Path
```

The checked-in model and textures are ready to play. For art changes, the offline fit uses the cached inputs from `tools/fetch_ramayana_anatomy.py` and ten poses from `tools/mithila/river/sample_poses.gd`. Running `tools/mithila/river/author.py` against those inputs reproduced both character meshes and all seven textures byte for byte.

From a prepared Windows checkout, the following PowerShell command plays one Chapter 1 verification pass in the packaged executable using the headless display. The JSON result is written under `%APPDATA%\RamayanaBowAndBough`.

```powershell
Start-Process -FilePath .\exports\Mithila\Mithila.exe -ArgumentList '--headless --audio-driver Dummy -- --verify --mithila-only --mithila-preview --label=mithila-native-check' -WindowStyle Hidden -Wait
```

Run `python tools/fetch_windows_templates.py` and then `.\tools\build_mithila.ps1` to export the standalone Windows build. Add `-Web` with the matching Godot Web templates installed to build the offscreen QA package. The input checks use Node.js 24 or later, Playwright’s dedicated Chromium headless shell, and Python with Pillow. In a new QA checkout, install the pinned Node packages with `npm ci --prefix tools/qa`, then run `.\tools\qa\node_modules\.bin\playwright.cmd install chromium --only-shell`. Labels give each run its own evidence directory.

```powershell
node tools/review_ramayana.cjs --web-build=ramayana-web-mithila --single-compiler --external-input --mithila-preview --mithila-input --label=mithila-keys
node tools/review_ramayana.cjs --web-build=ramayana-web-mithila --single-compiler --external-input --mithila-preview --mithila-input --touch --label=mithila-touch
node tools/review_ramayana.cjs --web-build=ramayana-web-mithila --single-compiler --timed --real-story --mithila-only --mithila-preview --viewport=1920x1080 --quality=0 --cap=30 --seconds=1800 --thermal-ceiling=86 --observe-exit --label=mithila-soak
```
