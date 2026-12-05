# Ramayana · The Bow and the Bough

**Play Chapter 1 in 3D** with `Play-Mithila.cmd` on Windows. Walk or run to Mithila with Lakshmana and Vishvamitra, orbit Janaka’s courtyard, lift the bow and witness the wedding. The preview keeps its own save and defaults to Smooth at 30 FPS on first launch. [Chapter 1 guide and performance measurements](docs/mithila-preview.md) · [Watch the recorded playthrough](docs/evidence/mithila/chapter-1.mp4)

Earlier campaign footage and laptop measurements are available in the [Chapters 1–3 animation notes](docs/chapter-animation.md).

This branch contains a new Godot game in `ramayana/`. The playable campaign starts on the road to Mithila, follows the exile to Panchavati and ends with Jatayu’s testimony. The title screen also opens the golden deer fragment or a separate Hanuman rooftop trial.

The local Windows build is `exports/Ramayana/Ramayana.exe`. The signed local-test Android package is `exports/Ramayana-Android/Ramayana.apk`. The default display profile is Smooth at 30 FPS. Graphics quality and the 30 or 60 FPS cap can be changed independently under **Display and sound**.

[Play guide](docs/ramayana.md) · [Laptop and Android test results](docs/ramayana-session.md)

For a Windows rebuild, run `python tools/fetch_windows_templates.py` once and then `.\tools\build_ramayana.ps1` with the pinned Godot 4.7.2 engine. `-Web` also exports the windowless test version when the matching Web templates are installed. For a signed Android test package, set `JAVA_HOME` to a JDK, run `python tools/fetch_windows_templates.py --android` and `python tools/fetch_ramayana_android.py`, then add `-Android` to the build command. The original Ashen Vow project and its instructions follow below.

## ASHEN VOW

Current source: **0.8.0-rc.1 — The Ashen Trial**. Offline single-player sword combat, built with Godot 4.7.2 / GDScript / Compatibility.

