# The promise at Mithila

[Latest Chapter I character work, recordings and test results](mithila-cast.md)

The original release notes follow. The current [two-chapter release](ayodhya.md) opens with separate choices for Mithila and Ayodhya. Mithila now has 15 objectives. The original 42-objective route, puzzle list and timings below are historical.

[Play Chapter I](https://deba-maity.github.io/asphalt/ramayana/) · [Campaign plan](ramayana-campaign-plan.md) · [Local comparison](../exports/ramayana-evidence/mithila-review/index.html) · [Download the review as a ZIP](../exports/ramayana-evidence/Mithila-before-and-after.zip) · [Windows ZIP](../exports/Mithila-Windows.zip)

**15 December 2026.** This standalone Godot 4.7.2 chapter follows Rama and Lakshmana to Mithila and ends at the wedding of Rama and Sita. The public page contains only this chapter. The other campaign exports and their saves remain separate. Local download links in this report refer to the workspace containing the exports.

## Playing

On Windows, extract the ZIP and run `Mithila.exe`. The Windows build runs offline. In the browser, use the published link above. Select **Begin in Mithila**. Start with Smooth and 30 FPS. Try HD on a faster laptop. The menu offers adaptive resolution, volume and frame rate controls. The Web version needs WebGL 2, WebAssembly and a current browser. On a phone, hold it sideways. If a narrow phone turns upright during play, the page asks for landscape and pauses the scene. Turn it back and tap **Resume**.

| Action | Keyboard and mouse | Touch |
| --- | --- | --- |
| Move around | W, A, S, D. Hold Shift to run | Drag on the left. Drag farther to run |
| Look around | Hold the right mouse button and drag. Scroll to zoom. V centres the view | Drag on the right. Double tap to centre |
| Find the way | M opens the map. G toggles the trail | Map and Guide |
| Interact | E or the named on-screen action | Tap the action in the lower right |
| Scene | Next or Skip scene | Next or Skip scene |
| Board | Click a tile. Use Hint, Undo or Listen again where available | Tap the corresponding tile or control |
| Pause | Escape or Pause | Pause |

Follow the gold diamond. A pulsing compass points to a drum or pipe when music is the clue. During a dance, walk over the floor markings in the order shown. At a wheel, time the action to the highlighted section of the dial. At a pool, turn the camera to line up the reflection. If an area seems closed, finish the current task and check the map again.

Progress saves at objectives and intermediate stops. **Continue journey** restores that browser’s checkpoint. Windows uses a separate local profile. A fresh playthrough from **Replay Mithila** saves normally. **Watch the wedding** replays the final performance without replacing the completed chapter. Clearing site storage will remove browser progress. There is no cloud sync.

## What changed

| Section | Objectives | Player actions and story |
| --- | ---: | --- |
| River crossing | 11 | Follow the call across the water, choose the ferry or the eastern shallows, restore the channels and reunite the musicians. |
| Procession | 9 | Choose the potters’ lane or the weavers’ street, answer the dancers and help the troupes meet at the square. |
| Palace gardens | 9 | Read reflected standards, remember their order, and reach Janaka’s assembly. The public ceremony hands control back for a brief interaction. |
| Wedding road | 13 | Meet the arriving households, accompany the elders through the city at dusk, gather flowers and light the way to Sita. |

The two routes converge at the same wedding. The city changes at dusk. The melody first heard by the water returns in the procession. The chapter adds 93 recorded lines across the available branches, including the promises at the fire. The voices were synthesized offline with Kokoro. The dialogue is an original dramatic adaptation. The visuals are stylized real-time 3D, with hand-authored animation and procedural adjustments for foot placement, gaze, veil and earrings. See Credits in the game for character, art, motion, engine and font sources.

The old 18.5-second wedding became a 56-second sequence with Janaka’s blessing, Sita and Rama speaking for themselves, a walk around the fire, a quieter exchange and a final view of the flames. The camera cuts between the couple and their families. HD and Ultra HD add a depth-based focus effect. The underlying game remains interactive outside the directed moments.

## Measured duration

The previous full Mithila preview took **88.99 seconds**. The two public runs below used Chromium with ordinary controls, normal-speed movement, all dialogue and no route jumps. A test-only browser tab compared the downloaded HTML against the local release before enabling a read-only state observer and an isolated save. The player script used that observer to read positions, paths and puzzle hints. It sent actual keyboard, pointer or touch events. Separate checks used the public page without any observer. No automated run establishes how long a new player will take.

| Measurement | Western ferry · potters’ lane | Eastern shallows · weavers’ street |
| --- | ---: | ---: |
| Controls | Keyboard and mouse | Touch emulation |
| Screen | 1280 × 720 | 915 × 412 |
| Start to chapter completion | 52 min 12 s | 55 min 26 s |
| Counted player time | 41 min 25 s | 44 min 38 s |
| Directed time | 8 min 42 s | 8 min 39 s |
| Distance travelled | 3.17 km | 3.08 km |
| Objectives | 42 | 42 |
| Boards | 28 | 27 |
| Conversations during travel | 30 | 30 |

Elapsed time runs from the title action to the ending, including transitions. Initial navigation to the title is separate. Player time includes travel, actions and a limited activity window during puzzles. It can include brief pauses after an input and exclude longer periods of thinking. The clock treats travel with dialogue as play. Directed time includes conversations, demonstrations and films. The remaining time includes loading, transitions and brief stops. The design budget was 38 minutes of play and six minutes of film. The tested routes exceeded both. Sprinting, rapid puzzle solutions and skips can shorten a run.

The western run used Pages revision `f60f664`. The eastern run used `b6eab0f`, which improved crowd separation, added doves and introduced the replay choices. The second run verified the wedding replay, a page reload, a second wedding replay, and a fresh chapter with saving enabled. The input logs and paired captures are retained beside the local exports. The final release changed when the first musician’s foot shadows are prepared.

## Final release

GitHub Pages serves the release from [revision 029d4f6](https://github.com/deba-maity/asphalt/commit/029d4f63544258cd0b6512366fcf4325bf365418). All 28 published files matched the locally prepared build byte for byte. The unchanged public page passed fresh keyboard and touch launches, an encounter and a reload at the first saved river objective. The complete package is 65,813,551 bytes. The engine, title, icons and page account for 12,464,160 bytes. The road starts downloading during engine initialization. The palace and later districts follow on demand. The conventional Web export is separate from this hosted package.

The final Smooth benchmark ran the same Web files on a local server at 1280 × 720. The game’s test runner steered the eastern route at normal speed with the story playing. It finished all 42 objectives in 48 min 45 s. The in-game counters recorded 39 min 22 s of play and 8 min 41 s of directed time. These are measurements from a paced test, separate from the keyboard and touchscreen results.

| Smooth benchmark | Mean FPS | 95th percentile | Longest frame |
| --- | ---: | ---: | ---: |
| River crossing, free movement | 30.0 | 34.7 ms | 50.7 ms |
| Procession, free movement | 30.0 | 34.7 ms | 50.3 ms |
| Palace gardens, free movement | 30.0 | 34.7 ms | 51.0 ms |
| Wedding road, free movement | 30.0 | 34.7 ms | 57.6 ms |
| Wedding road, puzzle boards | 29.6 | 38.2 ms | 55.8 ms |
| Public ceremony | 29.9 | 34.6 ms | 51.0 ms |
| Wedding film | 30.0 | 35.2 ms | 50.0 ms |

No active gameplay or film frame exceeded 100 ms in this benchmark. The evening puzzle boards missed the 36 ms 95th-percentile target. Preparation still includes long frames, with a 2.90 s interval at the road and 1.77 s at the wedding. The browser processes peaked at about 1,723 MiB combined working set in the measured run. That figure includes the browser and test environment. It is not a mobile device budget. [Build checksums, route counters and all measured states](evidence/mithila/chapter-one.json)

## Technical checks and limits

- Godot 4.7.2, GDScript and the Compatibility renderer. Chromium used an Intel Iris Xe adapter through ANGLE and D3D11. The browser game uses the single-thread engine with a 30 FPS default. Adaptive resolution changes the 3D image while keeping the interface separate.
- The standalone HD keyboard run completed the western route in 51 min 15 s at 1280 × 720. It counted 40 min 28 s of player time, 8 min 43 s of directed time and all 42 objectives. The four districts averaged 29.99–30.00 FPS with 95th-percentile frame intervals of 34.7 ms. The wedding averaged 29.99 FPS with a 36.0 ms 95th percentile. One frame at the ford reached 193.8 ms as the first projected foot-shadow programs were built. The final change moved those five programs into the hidden preparation pass. Repeating the HD opening through the second river objective brought the maximum measured active frame on that stretch to 52.1 ms. The rebuilt, unsplit HD Web export also reached the fifth river objective via the eastern shallows. Its active frames at the ford averaged 30.00 FPS, with a 34.7 ms 95th percentile and 51.0 ms maximum.
- The first public Smooth keyboard test had no observed 3D frame above 100 ms during play. The brief ceremony had a 49.8 ms 95th percentile. The wedding averaged 30.00 FPS. These intervals measure successive live 3D renders. They exclude loading screens and deliberately stationary backgrounds under puzzle boards. They do not measure physical touch-to-display latency.
- A local connection test used a 20 Mbps downstream limit and 80 ms latency. Overlapping road transfer with engine startup reduced time to the opening from 25.8 s to 21.1 s in the first comparison. In the final build the title was ready in 10.4 s and the opening in 20.0 s. A repeat launch reached the opening in 3.1 s. Cold startup missed the 15 s target. A separate test cancelled the same chunk twice and recovered. The area loader validates checksums before mounting each pack.
- A simulated phone rotated during a conversation and during free movement. Both paused and resumed. A separate run switched to HD while paused, opened and closed the map, then returned to play. The touch walkthrough checks usability and progression on desktop hardware. A second rotation test at 1024 × 768 verified that the map and graphics menus remained usable after turning a 4∶3 tablet viewport. Physical phones, iOS Safari, sustained heat on those devices, gamepads and uninterrupted 60 FPS remain unverified.
- At 1680 × 720 in HD the wedding averaged 29.99 FPS. Its 95th percentile was 36.5 ms and the longest interval was 51 ms. Both replay paths worked. A test starting directly at the last evening objective recorded a 161.8 ms shader compilation interval in the conversation before the wedding. The normally sequenced full runs did not show that pause there.
- The Windows executable completed the eastern route in an accelerated headless test. The rebuilt executable then completed the western route after the foot-shadow change. Both covered 42 objectives. These tests check progression and do not measure Windows graphics performance.
- The four districts place 30 doves at the river, 30 in the city, 30 in the gardens and 16 on the wedding road. A flight test tracked the first bird in each district through takeoff, a second circuit and landing. Tests of the gesture and cloth motion sampled 20, 24, 30, 45, 60 and 90 Hz. The board solver used 362 moves across its test set. The wedding and chapter replay checks used separate browser profiles.

## Local files and reproduction

| Item | Location |
| --- | --- |
| Windows standalone | [Executable](../exports/Mithila/Mithila.exe) · [Controls](../exports/Mithila/How%20to%20play.txt) |
| Conventional Web export | `exports/ramayana-web-mithila/` |
| Streamed release | `exports/ramayana-pages-compact/` |
| Before and after | [Interactive viewer](../exports/ramayana-evidence/mithila-review/index.html) · [Still](../exports/ramayana-evidence/mithila-review/before-and-after.jpg) |
| Original and new recordings | [Original](../exports/ramayana-evidence/mithila-review/wedding-before.mp4) · [Revised](../exports/ramayana-evidence/mithila-review/wedding-after.mp4) |
| Public browser input records | `exports/ramayana-evidence/promise-public01/` and `promise-public02/` |
| Standalone HD input record | `exports/ramayana-evidence/promise-standard01/` |
| Final real-time performance | `exports/ramayana-evidence/promise-final-web/` |
| QA tools | `tools/mithila/promise/` |

From the project root in PowerShell, rebuild the local Windows and Web editions and then prepare the split Web package.

```powershell
.\tools\build_mithila.ps1 -Web
.\tools\mithila\promise\web.ps1
python tools/mithila/promise/delivery.py --compact
```

Serve the streamed edition from localhost for local testing. Opening the exported game HTML directly from disk bypasses the HTTP environment it needs. The comparison viewer can open directly from disk.

```powershell
python -m http.server 8047 --bind 127.0.0.1 --directory exports/ramayana-pages-compact
```

The dedicated headless Chromium shell and Playwright dependencies in the workspace support these checks. Use a new label for each run to keep input logs separate.

```powershell
node tools/mithila/promise/sample.cjs --compact --normal --touch --label=local-smoke
node tools/mithila/promise/sample.cjs --compact --walkthrough --probe --label=local-west
node tools/mithila/promise/sample.cjs --compact --walkthrough --probe --touch --east --check-replay --label=local-east
python tools/mithila/promise/timeline.py local-west
```

The isolated test profiles never write to the player's checkpoint. The comparison clips record only the game canvas and its audio. The gallery combines independently timed performances at their native playback speed.
