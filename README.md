# Ramayana · The Bow and the Bough

The [Windows campaign](Play-Mithila.cmd) on this branch spans ten chapters. Each chapter has its own checkpoint. **Journey map** shows where you are in the story.

- **I · Mithila** follows Rama and Lakshmana through Tataka’s forest, the defence of Siddhashrama, Janaka’s court, the bow trial and the wedding.
- **II · Ayodhya** follows the family into exile and returns with Bharata to the regency at Nandigrama.
- **III · Dandaka** covers the encounter with Viradha, life at Panchavati and the battle against Khara.
- **IV–VII** follow the golden deer, the brothers’ search, the alliance at Kishkindha and Hanuman’s journey to Sita.
- **VIII–X** cover the crossing to Lanka, the siege, the last battle and the return to Ayodhya.

**Practice** lists goals from places you have unlocked. Results stay on the device. In Chapters IV–X, **Replay a moment** reopens a completed scene or encounter with the choices you made on the way in. Your campaign checkpoint stays in place.

[Chapter II guide, story sources and tests](docs/ayodhya.md) · [Chapter I controls and build](docs/mithila-chapter-one.md) · [Supporting cast](docs/mithila-households.md) · [Campaign plan](docs/ramayana-campaign-plan.md)

See the [controls and test route](docs/ramayana-gameplay-handoff.md), [Sita’s wedding rehearsal](docs/mithila-sita.md) and [screen study and next steps](docs/ramayana-screen-study.md).

This branch contains the game source and the tools for building it. The [published browser version](https://deba-maity.github.io/asphalt/ramayana/) has a separate release history under `ramayana/` on the `gh-pages` branch. Download links under `exports/` in the notes refer to files in the local workspace.

## Earlier builds

[Short Mithila preview](docs/mithila-preview.md) · [Preview recording](docs/evidence/mithila/chapter-1.mp4)

Earlier campaign footage and laptop measurements are available in the [Chapters 1–3 animation notes](docs/chapter-animation.md).

The earlier Godot campaign starts on the road to Mithila, follows the exile to Panchavati and ends with Jatayu’s testimony. The title screen also opens the golden deer fragment or a separate Hanuman rooftop trial.

The earlier Windows build is `exports/Ramayana/Ramayana.exe`. The signed local-test Android package is `exports/Ramayana-Android/Ramayana.apk`. The default display profile is Smooth at 30 FPS. Graphics quality and the 30 or 60 FPS cap can be changed independently under **Display and sound**.

[Play guide](docs/ramayana.md) · [Laptop and Android test results](docs/ramayana-session.md)

For a Windows rebuild, run `python tools/fetch_windows_templates.py` once and then `.\tools\build_ramayana.ps1` with the pinned Godot 4.7.2 engine. `-Web` also exports the windowless test version when the matching Web templates are installed. For a signed Android test package, set `JAVA_HOME` to a JDK, run `python tools/fetch_windows_templates.py --android` and `python tools/fetch_ramayana_android.py`, then add `-Android` to the build command.

Double-click **Launch.cmd** to play the Windows campaign. The shared skeleton, motion library and source textures used by the art tools live in `art_reference/`.