[Play Ashen Vow in a browser](https://deba-maity.github.io/asphalt/ashen-vow/play/) · [Start in lower-power mode on a laptop](https://deba-maity.github.io/asphalt/ashen-vow/play/?power=low)

The lower-power link opens the first court at 540p with a 30 FPS target and sun shadows off. Settings you already saved remain available through the regular link. You can change the display and save a new preference from the game.

Choose **Begin journey · The Counting Shore**. Follow the gold ember marker with **WASD**, then press **E** to listen. An edge arrow points back toward the destination when it leaves view. A quiet echo lets you practice locking on (**Q**), landing a light strike (left mouse), guarding (**Ctrl**) and rolling (**Space**). Use **Spar** (right mouse or **Y** on a controller) for an optional timing lesson. Guard a moving blade, roll clear of the raised cleave, then land a counterstrike. The echo pulls its blows. Press **E**, **A** on a controller, or **Begin** on touch when you want to start the encounter. After a defeat, **Practice guard and dodge** returns to the drill and keeps your current opponent. Three echoes prepare you for the Cinder Warden. Each completed lesson saves a checkpoint. After a victory, return to the lit ember and call the next opponent when you are ready. Health, stamina and draughts refill. Each echo rekindles a carving on the western parapet and part of the bronze sunrise on the north gate. After the second echo, the offshore beacon shines through the cloister. Defeat the Warden and walk through that gate to reach dawn. At the ending, **Revisit a duel** lets you choose any of the three echoes or the Warden for a fresh fight. You can retry or choose another opponent while your ending stays saved. On touchscreens, move with the left pad and swipe the court to look around. Push beyond the pad rim during combat to sprint. Prompts follow the last keyboard, controller or touch input. The on-screen controls change with each lesson. Use **Continue** on the same browser or device to return to your next lesson or encounter. **Warden duel · skip lessons** is a separate practice fight.

Rayan touches his bronze seal as the Keeper asks what he will give up. On the shore his gaze follows a locked opponent. The Cinder Warden salutes with both hands on the sword, raises it before a cleave and changes his guard below half health. Each attack uses the animated blade for contact. The title menu also opens the earlier six-chapter campaign archive.

[Passage and performance notes](docs/passage-and-power.md) | [Armor revision](docs/armored-trial.md) | [Previous motion revision](docs/motion-amplification.md) | [Credits](docs/CREDITS.txt) | [Source provenance](game/assets/performance/provenance.json)

## Get the source and start Ashen Vow on Windows

Install Git. In PowerShell, open the folder where you want to keep the game. For a first checkout, run:

```powershell
git clone --single-branch --branch ashen-vow https://github.com/deba-maity/asphalt.git ashen-vow
Set-Location .\ashen-vow
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\setup.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\launch.ps1
```

Setup downloads the pinned Godot 4.7.2 engine and imports the art. The first import can take several minutes. The launch command opens the game from source. Choose **Begin journey · The Counting Shore** for the story and tutorial. For later launches from this folder, run just the last command.

### Pull the latest version

Close the running game. Open PowerShell in the existing **ashen-vow** folder (the one containing `game` and `tools`), then run:

```powershell
git branch --show-current
git pull --ff-only origin ashen-vow
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\setup.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\launch.ps1
```

The first command should print `ashen-vow`. This also works in a branch worktree. The public play link above opens directly on another person's computer or phone.

### Build a standalone Windows executable

Install Python 3.11 or newer. From the same folder, run:

```powershell
python --version
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\setup.ps1 -Templates -ReleaseTools
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\build.ps1
.\exports\windows\AshenVow.exe
```

The executable embeds the game data and runs offline. Keep the accompanying notices with it when sharing the Windows build.

### Build and serve the browser game locally

Install Python 3.11 or newer and the standard Godot 4.7.2 Web export template. From the game repository, run:

```powershell
python tools/build_web.py
python -m http.server 8000 --bind 127.0.0.1 --directory exports/web
```

Open [Ashen Vow on your PC](http://127.0.0.1:8000/). Press Ctrl+C in the terminal to stop serving it. The web exporter uses a temporary copy of the project to prepare its textures.

## Controls

| Input | Action |
|---|---|
| WASD / mouse / Shift | Move / camera / sprint |
| Left / right mouse | Light / heavy attack |
| Forward + Shift + right mouse | Advancing cut |
| Left Ctrl | Guard; press just before impact to parry |
| Space / Q / R | Directional roll / lock-on / healing draught |
| Tab / Escape | Trial guide or campaign journal / pause |

Queue another light attack during a swing to chain the three-move sequence (the finisher cuts twice). A roll can cancel recovery after the swing finishes. Parries and heavy hits build composure; breaking it opens a short, close-range heavy riposte. Drinking leaves you exposed. The Warden quickens below half health. The three echoes use less health, damage and speed, with longer breathing beats. Perfect parries are optional. Trial play preserves campaign Continue.

Open **Controls & settings → Display** for three presets. **Lower power** uses 540p at 30 FPS with shadows off. **Balanced** starts at 720p and targets 60 FPS. On the Counting Shore it lowers 3D detail during sustained slow frames and restores it as performance recovers. Text and combat timing stay at their normal resolution and rate. **Sharper** uses 1080p at 60 FPS. You can toggle adaptive resolution separately. Changing windows pauses play and limits idle updates to 10 FPS.

## Development

Project: `game/project.godot`. Version: `release-config.json`. Branch: [ashen-vow](https://github.com/deba-maity/asphalt/tree/ashen-vow).

```powershell
# Headless checks: no game window or desktop input capture.
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\test.ps1 -Campaign
& .\tools\engine\Godot_v4.7.2-stable_win64_console.exe --headless --path game --fixed-fps 30 -- --test-trial --trial-hz=30
```

The current evidence document records source and portable checks at 30/60 physics ticks, campaign regressions, clean-cache import, reproducible armor conversion and the scope of the real-time endurance run. Headless results do not establish rendered frame rate or subjective motion quality.

Original code, story, procedural campaign art and synthesized audio are MIT. Trial armor is **Knight by piacenti**, adapted under **CC BY 3.0**; motion and the original rig reference are by **Quaternius / Gonzalo Furnier**, under **CC0 1.0**. Rayan’s face and hair come from **Microsoft Rocketbox** (MIT). His traveling sleeves and vow gesture, both fighters’ fitted equipment, and the Warden’s two-handed guards, salute and cleave were authored for this game. Court art is CC0 **Poly Haven**; foley is CC0 **Kenney**; the original trial score uses CC0 **VSCO 2 CE** instrument recordings.

Historical 0.4.0 records remain under `docs/`; their captures and hashes do not represent this trial.
