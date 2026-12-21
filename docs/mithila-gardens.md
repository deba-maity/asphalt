# Gardens and river paths

Select **Hide trail** while walking, then leave the controls alone for just over four seconds. The interface clears so you can watch the garden. Move the mouse, tap or use a key to bring it back. Select **Guide** to restore the route. On a keyboard, G and H toggle the same setting. Dialogue, nearby actions, the map and timed activities keep their controls.

## Places to review

| Location | What to look for |
| --- | --- |
| River crossing | Turn toward the flowering trees on the approach to the boats. The undergrowth should stop at the water and the trail should stay open. |
| Mithila market | Look up through the arch. Compare the marigolds, trailing flowers and shaded stalls in daylight and along the evening wedding road. |
| Palace pools | Walk around the basins to see the lotus pads, falling water and the tree reflections. Walk under the branches and stop again. Loose petals should settle. |
| Wedding road | Watch the rows of lamps catch during the lighting sequence. The flame, bowl highlights and light cast on the paving use the same switches. |
| The Tamasa and the Sarayu | Look toward the opposite shore. Glints on the water, the light behind the trees and the riverbank change with the time of day. |
| Prayaga and Chitrakuta | Compare the shade at the banyan with the sunlit path, stone ridges, flowers and grass near the hermitage. |

The mango groves in [the description of Ayodhya](https://www.valmikiramayan.net/utf8/baala/sarga5/balaroman5.htm) and the flowering kimshuka trees on [the approach to Chitrakuta](https://www.valmikiramayan.net/utf8/ayodhya/sarga56/ayodhyaroman56.htm) informed the planting. The garden layout, flower colours and lighting are artistic choices. [Sita and the other women](mithila-sita.md) have a separate modelling and animation guide.

## Rebuild the scenery

The derived meshes and textures live in `ramayana/mithila/space/art`. The game and regular export use these directly. Rebuild them only when changing the source geometry or lighting. Work from the repository root in PowerShell.

The offline tools use Godot in headless mode, Python with NumPy, SciPy, Pillow and embreex, and the local compiler for the C# sky renderer. The architecture unwrap uses the Blender 4.5 Python interpreter under `tools/cache/blender` and xatlas in `tools/cache/cast16/xatlas311`. A Windows build prepares the staged project used by the texture encoder.

```powershell
./tools/build_mithila.ps1
$groves = 'tools/mithila/groves'
$cache = 'tools/cache/grove19'
$art = 'ramayana/mithila/space/art'

& "$groves/render.ps1" -Name petal-grove -Size 512 -Samples 48 -Rays 24
& "$groves/plant.ps1" -Atlas petal-grove
& "$groves/render.ps1" -Name light-final -Size 768 -Samples 36 -Sun
& "$groves/render.ps1" -Name forest-dust -Size 1536 -Samples 12 -Rays 12 -Soil
& "$groves/sky.ps1" -Name sarad -Size 4096 -Samples 25 -Workers 2
& "$groves/courts.ps1"

Copy-Item -LiteralPath "$cache/light-final.webp" -Destination "$art/road-arbour.webp"
Copy-Item -LiteralPath "$cache/forest-dust.webp" -Destination "$art/road-forest-floor.webp"
Copy-Item -LiteralPath "$cache/sarad.webp" -Destination "$art/road-heavens.webp"
```

The canopy light bake reads the first two tiles of the branch render. Keep the name `petal-grove` when regenerating these tiles. Use `-Resume` on the branch render after an interruption with unchanged models and sample settings.

## Check a build

```powershell
./tools/build_mithila.ps1
./tools/mithila/groves/check.ps1
./tools/mithila/kosala/verify.ps1 -East -Revisit
python tools/mithila/cast/zip_windows.py
./tools/mithila/promise/web.ps1
python tools/mithila/promise/delivery.py --compact
python tools/mithila/cast/check_packages.py
node tools/mithila/promise/sample.cjs --compact --normal --touch --label=groves-touch
node tools/mithila/promise/sample.cjs --compact --normal --kosala --label=groves-ayodhya
node tools/mithila/promise/sample.cjs --compact --walkthrough --skip --probe --check-replay --quality=0 --size=1152x648 --label=groves-walk
```

For the appearance check, try both Smooth and Ultra HD. On Smooth, the grass covers a smaller radius, with fewer petals and less atmospheric lighting. Compare camera angles at matching positions. Wind and body poses can differ slightly between takes. Real-time performance depends on the GPU, browser cache, resolution and settings. The headless checkpoint test advances the simulation independently of wall time.

### Watching the scenery with touch controls

In a fresh browser profile, try the following sequence. Each row records the December 19 result with Chromium touch emulation. The first two checks used a 1024 × 576 viewport, the third used 1280 × 720.

| Where | Actions | Result |
| --- | --- | --- |
| Palace garden, on the path to the blue pennant | Face the pools under the pink tree. Select **Hide trail**, wait for the interface to fade and leave it untouched for another 34 seconds. Tap where Pause used to be. | The view stayed clear. The tap restored the controls without pausing. Map, Close and Guide worked. |
| Chitrakuta, while carrying timber | Repeat the same sequence facing the flowering trees. | The view stayed clear. The tap restored the controls and the local map showed the current task. |
| Palace pools, before the first interaction | From Pause, select **Display and sound**. Try Ultra HD, HD, Smooth, Ultra HD and Smooth in that order. Return to the game between changes. | The party stayed at the same coordinates through all five changes. In this run the render surface returned to 1152 × 648 on Smooth and 1280 × 720 on the other presets. |

For a separate check near a character, walk up until the interaction appears. Leave the controls alone. The action should remain visible. A hidden interface must never cause a tap to skip a line or confirm a choice.

## Browser timing check on December 19, 2026

Each run started a fresh local Chromium profile at 1152 × 648 on Smooth with adaptive resolution. The driver skipped the opening dialogue, shot the three practice targets, crossed the pontoon bridge with keyboard input and stopped at the sluice. During the bridge crossing both runs reported a 1048 × 590 render surface at the last sample. The numbers below come from the browser frame intervals in the two gameplay states.

| Scene | Build | Frames | Median | 95th percentile | Longest |
| --- | --- | ---: | ---: | ---: | ---: |
| Practice | Before scenery changes | 167 | 33.3 ms | 34.9 ms | 7,826.6 ms |
| Practice | Updated | 164 | 33.4 ms | 34.8 ms | 69.2 ms |
| Bridge | Before scenery changes | 902 | 33.3 ms | 34.9 ms | 55.2 ms |
| Bridge | Updated | 902 | 33.3 ms | 34.9 ms | 51.5 ms |

The first appearance of the bow and targets previously triggered four slow WebGL program checks. The archery equipment now shares the material used on the second chapter’s range. A cold start still included a 9.5-second interval in the opening story state. These are single runs with the browser probe on one machine. They cannot establish frame rates on physical phones.

To repeat the timing check, run the walkthrough command above with `--stop=ford-2` and omit `--check-replay`. Use distinct labels for each version. Compare the `ford|range|0|practice|0` and `ford|roam|1|bridge|0` entries in `samples` in the resulting `trace.json`.
