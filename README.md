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

- [Gameplay, speech, environment work and release pricing](docs/gameplay-and-release.md)
- [Controls and chapter navigation](tools/mithila/How%20to%20play.txt) · [Encounter and replay checks](docs/ramayana-gameplay-handoff.md)
- [Campaign plan](docs/ramayana-campaign-plan.md) · [Gameplay review](docs/ramayana-gameplay-review.md) · [Ayodhya guide and sources](docs/ayodhya.md)
- [Cast and scenery rebuild](docs/mithila-rebuild.md) · [Sita](docs/mithila-sita.md) · [Cinematic references](docs/ramayana-screen-study.md)

## Builds

**First Windows launch after the cast update** — Run [Play-Mithila.cmd](Play-Mithila.cmd) with Python 3.11 or newer installed. The launcher prepares the chapter models from source and sets up NumPy 2 if needed. Allow an hour or more for the first build. The local character cache alone takes about 6.5 GiB in addition to the project and build tools. Later launches reuse completed models. See [campaign cast preparation and checks](docs/gameplay-and-release.md#where-character-designs-live) for details.

The [campaign exporter](tools/mithila/borrowed/build.ps1) prepares Windows and optional Web builds. The [compact Web exporter](tools/mithila/promise/web.ps1) accepts `-Campaign`. Generated builds and test captures stay local under `exports/`. The [published browser version](https://deba-maity.github.io/asphalt/ramayana/) is maintained separately on `gh-pages`.

The Godot version is pinned in [engine-version.json](engine-version.json). Shared skeletons, animations and textures live in [art_reference](art_reference/). See the [project licence](LICENSE) and [asset credits](ramayana/credits/).

### Android campaign preview

On Windows, the campaign exporter accepts `-Android` alongside `-Web`. It uses the project's ARM64 release template, the local JDK in `JAVA_HOME` and the Android tools prepared by [the SDK helper](tools/fetch_ramayana_android.py). The APK is written to `exports/Dec24/Campaign/Android/Ramayana.apk`. It uses the test signing key and its own application ID, `org.bowandbough.ramayana.preview`, so it can coexist with the original app. This build is for local testing only.

For a smaller test app, `-AndroidCompact` uses the same compressed textures and expression scenes as the Web build. The compact APK goes to `exports/Dec24/Campaign/AndroidCompact/Ramayana.apk`. Both preview variants share their application ID, signing key and saves. Installing one updates the other. The original Android project remains separate.

The packager verifies the signature, alignment, application ID and architecture, then checks the packaged dialogue and route tables against the current campaign. With the project's Android 14 test image installed, `python tools/review_ramayana_android.py --campaign --label=campaign-android` opens the signed preview in the windowless emulator and checks for the title screen. Add `--compact` to check the smaller variant. The command uses the dedicated test emulator only.
