# Rebuilding the Mithila cast and scenery

The finished meshes, texture maps and voice takes are tracked with the game. A normal release build uses those files directly. The following steps are for artists making another pass on the characters.

## Character references

Hanuman describes Rama's broad shoulders, long arms, strong neck, well-covered collarbones and balanced limbs. He also says that Lakshmana resembles his brother. See [Hanuman’s account in Sundara Kanda 35](https://sanskritdocuments.org/sites/valmikiramayan/sundara/sarga35/sundara_35_prose.htm). [Bala Kanda 50](https://valmiki-ramayana.vidhyamitra.com/1/50/) describes how the two young archers look to Janaka.

Sita describes the shape of her brows, her fine dark hair and the proportions of her limbs in [Yuddha Kanda 48](https://sanskritdocuments.org/sites/valmikiramayan/yuddha/sarga48/yuddha_48_prose.htm). [Aranya Kanda 52.19](https://heritage.iitk.ac.in/VRAM/3.52.19) also describes her forehead.

These descriptions guide the silhouettes. The measurements, facial contours, colours, jewellery, expressions and relative amount of muscle are artistic decisions for this game.

[Vishvamitra's history as a king](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga51/bala_51_prose.htm) and [his life of austerity](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga65/bala_65_prose.htm) guided his bearing. He has defined shoulders and a lean waist. His free arm swings clear of the ochre fold while his other hand plants the staff.

[Dasharatha's prowess as a chariot warrior](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga6/bala_6_prose.htm) suggested a heavy chest and upper arm. The elbows open around the new rib cage as he joins his hands. [Janaka tells the story of the bow and ploughing the field](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga66/bala_66_prose.htm). I gave him a sturdy mature build. Ketu and Malini were designed around the work they do in this game's procession. The proportions for all five are artistic choices.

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

## Supporting cast

1. Run `tools/mithila/figure/household_dress.py` against the pinned pre-change bodies. Rebuild their silhouettes with `./tools/mithila/figure/bake.ps1 -BodyOnly -Roles @('janaka','malini','vishvamitra','dasharatha','ketu')`.
2. With the company takes from `movement.gd` in the cast cache, run `visitors.py` and `visitor_shadows.py` in that order. Run `tools/mithila/cast/bake_guests.gd` in headless Godot with the absolute cache and art directory paths as user arguments, both with trailing slashes.
3. Use a fresh staged project from `Initialize-MithilaProject` to run the headless scripts in `tools/mithila/promise`. Run `check.gd` for crossing and route coverage, `check_households.gd` for contact and resumption, `check_hosts.gd` for approaches and `check_claimants.gd` for grips, release and interruption.

## Gardens and lighting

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
