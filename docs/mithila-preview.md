# Mithila · Chapter 1

[Watch the chapter playthrough with game audio](evidence/mithila/chapter-1.mp4) · [See the full-draw gameplay frame](evidence/mithila/bow-trial.png)

Walk with Lakshmana and Vishvamitra to Mithila, meet Janaka, take the weight of Shiva’s bow and complete the wedding. Dialogue advances with the voice performances. The bow trial waits for your input. The preview ends at the wedding and offers a replay.

## Play on Windows

If you have the local Windows export, run `exports\Mithila\Mithila.exe` directly. To play from source, open PowerShell in your existing repository and run these commands.

```powershell
git fetch origin
git switch ramayana-first-three
git pull --ff-only origin ramayana-first-three
.\Play-Mithila.cmd
```

The launcher downloads the pinned Windows Godot engine if needed, checks its checksum and prepares the Chapter 1 assets. A later launch reuses the local import. You can run `Play-Mithila.cmd -PrepareOnly` to prepare the project without opening a game window. The preview keeps its checkpoint and display settings in `%APPDATA%\RamayanaBowAndBough\mithila.cfg`.

| Action | Control |
| --- | --- |
| Walk to the palace or approach the bow | A and D, left and right arrows, or left stick. Hold Shift for a brisker walk on the road. |
| Lift | Hold Space or the on-screen Lift control. Releasing early eases the bow back down. |
| Draw | Once the bow is upright, release, then hold again. Hold through the break. |
| Follow the story | Let the dialogue play, select Next for the next line, or use Skip scene. Walk to the palace gate to finish the road. |
| Pause | Escape or Pause. Display and sound lets you change settings and resume in place. |

## Picture and performance

**Smooth at 30 FPS with adaptive resolution on** is the starting profile for the Ryzen 5 5500U laptop. Set the frame cap independently to 30 or 60 under **Display and sound**. Higher picture settings retain the same actions, animation poses and input timing.

| Preset | Maximum scene resolution at 16∶9 | Effects |
| --- | --- | --- |
| Smooth | 1280 × 720 | Compact environment paintings, foot dust, fire and four embers |
| HD | 1600 × 900 | Finer paintings, foreground foliage, drifting leaves and eleven embers |
| Ultra HD | 1920 × 1080 | Highest painting detail, denser leaves, twenty embers and stronger water detail |

Scene resolution also follows the window size. Adaptive resolution can reduce each scene dimension to 72% of its current preset ceiling and recover when time permits. Text and controls render at the output resolution. Pausing holds the scene, and losing window focus lowers the frame cap.

## Measured performance

The final build ran in a windowless, hardware-accelerated Chromium shell at 1920 × 1080 on an Intel Core i7-1185G7 with Iris Xe graphics and 32 GB of RAM. Dialogue, audio, camera movement and adaptive resolution were enabled. The native Windows package was checked separately for progression. The Ryzen 5 5500U and Radeon integrated graphics still need a direct measurement.

| Graphics | Cap | Mean active FPS | Highest scene p95 | Longest active frame |
| --- | ---: | ---: | ---: | ---: |
| Smooth | 30 | 29.99 | 34.7 ms | 69.8 ms |
| Smooth | 60 | 59.93 | 18.1 ms | 59.2 ms |
| HD | 30 | 29.98 | 35.4 ms | 89.4 ms |
| HD | 60 | 59.90 | 18.3 ms | 73.5 ms |
| Ultra HD | 30 | 29.97 | 35.1 ms | 113.0 ms |
| Ultra HD | 60 | 59.89 | 18.1 ms | 98.1 ms |

Smooth at 30 FPS completed 8 consecutive chapters in 11.2 minutes. Across the five active scenes it recorded 0 frame intervals over 100 ms. The Windows platform sensor recorded a median of 56 °C and peaked at 80 °C during startup. After the first 30 seconds its highest reading was 61 °C. Median package power was 12.7 W. GPU die temperature was unavailable. Each other profile played one complete chapter.

Mean FPS uses total frames divided by elapsed active-scene time. The p95 column shows the highest of the five individual scene percentiles. Initial asset loading, shader setup, menus and scene preparation are measured separately. During first-use shader setup an establishing painting stays on screen, then the actors and opening voice enter together. [Measurements by scene and preset](evidence/mithila/performance.json)

## How the characters move

Rama and Lakshmana use original painted poses. Each walk is split into a body, two arms and two legs so a hand can pass across the chest. The walk follows distance travelled, blends into planted stops and turns through a front-facing pose. In the trial, a second set of full-body paintings follows the player’s lift and draw. Hand positions drive the bow grip and string. Speech timing drives mouth movement during the spoken scenes.

The chapter plays from a directed 2.5D camera. Background lighting and most fine detail live in the paintings. Moving shadows, water, foliage, fire and dust are drawn at runtime. The 90-second recording runs continuously from the title through the wedding and ending card. It uses keyboard input, the HD preset and the 30 FPS cap at 1280 × 720. [Recorded playthrough](evidence/mithila/chapter-1.mp4)

## Rebuild and verify

The Windows executable and an independently prepared checkout both completed all five scenes with normal dialogue timing in a headless native run. Preparing a clean source copy from an empty import cache took 13.4 seconds with the engine already installed here. A second preparation took 1.4 seconds.

The player launcher requires Windows PowerShell and the pinned Godot engine. The animation source drawings and correspondence maps are checked in. To edit the motion maps, use Python with NumPy, OpenCV and Pillow, then run `python tools/mithila/bake_motion.py --track oath`, `--track walk-rama` or `--track walk-lakshmana`.

To export a standalone Windows build, install the pinned Windows templates with `python tools/fetch_windows_templates.py`, then run `.\tools\build_mithila.ps1`. Adding `-Web` also builds the offscreen QA version with matching Web export templates installed.

The real-input tests use Playwright’s dedicated Chromium headless shell and Python with Pillow. Run the following from a prepared QA checkout.

```powershell
node tools/review_ramayana.cjs --web-build=ramayana-web-mithila --external-input --mithila-preview --mithila-input --label=mithila-keys
node tools/review_ramayana.cjs --web-build=ramayana-web-mithila --external-input --mithila-preview --mithila-input --touch --label=mithila-touch
node tools/review_ramayana.cjs --web-build=ramayana-web-mithila --mithila-preview --timed --real-story --mithila-only --viewport=1920x1080 --quality=0 --cap=30 --seconds=600 --thermal-ceiling=86 --label=mithila-smooth-endurance
```

These checks cover two changes of direction, a companion following the player to the gate, an interrupted lift and draw, bow-hand contact, graphics changes while paused, a saved checkpoint restored after reload, the wedding hand contact, the ending and replay. Captured frames are also checked for a visible painted scene.
