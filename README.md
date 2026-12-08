# Ramayana · The Bow and the Bough

**Play Chapter 1 in 3D** with `Play-Mithila.cmd` on Windows. Walk or run to Mithila with Lakshmana and Vishvamitra, orbit Janaka’s courtyard, lift the bow and witness the wedding. The preview keeps its own save and defaults to Smooth at 30 FPS on first launch. [Chapter 1 guide and performance measurements](docs/mithila-preview.md) · [Watch the recorded playthrough](docs/evidence/mithila/chapter-1.mp4)

Earlier campaign footage and laptop measurements are available in the [Chapters 1–3 animation notes](docs/chapter-animation.md).

This branch contains a new Godot game in `ramayana/`. The playable campaign starts on the road to Mithila, follows the exile to Panchavati and ends with Jatayu’s testimony. The title screen also opens the golden deer fragment or a separate Hanuman rooftop trial.

The local Windows build is `exports/Ramayana/Ramayana.exe`. The signed local-test Android package is `exports/Ramayana-Android/Ramayana.apk`. The default display profile is Smooth at 30 FPS. Graphics quality and the 30 or 60 FPS cap can be changed independently under **Display and sound**.

[Play guide](docs/ramayana.md) · [Laptop and Android test results](docs/ramayana-session.md)

For a Windows rebuild, run `python tools/fetch_windows_templates.py` once and then `.\tools\build_ramayana.ps1` with the pinned Godot 4.7.2 engine. `-Web` also exports the windowless test version when the matching Web templates are installed. For a signed Android test package, set `JAVA_HOME` to a JDK, run `python tools/fetch_windows_templates.py --android` and `python tools/fetch_ramayana_android.py`, then add `-Android` to the build command.

Double-click **Launch.cmd** to play the Windows campaign. The shared skeleton, motion library and source textures used by the art tools live in `art_reference/`.
