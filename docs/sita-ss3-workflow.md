# Sita’s courtyard portrait and the character workflow

On 25 December 2026 Debajyothi rated **SS3, Quiet Moment, 8.5/10** and asked to keep improving it. Use this frame as the reference for Sita. SS3 means the third image in **Sita-Five-Previews**, with her eyes closed and head bowed. The earlier dialogue close-up and the lotus pose are different shots.

This was a posed Godot Web preview in Mithila’s court. The main game has not received the changes. The frame establishes what this renderer can show in a still. Open eyes, speech, hand contact and motion need separate checks.

## 26 December · Live court performance

**Awaiting review.** The campaign uses its current Sita for the silent sewing introduction. The revised face, costume, camera work and performance are contained in a separate Godot project. The previous rating applies to the original, posed SS3 alone. No replacement has been approved.

Open `exports/Sita-Performance-26-Dec/` for the new material. The [shot record](evidence/mithila/sita-court-26.json) identifies the exact build, source model, measured poses and files. `Review.html` contains all three PNGs and both MP4s. This single file works offline. In the live Windows viewer, `Windows/Sita.exe`, choose English, Hindi or **Three moments**. Space pauses or advances, H hides controls, R restarts, F11 changes full screen and Escape exits. Its save directory is `MithilaCourtStudy26`.

| Shot | Action | Script position | What to review |
| --- | --- | ---: | --- |
| 01 Gold thread | Draw the thread through the fabric | 1.532 | Shoulder slope, both hands, cloth and thread |
| 02 Quiet moment | Bow the head and close the eyes | 2.987 | Eyelids, mouth, fit of the choker and veil |
| 03 Looking up | Turn and speak | 3.913 | Gaze, highlights, smile and visible lip movement |

These positions are in the animation timeline. The 4.4-second silent introduction maps to the first 3.16 units. Speech follows the duration of the selected recording. The points are independent of device frame rate and language. A live hold stops on the first rendered frame at or after the mark.

### How to reproduce this version

1. Preserve both court archives. The new one is `exports/Sita-Court-Studio-26.zip` with a neighbouring SHA-256 file. It contains the complete `live/` project, `baseline/` files for the selective port, `source/`, `sculpt.py`, the verified Web export in `web/`, the camera script and audio capture tools. Its 3,114 payload files were verified against `checksums.json`. The newer campaign includes other changes. Never restore the court project over the game.
2. Extract it under a fresh `tools/cache/` directory. From the extracted folder, run `node capture.cjs ReviewA` with `PREVIEW_WIDTH=2560` and `LINGER=0`. Use the repository’s Playwright installation and hidden Chromium. The browser uses Ultra HD with adaptive resolution off. It enters the river banner encounter in the courtyard. The three `live` markers advance the real action and hide the interface for the capture. They apply no manual poses. Use `DUB26=hi` for the Hindi take and a fresh output label. A clean replay produced all three markers within 0.04 timeline units of the captured positions.
3. To rebuild the Windows viewer, extract `Viewer-source.zip` from the review folder to `tools/cache/viewer-source`. With Python 3.11 or newer and the local Godot 4.7.2 Windows template installed, run the command below from the repository root. Choose a new output folder each time.

```powershell
& tools/cache/ramayana-voiceenv/Scripts/python.exe tools/cache/viewer-source/rebuild.py . tools/cache/sita-review-rebuild
```

The rebuild verifies the studio archive, imports the original assets, creates a separate Windows viewer and tests both languages and all three holds in a hidden process. The compact viewer omits 703 files that this scene never uses. A clean rebuild had the same 1,548 pack entries. Godot produced different binary data in the UID cache and nine compiled scenes. `match_glbs.gd` verified the geometry, blend shapes, skeletons and skin bindings of the seven imported models in both projects. Each build passed its playback check. Use the archived Web pack and saved camera record to reproduce the reviewed framing.

### What changed in the scene

- The skinned body and drape rebuild from the archived GLB and NumPy script. The neckline now follows the chest and head, the choker follows the neck weights, and the pearls follow the shoulders. The wrist, elbow, hair and veil have separate fitting changes. The output GLB regenerated with the same SHA-256. Keep the separate expression mesh, skin textures, eye rig and portrait material together.
- The gaze, eyelids and head turn follow the embroidery and then the listener. The hand solver keeps the grip near the thread. The three measured grip gaps were about 2 mm. The carved frame, gold stitch, woven pattern and spool are scene geometry and materials.
- The three PNGs are native 2560 × 1440 Godot Web frames. The uninterrupted English and Hindi clips are separate runs of the same pack at 1440 × 810 with game audio and captions. They contain about 23 and 26 rendered frames per second respectively, encoded at 30 fps with repeated frames. Startup and the transition to Janaka were trimmed. They contain no face replacement or compositing.
- Review all three frames and the spoken clips before porting anything. Start from `baseline/` and selectively apply the approved art and acting changes to the current campaign. Leave the viewer, inspection hooks, hold controls and isolated save configuration out. Recheck other outfits and gameplay movement after approval.

## Recover the original SS3 render

