# Ramayana · The Bow and the Bough

[Play Chapters I and II in your browser](https://deba-maity.github.io/asphalt/ramayana/) or launch `Play-Mithila.cmd` on Windows. The game opens on a choice of chapters. Each has its own checkpoint. Smooth at 30 FPS is the default.

- **Begin in Mithila** follows Rama and Lakshmana to Janaka’s court, the bow trial and the wedding. At the end, choose **Continue to Ayodhya**.
- **Chapter II · Ayodhya** starts on the eve of the coronation. Follow the family into exile and return as Bharata. The chapter runs through the regency at Nandigrama. Select **Revisit a place** to explore an unlocked location without replacing your checkpoint.

[Chapter II guide, story sources and tests](docs/ayodhya.md) · [Chapter I controls and build](docs/mithila-chapter-one.md) · [Supporting cast](docs/mithila-households.md) · [Campaign plan](docs/ramayana-campaign-plan.md)

The latest local build also offers **Begin with Tataka**. This starts a new Chapter I save in the forest. Use **Continue** to keep an existing checkpoint. See the [controls and test route](docs/ramayana-gameplay-handoff.md), [Sita’s wedding rehearsal](docs/mithila-sita.md) and [screen study and next steps](docs/ramayana-screen-study.md).

This branch contains the game source and the tools for building it. The browser release is under `ramayana/` on the `gh-pages` branch. Download links under `exports/` in the notes refer to files in the local workspace.

## Earlier builds

[Short Mithila preview](docs/mithila-preview.md) · [Preview recording](docs/evidence/mithila/chapter-1.mp4)

Earlier campaign footage and laptop measurements are available in the [Chapters 1–3 animation notes](docs/chapter-animation.md).

This branch contains a new Godot game in `ramayana/`. The playable campaign starts on the road to Mithila, follows the exile to Panchavati and ends with Jatayu’s testimony. The title screen also opens the golden deer fragment or a separate Hanuman rooftop trial.

The local Windows build is `exports/Ramayana/Ramayana.exe`. The signed local-test Android package is `exports/Ramayana-Android/Ramayana.apk`. The default display profile is Smooth at 30 FPS. Graphics quality and the 30 or 60 FPS cap can be changed independently under **Display and sound**.

[Play guide](docs/ramayana.md) · [Laptop and Android test results](docs/ramayana-session.md)

For a Windows rebuild, run `python tools/fetch_windows_templates.py` once and then `.\tools\build_ramayana.ps1` with the pinned Godot 4.7.2 engine. `-Web` also exports the windowless test version when the matching Web templates are installed. For a signed Android test package, set `JAVA_HOME` to a JDK, run `python tools/fetch_windows_templates.py --android` and `python tools/fetch_ramayana_android.py`, then add `-Android` to the build command.

Double-click **Launch.cmd** to play the Windows campaign. The shared skeleton, motion library and source textures used by the art tools live in `art_reference/`.
