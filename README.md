# Ramayana · The Bow and the Bough

The [Windows campaign](Play-Mithila.cmd) on this branch spans ten chapters. Each chapter has its own checkpoint. **Journey map** shows your position. From the title, select a chapter and open **View route** to revisit an earlier place without replacing your save.

- **I · Mithila** follows Rama and Lakshmana through Tataka’s forest, the defence of Siddhashrama, Janaka’s court, the bow trial and the wedding.
- **II · Ayodhya** follows the family into exile and returns with Bharata to the regency at Nandigrama.
- **III · Dandaka** covers the encounter with Viradha, life at Panchavati and the battle against Khara.
- **IV–VII** follow the golden deer, the brothers’ search, the alliance at Kishkindha and Hanuman’s journey to Sita.
- **VIII–X** cover the crossing to Lanka, the siege, the last battle and the return to Ayodhya.

A new journey starts on **Medium**. In **Settings and access** or the pause menu, switch between Very Easy, Easy, Medium, Hard and Pro, even during a fight. The game remembers your choice. Voices default to Hindi for Indian device settings and English elsewhere. Choose either voice language at any time. The change applies to the next line. Subtitles and menus stay in English.

**Practice** lists goals from places you have unlocked. Results stay on the device. In Chapters IV–X, **Replay a moment** reopens a completed scene or encounter with the choices you made on the way in. Your campaign checkpoint stays in place.

## Current guides

