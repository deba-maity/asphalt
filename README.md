# Ramayana · The Bow and the Bough

The [Windows campaign](Play-Mithila.cmd) on this branch spans ten chapters. Each chapter has its own checkpoint. **Journey map** shows where you are in the story.

- **I · Mithila** follows Rama and Lakshmana through Tataka’s forest, the defence of Siddhashrama, Janaka’s court, the bow trial and the wedding.
- **II · Ayodhya** follows the family into exile and returns with Bharata to the regency at Nandigrama.
- **III · Dandaka** covers the encounter with Viradha, life at Panchavati and the battle against Khara.
- **IV–VII** follow the golden deer, the brothers’ search, the alliance at Kishkindha and Hanuman’s journey to Sita.
- **VIII–X** cover the crossing to Lanka, the siege, the last battle and the return to Ayodhya.

**Practice** lists goals from places you have unlocked. Results stay on the device. In Chapters IV–X, **Replay a moment** reopens a completed scene or encounter with the choices you made on the way in. Your campaign checkpoint stays in place.

## Current guides

- [Controls and chapter navigation](tools/mithila/How%20to%20play.txt) · [Encounter and replay checks](docs/ramayana-gameplay-handoff.md)
- [Campaign plan](docs/ramayana-campaign-plan.md) · [Gameplay review](docs/ramayana-gameplay-review.md) · [Ayodhya guide and sources](docs/ayodhya.md)
- [Cast and scenery rebuild](docs/mithila-rebuild.md) · [Sita](docs/mithila-sita.md) · [Cinematic references](docs/ramayana-screen-study.md)

## Builds

The [campaign exporter](tools/mithila/borrowed/build.ps1) prepares Windows and optional Web builds. The [compact Web exporter](tools/mithila/promise/web.ps1) accepts `-Campaign`. Generated builds and test captures stay local under `exports/`. The [published browser version](https://deba-maity.github.io/asphalt/ramayana/) is maintained separately on `gh-pages`.

The Godot version is pinned in [engine-version.json](engine-version.json). Shared skeletons, animations and textures live in [art_reference](art_reference/). See the [project licence](LICENSE) and [asset credits](ramayana/credits/).
