# Rebuilding the Mithila cast and scenery

The finished meshes, texture maps and voice takes are tracked with the game. A normal release build uses those files directly. The following steps are for artists making another pass on the characters.

## Body and costume sources

Start with the six original `promise-*.glb` bodies from `67985d4` in a separate working directory. Baking the shipped bodies a second time would duplicate parts such as the loose hair and would widen the shoulders again. The tools use the existing portrait build environment with Python, NumPy, SciPy, Pillow and embreex. Work from the repository root. Keep the game's checked-in import identifiers when replacing a GLB.

Use `tools/mithila/cast/contact_poses.gd` with the original cast in the headless Mithila project. Pass the character, comma-separated scenes and absolute JSON output path after Godot's `--`. The outputs go in `tools/cache/cast16/<character>-poses.json`.

| Character | Scenes | Sampled poses |
| --- | --- | ---: |
| rama | road,janaka,wedding | 56 |
| lakshmana | road,janaka,wedding | 27 |
| vishvamitra | road,janaka,wedding | 29 |
| ketu | janaka | 14 |
| janaka | janaka,wedding | 21 |
| dasharatha | janaka,wedding | 14 |
| sita | janaka,wedding | 34 |

With the six original male bodies in `WORK/source`, use these steps in order. Each output directory is a separate stage so the measurements and renders can be compared.

```text
python tools/mithila/cast/musculature.py WORK/source WORK/torso rama lakshmana vishvamitra ketu janaka dasharatha
python tools/mithila/cast/throat.py WORK/torso WORK/collar rama lakshmana vishvamitra ketu janaka dasharatha
python tools/mithila/cast/hairline.py WORK/collar WORK/hair
python tools/mithila/cast/shoulder_fit.py WORK/hair WORK/fit rama lakshmana
python tools/mithila/cast/shoulder_fit.py WORK/collar WORK/fit vishvamitra ketu janaka dasharatha
python tools/mithila/cast/vanes.py WORK/fit WORK/archers
```

Take Rama and Lakshmana from `WORK/archers` and the other four characters from `WORK/fit`. Compare the opening walk, the full draw and Rama lifting the bow. The road quiver follows four separate arrow bones. Check its bindings with the camera behind the shoulder and during Rama's turn to Lakshmana.

## Sita

The Vaidehi head is shared by Mithila, Ayodhya and Dandaka. Its source is the independent Blender surface in `02-Vaidehi.blend`. The tracked `tools/mithila/figure/vaidehi/head.npz` stores the game-resolution samples in sculpt millimetres, their original vertex indices, triangle layout, parameter coordinates and linear pigment. The private Blender source is only needed to resample the sculpt.

Use Python with the packages in the figure notes, Godot and Blender 4.5 LTS for the studio check. Run from the repository root in PowerShell. Extract the fittings and the costumes from the same revision so the original neck and earring positions remain in register.

```powershell
$w = 'tools/cache/vaidehi-rebuild'
$art = 'ramayana/mithila/space/art'
$figure = 'tools/mithila/figure/vaidehi'
New-Item -ItemType Directory -Force -Path "$w/source","$w/fit" | Out-Null
git archive -o "$w/source.tar" 7113428:ramayana/mithila/space/art sita-portrait.glb promise-videha.glb promise-bride.glb
tar -xf "$w/source.tar" -C "$w/source"
python "$figure/portrait.py" --source "$w/source" --output "$w/fit"
if ($LASTEXITCODE) { throw 'Vaidehi fitting failed' }
```

To resample a local copy of the original Blender study, use the optional step below. The first script reads the original quad layout, restores the lip and eyelid openings, closes both poles and selects the denser rows at the lids and lips. If the sample count or order changes, update the identity check and the expected vertex count in `verify_bake.gd` after reviewing the new topology.

```powershell
$blender = 'tools/cache/blender/blender-4.5.16-windows-x64/blender.exe'
$study = 'exports/Sita-Next/Designs/2/02-Vaidehi.blend'
$job = Start-Process -FilePath $blender -WindowStyle Hidden -Wait -PassThru -ArgumentList @(
    '--background','--factory-startup','--disable-autoexec','--python-exit-code','1',
    '--python',"$figure/vaidehi_extract.py",'--',$study,"$w/head.npz"
)
if ($job.ExitCode) { throw 'Sculpt extraction failed' }
python "$figure/portrait.py" --grid "$w/head.npz" --source "$w/source" --output "$w/fit"
if ($LASTEXITCODE) { throw 'Vaidehi fitting failed' }
```

`portrait.py` fits the crown under the veil, builds the eyes, eyelids and oral lining, registers the lobes and joins the head to the costume boundary. Each upper lid carries 52 curved lashes and each lower lid carries 24. All three points along each shaft use the same interpolation between the two nearest lid attachments. The input portrait supplies only the teeth, nose ornament, expression names and the location of the shared boundary. `vaidehi_contour.py` shapes the cheeks, jaw and lip rolls on the neutral sample after the expression displacements are calculated. Keep that order when rebuilding so the corners of the mouth stay attached. `vaidehi_motion.py` defines the expressions in the same coordinate system as the sculpt. `vaidehi_skin.py` builds the UV atlas, paints the brow hairs, lid creases and lip borders, then adds fine skin relief. The iris, pupil and tear film use the Sita branch in `portrait.gdshader`. The two costumes remain at the source revision. The earlier `sita_court.py` and `sita_complexion.py` create a different head and atlas.