- [Campaign priorities](#campaign-priorities) · [Cast and speech checks](#cast-and-speech-checks) · [Browser delivery](docs/browser-delivery.md)
- [Controls and chapter navigation](tools/mithila/How%20to%20play.txt) · [Encounter and replay checks](docs/ramayana-gameplay-handoff.md)
- [Campaign plan](docs/ramayana-campaign-plan.md) · [Gameplay review](docs/ramayana-gameplay-review.md) · [Ayodhya guide and sources](docs/ayodhya.md)
- [Cast and scenery rebuild](docs/mithila-rebuild.md) · [Sita](docs/mithila-sita.md) · [Cinematic references](docs/ramayana-screen-study.md)

## Builds

**First Windows launch after the cast update** — Run [Play-Mithila.cmd](Play-Mithila.cmd) with Python 3.11 or newer installed. The launcher prepares the chapter models from source and sets up NumPy 2 if needed. Allow an hour or more for the first build. The local character cache alone takes about 6.5 GiB in addition to the project and build tools. Later launches reuse completed models. To prepare the same project without opening the game, run `./tools/play_ramayana.ps1 -PrepareOnly` in PowerShell.

The [campaign exporter](tools/mithila/borrowed/build.ps1) prepares Windows and optional Web builds. The [Web exporter](tools/mithila/promise/web.ps1) with `-Campaign` builds a [streamed version of all ten chapters](docs/browser-delivery.md). It loads the selected checkpoint and preserves the original animation and texture data. Generated builds and test captures stay local under `exports/` and `tools/cache/`. The [published browser version](https://deba-maity.github.io/asphalt/ramayana/) is maintained separately on `gh-pages`.

The Godot version is pinned in [engine-version.json](engine-version.json). Shared skeletons, animations and textures live in [art_reference](art_reference/). See the [project licence](LICENSE) and [asset credits](ramayana/credits/).

### Android campaign preview

On Windows, the campaign exporter accepts `-Android` alongside `-Web`. It uses the project's ARM64 release template, the local JDK in `JAVA_HOME` and the Android tools prepared by [the SDK helper](tools/fetch_ramayana_android.py). The APK is written to `exports/Dec24/Campaign/Android/Ramayana.apk`. It uses the test signing key and its own application ID, `org.bowandbough.ramayana.preview`, so it can coexist with the original app. This build is for local testing only.

For a smaller test app, `-AndroidCompact` uses the Android compact preset with packed expressions. The compact APK goes to `exports/Dec24/Campaign/AndroidCompact/Ramayana.apk`. Both preview variants share their application ID, signing key and saves. Installing one updates the other. The browser's lossless delivery checks apply only to the Web export.

The packager verifies the signature, alignment, application ID and architecture, then checks the packaged dialogue and route tables against the current campaign. With the project's Android 14 test image installed, `python tools/review_ramayana_android.py --campaign --label=campaign-android` opens the signed preview in the windowless emulator and checks for the title screen. Add `--compact` to check the smaller variant. The command uses the dedicated test emulator only.

## Campaign priorities

As of 31 December 2026, the revised cast appears in the Windows campaign and the local streamed browser build.

**Environment work on 31 December** covered the approaches to Mithila and Ayodhya, the potters’ settlement, riverbanks, forest clearings, the underground river and golden grove, the Ashoka grove, the ocean crossing, the Setu quarry, Lanka’s rooftops, Kumbhakarna’s chamber and the return flight. Project preparation [generates 22 GLBs](tools/mithila/scenery/build.py) in the local build directory. The [location table](ramayana/mithila/space/scenery/setting.gd) selects the models for 88 campaign locations on Windows and in the browser. The opening defence in Ayodhya uses a smaller set until the palace comes into view.

**Next working day** — Continue with environments. Check the edges of forest clearings and caves from walking height, the Himalayan ridgeline in flight and the distant coast from the sea and Pushpaka. Break up the regular foam around Mainaka and the angular silhouettes of the cliffs. Keep jump targets, sightlines, navigation, cast detail and staggered loading intact. Check [browser and touch performance](docs/browser-delivery.md) as the routes change.

After those two workdays, revisit the Makar Sankranti target using the measured loading times, a continuous playthrough and tests on physical devices. Allow time for checkout, purchase recovery and platform review.

1. **Keep all ten chapters playable.** Preserve saves, voice caches, animation, materials and full texture detail, including on Data Saver. Test cold starts, movement, transitions and memory use on laptops and physical phones. Check touch and controller support, subtitles, voice timing and both languages. Have a fluent Hindi speaker review pronunciation and meaning. Playtest [difficulty](ramayana/mithila/space/promise/challenge.gd) with first-time and experienced players.
2. **Review the cast in motion.** The target for the weakest frame is 9/10 for leads and 8/10 for the supporting cast. Inspect faces, shoulder and waist proportions, wrists, grips, clothing and foot contact through transitions. Keep new studies separate until approved. Preserve the [original Sita SS3 study and recovery archives](docs/sita-ss3-workflow.md).
3. **Defer billing and payment tests until after the cast review.** The [access controller](ramayana/mithila/space/promise/game_access.gd) currently runs a free preview. Keep localhost free. The proposed release offers one free journey through Kumbhakarna’s introduction (`drumsbelow` to `stonepath`), ₹25 for one resumable playthrough ending at the credits (`abhisheka` to `credits`) and ₹200 for permanent access with replays. Real purchases will require platform checkout, verified entitlements and restoration across devices. Publishing the build does not activate billing.

### Cast and speech checks

The [studio source](exports/Cast-Refinement-28/Source/) and [roster](ramayana/mithila/space/company/roster.json) feed [cast preparation](tools/mithila/company/prepare.py). The [loader](ramayana/mithila/space/company/library.gd) uses 201 role and costume scenes and 51 crowd variants. The [performance controller](ramayana/mithila/space/company/perform.gd) and [motion transfer](ramayana/mithila/space/company/motion.gd) apply gestures, combat poses and dialogue.

Use an isolated profile with `tools/cache/mithila-player/project`. Run [check_cast.gd](tools/mithila/company/check_cast.gd) headlessly at `--fixed-fps 30`, followed by `-- --external-input --mithila-preview --label=cast-check` and one of `--stances`, `--strides` or `--contacts`. For story props and alternate routes, use `--journey <completed-test-journey.json>` with `--props`, `--activities` or `--walk-ups`. Watch the wedding lift, Angada’s gestures, Lakshmana’s offering bowl and Indrajit’s weapon changes during play.

After dialogue changes, keep `tools/cache/campaign-speech` and run these commands in the local voice environment. Use `--field` or `--events` on the recording command for changed action cues or conditional dialogue.

```powershell
$env:PYTHONUTF8 = "1"
$env:RAMAYANA_VOICE_MODEL = (Resolve-Path "tools/cache/release25/kokoro.onnx").Path
$python = "tools/cache/ramayana-voiceenv/Scripts/python.exe"
& $python tools/mithila/record_campaign.py en
& $python tools/mithila/record_campaign.py hi
& $python tools/mithila/check_voice_packs.py
```
