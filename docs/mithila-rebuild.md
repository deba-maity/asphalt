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

Rebuild from the neutral expression cage in `67985d4` and the two fitted costumes and skin atlas in `ae03f63`. Applying the sculpt to the shipped head a second time would move the mouth and eyes off their marks. The tools use Python with the packages in the figure notes, Blender 4.5 LTS and Godot. Run from the repository root in PowerShell. The commands in the first block write to the cache.

```powershell
$w = 'tools/cache/sita-rebuild'
$art = 'ramayana/mithila/space/art'
$figure = 'tools/mithila/figure'
New-Item -ItemType Directory -Force -Path "$w/cage","$w/tailor","$w/fit" | Out-Null
git archive -o "$w/head.tar" 67985d4:ramayana/mithila/space/art sita-portrait.glb
tar -xf "$w/head.tar" -C "$w/cage"
git archive -o "$w/dress.tar" ae03f63:ramayana/mithila/space/art promise-videha.glb promise-bride.glb sita-pigment.webp
tar -xf "$w/dress.tar" -C "$w/tailor"
python "$figure/sita_court.py" --source "$w/cage" --costumes "$w/tailor" --output "$w/fit"
if ($LASTEXITCODE) { throw 'Sita geometry failed' }
$blender = 'tools/cache/blender/blender-4.5.16-windows-x64/blender.exe'
foreach ($task in @("sita_complexion.py -- $w/tailor/sita-pigment.webp source_assets/ramayana/sita-painting.png $w/fit/sita-pigment.webp", "bridal_weave.py -- source_assets/ramayana/wedding-lotus.png $w/fit")) {
    $result = Start-Process -FilePath $blender -ArgumentList "--background --factory-startup --threads 2 --python-exit-code 1 --python $figure/$task" -WindowStyle Hidden -PassThru -Wait
    if ($result.ExitCode) { throw "Sita map failed $task" }
}
```

The original AI-generated portrait in `source_assets/ramayana/sita-painting.png` is the likeness and colour reference. The earlier front and profile plate in `source_assets/ramayana/sita-turn.png` helps establish the depth of the nose, lips and chin. `sita_court.py` fits the facial planes, eyelids, mouth lining and inner eye to a common volume. All 28 expressions share the same subdivision stencil and head-local coordinates. The gold hoop follows the moving nose pin.

`sita_complexion.py` registers the two sides of the three-quarter painting separately to the facial UVs and bakes pigment in Blender. The iris, eyelid margins and mouth interior remain independent moving surfaces. `court_gold.py` and `temple_waves.py` fit the gold, jasmine and hairline to both costumes. The game loads the same head and expression library in Mithila, Ayodhya and Dandaka.

After inspecting the results, install the three meshes and three textures, rebuild the expression data and silhouettes and test the rig. The lighting pass samples the court and wedding poses for Sita alone.

```powershell
foreach ($asset in 'sita-portrait.glb','promise-videha.glb','promise-bride.glb','sita-pigment.webp','kumkum.webp','sita-veil-weave.webp') {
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