Install the fitted files together. Regenerate both Web expressions and light transfer after geometry changes. The Web player uses the packed expression scene, and Windows loads the GLB directly.

```powershell
foreach ($asset in 'sita-portrait.glb','sita-pigment.webp','vaidehi-normal.webp') {
    Copy-Item -LiteralPath "$w/fit/$asset" -Destination $art -Force
}
& ./tools/mithila/figure/bake.ps1 -Roles @('sita')
& ./tools/mithila/figure/check_silk.ps1
& ./tools/mithila/figure/check_silk.ps1 -BakeLight -SkipMotion -SitaOnly
& ./tools/mithila/figure/sita_studio/build.ps1 -Check
& ./tools/mithila/figure/sita_studio/build.ps1 -Daylight -Check
```

The last two commands pack and reopen `Sita.blend` and `Sita-Daylight.blend` under `tools/cache/sita23/studio/package-test/` for verification. See the [studio notes](../tools/mithila/figure/sita_studio/README.md). Check Sita speaking in the garden, turning and walking at the fire, leaving Ayodhya and speaking in the forest.

## River, buildings and sound

For a clean checkout, run `tools/mithila/promise/web.ps1` once. This prepares the staging project at `tools/cache/mithila-stream/project`. Work from the repository root in PowerShell. The commands below rebuild the river assets in that project. Inspect the results before replacing the corresponding files in `ramayana/mithila/space`.

```powershell
. ./tools/common.ps1
$godot = Resolve-Godot ''
$project = (Resolve-Path 'tools/cache/mithila-stream/project').Path
foreach ($job in 'groves/videha','promise/bake_works') {
    $program = (Resolve-Path "tools/mithila/$job.gd").Path
    $log = Join-Path $script:RepoRoot ('tools/logs/' + (Split-Path $job -Leaf) + '.log')
    Invoke-Godot $godot @('--headless','--audio-driver','Dummy','--path',$project,'--script',$program) $log
}
```

The outputs are `mithila/space/art/road-videha.res` and `mithila/space/ford-works.res`. The city mesh and its river elevation are baked together. The release pin and gate must use the same pivot as the target in `woodwork.gd`. Run `tools/mithila/promise/check.gd` against the new staging project to check both crossing states, the lever, the waterline and flight paths.

To rebuild the court furniture, chariot and cottage, run `python tools/mithila/kosala/workshop.py` and pass the absolute paths of `tools/cache/kosala/craft.bin` and a new output resource to `tools/mithila/kosala/bake.gd` after Godot's `--`. Compare the generated meshes against `art/kosala-craft.res`. Keep the moving roof panel separate from the fixed roof. The cane stems and folded leaves use material index 0 for their distinct shading.

Run `python tools/mithila/promise/impacts.py` with NumPy, SciPy and SoundFile installed to synthesize the straw, peg and sliding timber effects. The wingbeats are generated by `flight()` in `tools/mithila/promise/nature.py`. They do not need a field recording. Check the Chapter III dialogue package with `python tools/mithila/dandaka/audio_check.py`.

## Testing a packaged build

Use the project’s Godot version and a built Windows pack. The checks below use test profiles and run headlessly. The second route switches to the stone ledge. With `-Defeat`, the tester deliberately misses selected openings once. Use `-Quick` for a coarse smoke test and leave it off to measure the simulated route at 30 Hz.

```powershell
& ./tools/mithila/kosala/verify.ps1 -Quick -East -Revisit
& ./tools/mithila/dandaka/verify.ps1 -Voices
& ./tools/mithila/dandaka/verify.ps1 -East -Voices -Reload -Defeat -Revisit -Journal
```

Run the browser checks after building the compact release and installing the project’s browser testing dependencies. The first two commands each open a clean browser profile, use the touch controls and check the save after a reload. The third loads encounter checkpoints and presses ordinary keys to complete them.

```powershell
node tools/mithila/promise/sample.cjs --compact --normal --touch --size=915x412 --label=touch-release
node tools/mithila/promise/sample.cjs --compact --normal --dandaka --touch --size=915x412 --label=forest-release
node tools/mithila/promise/sample.cjs --compact --dandaka --kosala --inspect-promise --quality=1 --size=1280x720 --forest-actions --list=atri.2.act,agastya.3.act,viradha.3.act,lances.0.act,janasthana.0.act,trishira.1.act,khara.4.act --label=forest-controls
```

For the first visit to the sluice, measure the time between the hit and the cut to the gate on a fresh browser launch. The shared rehearsal loads Vishvamitra’s beard shader with the other costume materials. A later pass in the same browser will already have its programs in memory and can miss a first-use pause.
