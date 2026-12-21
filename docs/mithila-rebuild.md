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

Use the same original input set for both costumes. Here `ART` is a clean directory containing `promise-videha.glb`, `promise-bride.glb` and `sita-portrait.glb` after `tools/mithila/figure/finish_cast.py` and `tools/mithila/figure/lotus_portrait.py`. Keep `sita_cuffs.json` beside `sita_cuffs.py`. The inputs for this version are also available at `67985d4`. Extract them in an empty working folder under `tools/cache` to avoid applying the fit twice.

Use the Sita pose capture from `tools/mithila/cast/contact_poses.gd` for the court and wedding. The lighting command below can produce this JSON if it is missing. The command runs a full lighting bake for both Sita and Malini, so a direct capture with the same headless arguments from `check_silk.ps1` is faster when preparing the inputs.

```powershell
New-Item -ItemType Directory -Force tools/cache/sita-source | Out-Null
git archive -o tools/cache/sita-source/models.tar 67985d4:ramayana/mithila/space/art promise-videha.glb promise-bride.glb sita-portrait.glb
tar -xf tools/cache/sita-source/models.tar -C tools/cache/sita-source
python tools/mithila/figure/sita_court.py --source tools/cache/sita-source --output tools/cache/sita-fit --poses tools/cache/cast16/sita-poses.json
```

Copy the three resulting GLBs to `ramayana/mithila/space/art` before the expression, silhouette and skin bakes. The initial cast rebuild can overwrite the tailored bodies, so run it only before these steps.

```powershell
& ./tools/mithila/figure/bake.ps1 -Roles @('sita')
& ./tools/mithila/figure/check_silk.ps1 -BakeLight -SkipMotion
```

Check the folded sari in the garden as well as the handoff at the fire. A useful view of the lifted cuff is the fifth line at the wedding. For the full veil, follow the pair as they circle the fire.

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