- The original is `exports/Sita-Five-Previews/03-Quiet-Moment.png`. Its SHA-256 is `95af8080ff5780cfa9ae63bb06d1a17d0bf3e5b2acc5dfeee69de4bc9f0b2c41`.
- The local recovery archive is `exports/Sita-SS3-Studio.zip`. Keep it outside cache cleanup. It contains the staged Godot sources and assets, the Web export, the five original PNGs in `reference/`, the generator, its inputs, capture scripts and checksums. Generated Godot import caches and the browser profile are excluded. The exported Web build is ready for the capture script.
- The working directory is `tools/cache/sita-five-preview/`. The selected run is `kitF`. Its `views.json` lists the initial test angles. Use the [five selected presets](evidence/mithila/sita-ss3-views.json) in this repository or the archive’s top-level `views.json` for the actual selections. `verified.json` records the camera transforms, output names and hashes. The Web pack hash is `8151e6c2c986dff0bcbd3c08c6d228cd0b66afcc67b15ad79133f6eb575273bc`.
- Both `exports/` and `tools/cache/` are ignored by Git. Keep the archive when moving to another computer. The archived stage includes earlier experimental work and differs from the campaign working tree.

| Image | Preset | Review |
| --- | --- | --- |
| 01 Portrait | `portrait` | Face, gaze, chin and neck from the front |
| 02 Three-Quarter | `smiling` | Silhouette, expression, veil and earrings |
| **03 Quiet Moment** | **`peace`** | **Reference for eyelids, brow, mouth, lighting and head angle** |
| 04 Lotus | `blossom` | Elbows, wrists, fingers and prop contact |
| 05 Full Length | `full` | Shoulder width, posture, sari, feet and scale |

## Replay in isolation

When character work resumes, use a fresh directory under `tools/cache/` in the Ramayana repository. The harness uses the existing Playwright install under `tools/qa/node_modules`, the repository’s `tools/mithila/promise/probe.cjs` and a locally installed Chromium headless shell with WebGL. A copy of the probe is in `support/`. From the repository root in PowerShell, run the following with windows hidden.

```powershell
$ErrorActionPreference = 'Stop'
$stage = Join-Path 'tools/cache' ('sita-replay-' + [guid]::NewGuid().ToString('N'))
Expand-Archive -LiteralPath 'exports/Sita-SS3-Studio.zip' -DestinationPath $stage
$env:PREVIEW_WIDTH = '2560'
$env:LINGER = '0'
node "$stage/capture.cjs" Replay01
if ($LASTEXITCODE) { throw 'Check the replay logs' }
```

The output is in `$stage/kitReplay01`. Use a fresh run label each time. The harness serves the saved pack on loopback, verifies its hash, selects Ultra HD, disables adaptive resolution and starts the court scene. It holds the performance at the first frame at or after 3.745 seconds. The recorded take reached 3.7954 seconds. A new run can differ slightly in timing, ambient movement and pixels. Keep the original PNGs as the visual reference.

For a single shot, filter the extracted `views.json` to the `peace` object and retain the surrounding array. To change the look, edit the extracted `author.py` and run it against its own `base/`, or edit the extracted project directly. Running the generator rewrites its outputs. Re-export the **staged** project with Godot 4.7.2, the matching Web templates and the `Mithila Web` preset to `web/index.html` before capturing source changes. The harness reads the exported pack.

## What produced SS3

1. Start from the existing Sita rig. The staged court body is `promise-videha-v2.glb`. The desktop face is `sita-v2-portrait.glb` and the Web expression mesh is `sita-v2-expressions.scn`. The face uses `sita-v2-pigment.webp`. The free bride image informed art direction only. No external bride mesh or new MPFB rig was used.
2. In the stage’s `mithila/space/promise/`, `portrait.gdshader` reshapes the jaw, chin, cheeks, lids, brow, nose and mouth on the mesh and updates its tangent frame. The lip colour follows the lip UV mask. `sita_acting.gd` and `sita_posture.gd` tune expressions, neck and clavicles. `temple.gd` fits a gold and pearl surround to the ruby. `focus.gdshader` and `grade.gdshader` set focus and colour.
3. The preview uses `gold_stitch.gd` and `qa/input_state.gd` to hold the court performance, hide the interface, other actors and sewing props, then set each pose, expression, camera and light. The lotus is geometry placed using the palms. Its own preset adjusts the individual finger joints. SS3 has no flower.
4. For `peace`, the eye-relative camera uses 32° yaw, 1.54 m radius, +0.054 m elevation and 14.69° vertical field of view. The aim shifts 0.061 m sideways and 0.047 m down. Blur is 0.76. The actor offset is +0.30 m on X and +0.71 m on Z. Head pitch is 10.4°, turn 2° and tilt −1.9°. Expression weights are blink 1, squint 0.34, welcome 0.49 and smile 0.28. Sun is 0.29, shade 0.51 and mist 0.85. Preserve the defaults in the archived controller for omitted fields.

## Reuse for one character at a time

Keep the character’s own mesh, proportions, rig and expression channels as the starting point. Refit the face landmarks, jewellery and costume for that actor. Reuse the shot types and validation process. Sita’s vertex offsets, eye coordinates and head angles are specific to her.

Capture the strongest close-up, three-quarter view and full-body or action view in the engine. Check gaze and eyelid closure, neck and shoulder proportions, hands, fabric and prop contact. Keep the approved PNG, exact settings, source snapshot and a separate run label. Share only the strongest current frames for feedback before a wider rollout.

When integrating, port the chosen art and performance changes into the current game selectively. Leave behind the frozen timeline, hidden actors, camera overrides, manual facial weights, QA prop and UI suppression. Test open eyes, blinks, turning, both speech languages, costume changes and gameplay movement. Check mobile and Web frame times separately. Follow [the campaign priorities](../README.md#campaign-priorities) before starting character work.
