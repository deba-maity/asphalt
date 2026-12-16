# The Bow and the Bough · Full campaign plan

**Campaign design · 14 December 2026 · Chapter I results added 15 December 2026**

[Play Chapter I](https://deba-maity.github.io/asphalt/ramayana/) · [Controls, build notes and measured limits](mithila-chapter-one.md)

The standalone Mithila chapter now reaches Rama and Sita’s wedding through 42 objectives. Observed play time exceeded the 38-minute control budget in two automated, normal-speed runs. Human first clears, physical phone tests and integration with the later campaign remain open. Chapters 2–10 below are design targets.

Build one campaign from the road to Mithila through the homecoming in Ayodhya. Target **7 h 30 min of required play**, plus **60 min of skippable scenes**. A first playthrough with the story intact should take about **8 h 30 min**. The first release should stand on its own at the coronation. A later Uttara Kanda adaptation would need its own narrative review.

**Production decision.** Keep Godot and GDScript. Prove the hardest scene on a real phone, a laptop with integrated graphics and mobile browsers before building ten chapters. Approve the first 15–20 playable minutes against the tests below, then re-estimate the remaining game from the recorded labour.

[Current length](#current-length) · [Chapter plan](#chapter-plan) · [Camera and control](#camera-and-control) · [Technology](#technology) · [Performance tests](#performance-tests) · [Schedule](#schedule)

## Current length

| Playable route | Time with normal dialogue | What the number means |
| --- | ---: | --- |
| Chapter I · western ferry and potters’ lane | 52 min 12 s | Keyboard and mouse on the first Pages build. 41 min 25 s of player time and 8 min 42 s of directed action. |
| Chapter I · eastern shallows and weavers’ street | 55 min 26 s | Touch input in a phone-sized Chromium viewport on the revised Pages build. 44 min 38 s of player time and 8 min 39 s of directed action. |
| [Archived Mithila preview](mithila-preview.md) | 1 min 29 s | Fresh automated Web run. All five scenes through the wedding took 88.99 s. Launch to exit was 94.61 s. |
| [Three-chapter campaign](chapter-animation.md) | 6 min 03 s | Fresh headless verification of the Windows executable. Its internal timer recorded 362.83 s across all 18 scenes through Jatayu's testimony. The earlier rendered Web run took 363.86 s, about 6 min 04 s. |
| Golden deer and rooftop trial | Excluded | The deer is already part of the campaign. The standalone Hanuman trial has no story ending. |

Each of the first two rows is a complete run through the same chapter. The earlier preview and three-chapter build overlap with it. Compare the runs individually. The new tests used a fresh browser profile, delivered movement, taps and clicks through the browser, and included transition time in the total. The controller reads the objective, navigation path and next valid puzzle move. A human solving the boards independently may take a different amount of time. Automated play moves promptly and keeps the recorded dialogue. A human may pause to explore, miss an objective or skip scenes. See the [run settings, build checksums and measurements](evidence/ramayana/campaign-planning.json). Human first-clear times remain unmeasured.

The [archived three-chapter trace](evidence/ramayana/chapters-1-3-animation.json) contains 16 story states and two action stages. Multiplying frame counts by mean interval gives about **5 s in the ceremony and 31 s in the forest encounter** on that build. Those state labels describe the old route. The new road lets the player move during dialogue. The separate preview's road and trial scenes lasted about 22 s and 8 s respectively, including scripted motion. The new Chapter I build measures active play and directed time separately. Puzzle time uses a recent-input window. See the measurement notes for the limits of those counters.

The standalone chapter and the older campaign have separate exports. The local campaign executable matches the archived animation run's Windows checksum. The older campaign Web pack and Android APK match the [December 3 session](ramayana-session.md). The new Rama and camera were released in the separate Mithila preview. First merge the chosen content into one versioned campaign. Keep separate test and preview saves during migration.

## Chapter plan

**Count only meaningful control.** Exploration, decisions with consequences, navigation, character interactions, puzzles and real-time encounters all count. Travel with dialogue counts once while the player can steer and do something useful. Exclude passive rides, forced slow walks, idle time, loads, retries, menus, optional detours and every second when the director owns the action. Progress requires completing the objective. Never make the player wait out a clock.

All figures below are **design minutes**. Each row lists required playable sequences in story order. Each number belongs to the activity immediately before it. The film column budgets the combined noninteractive scenes in that chapter.

| Chapter | Required play, in minutes | Play | Film | Total |
| --- | --- | ---: | ---: | ---: |
| 1 · The promise at Mithila | River crossing 9 · Procession through the city 9 · Palace courtyards 8 · Public trial and wedding preparations 12 | 38 | 6 | 44 |
| 2 · The empty throne | Festival district 8 · Leaving the city 10 · Guha and the river 10 · Bharata at Chitrakuta 10 | 38 | 7 | 45 |
| 3 · A home in the forest | Hermitage paths 9 · Monsoon crossing 9 · Panchavati 10 · Janasthana 10 | 38 | 5 | 43 |
| 4 · The borrowed voice | The glint in the grove 8 · Maricha's false trail 12 · The broken cry 8 · Jatayu's testimony 12 | 40 | 6 | 46 |
| 5 · The brothers of Kishkindha | Shabari and Pampa 9 · Meeting Hanuman 9 · Sugriva's trust 10 · The brothers and Tara 14 | 42 | 6 | 48 |
| 6 · Where the land ends | Southern search 10 · The hidden cavern 9 · Sampati at the cliffs 8 · The leap across the sea 13 | 40 | 4 | 44 |
| 7 · A sign from Sita | Rooftops of Lanka 12 · Search of the city 10 · Ashoka grove 10 · Return with the jewel 16 | 48 | 6 | 54 |
| 8 · The bridge to Lanka | Shore camp 9 · Vibhishana seeks refuge 8 · Nala's crossing 14 · The final embassy 13 | 44 | 5 | 49 |
| 9 · A night without dawn | Opening clash and rescue 10 · Kumbhakarna 14 · First mountain journey 9 · Indrajit's illusion 9 · Lakshmana at Nikumbhila 14 | 56 | 6 | 62 |
| 10 · The final dawn | A wounded brother 10 · Hanuman's return flight 10 · Ravana's last stand 24 · Reuniting the survivors 8 · Homecoming 14 | 66 | 9 | 75 |
| **Main path** | **10 chapters** | **450** | **60** | **510** |

The 90-minute margin above six hours protects the target if players take 20% less time than planned. That pace still yields 360 minutes of control and at least 30.4 minutes in the shortest chapter. Speedruns cannot have a guaranteed minimum without artificial gates.

### What the player actually does

The three playable leads are Rama, Hanuman and Lakshmana. Rama carries most of the journey. Hanuman adds vertical routes, observation and flight. Lakshmana shares the brothers' basic movement and has a distinct late-game viewpoint. Keep companions capable of catching up and continuing dialogue after a route change. Sita, Tara, Bharata and Vibhishana make consequential decisions in their own scenes. Player choices govern how people reach the established events and which conversations unfold along the way.

1. **Mithila.** As Rama, follow the changing riverbank with Lakshmana. Reunite a stranded procession with its musicians, pick a path through the festival and read the coloured courtyard banners to reach Janaka's assembly. Keep the existing ceremonial interaction brief. The spectacle and the wedding vows play automatically. Between them, reconnect the two households and escort their elders through a city the player now knows. End on the quiet fire that Rama and Sita will remember later.
2. **Ayodhya.** Learn the city while everyone prepares for the coronation. Let the audience witness Kaikeyi and Dasharatha in private. Return control to Rama on the same streets after the news, find the family through a dispersing crowd, then guide the travellers to Guha and identify a safe river crossing. Recognise Bharata's approaching party from the ridge and bring the brothers together. The sandals and the regency resolve the chapter. Save the festival route for the homecoming.
3. **Dandaka.** Read changing water levels, guide an isolated family to a hermitage and reopen a storm-damaged trail. Find the banyans by the Godavari, choose paths between water and shelter, and meet Jatayu before the crisis. Short seasonal transitions carry the passing years. Show Shurpanakha's grievance and the consequences of Janasthana with context. The player helps people regroup as danger reaches the settlement.
4. **Panchavati.** Reuse the existing deer fragment as the culmination of the pursuit. Animal sounds, moving reflections and disrupted tracks teach the player to distinguish a convincing illusion from evidence. Change the route on the return journey so the familiar forest becomes unsettling. Cut away for Sita's refusal, the abduction and Jatayu's intervention. Return to Rama outside the empty hut. Have the player reconstruct the direction of flight from scattered signs and reach Jatayu in time for his testimony. Let the funeral play without a score or rating.
5. **Kishkindha.** Follow the route through Kabandha's guidance and Shabari's hospitality to Pampa. Let Hanuman's questions reveal how he recognises the disguised travellers. Earn Sugriva's trust, examine what each brother believes happened and play the changing situation around their confrontation. Give Vali, Tara and Rama space to address its moral consequences. The monsoon passes in a short scene. The player reconnects with the search parties when the rains end.
6. **The southern search.** Switch to Hanuman. Use landmarks to keep the party together across a ravine, navigate the cavern with Swayamprabha's help and bring news of Jatayu to Sampati. Jambavan's reminder leads into a controlled ascent and ocean crossing. Mainaka offers respite, Surasa tests ingenuity and Simhika changes the flight rhythm. Use a distinct challenge for each encounter. Restore checkpoints between them.
7. **Lanka.** Turn the rooftop trial into a continuous search with two converging routes. Use what residents remember and what Hanuman can see from above to narrow the search. Hanuman reaches the Ashoka grove and earns Sita's trust through shared memories. Sita decides what message and jewel he carries back. The audience sees Ravana's court, then the player returns through a changed city, checks on Sita after the fire and brings her message to Rama.
8. **The crossing.** Help the parties reach the sea in changing conditions. Listen to the objections when Vibhishana arrives. Rama's decision to offer refuge belongs to the story. As Rama and Hanuman, work with Nala to connect separated stretches of the crossing, recover companions and keep the route open as the tide changes. Let the panorama reveal the finished bridge. Reach the city, witness Angada's embassy and return to a camp that now knows the cost of refusal.
9. **The night battle.** Move between the brothers and separated allies. Garuda's intervention marks the first reversal. Make Kumbhakarna a fight about scale, broken terrain and protecting companions. Give the giant his own reasons for joining. Use Hanuman's first mountain journey to restore the company. Indrajit's illusion then tests the evidence-reading learned in the forest. Follow Vibhishana with Lakshmana into the decisive encounter. Acknowledge the cost to both families.
10. **The final dawn.** Bring the wounded Lakshmana to care. Change Hanuman's second mountain run with a different return path and companions calling him home. Give Rama and Ravana three playable phases of roughly eight minutes each, with short directed transitions, changing spaces and separate retry points. Let the final exchange resolve on its own. Guide separated survivors back to their families, then lead the party from the grove to the assembly. Follow the mourning and Vibhishana's installation with Sita's testimony and the fire episode. Keep her words central, never turn her dignity into a player test, and review the scene with cultural readers. Carry word ahead to Bharata as Hanuman. Walk the familiar streets as Rama, reunite the family, then let the coronation close the game.

### How difficulty and variety increase

| System | Teach it | Change the rules later | How to judge it |
| --- | --- | --- | --- |
| Reading the world | Follow music, flags and reflections in Mithila | Maricha spoofs one sense. Indrajit's illusion contradicts what the party just saw. | Players explain the clue that helped them decide. Give a visual alternative for every sound clue. |
| Companions | Rama leads the musicians and Lakshmana finds another route | The search party splits. Hanuman can see a path from above that the others cannot follow. | The party responds to player choices and never blocks progress if someone is left behind. |
| Traversal | Reach the far bank by a sure route or a quicker exposed one | The city has several heights. A familiar route changes dramatically on the way back. | Both routes reward a first attempt. A missed jump recovers close to the last decision. |
| Encounters | In the forest, learn to move, evade and read a character's intention | A giant changes the landscape. An illusion hides information. Ravana requires all three skills in succession. | Each phase changes the player's immediate goal. Difficulty changes timing assistance, clarity and recovery. Avoid stretching fights by raising health. |
| Relationships | Remember what a family in Mithila tells Rama | Rama shares a memory that helps Hanuman establish trust. A citizen in Ayodhya remembers a choice made before exile. | Pay off listening with a specific line, changed destination or new person present at the ending. Keep essential information in the story log. |

**Example of a full encounter.** In the final 24 playable minutes, the first phase asks Rama to keep a route open for separated allies as the space changes. A short performance reunites the party and changes the viewpoint. The second phase asks the player to identify what is real using environmental clues and the companions' reactions. In the last phase the crowd falls back, the camera comes closer and the player faces Ravana directly. Give each phase a checkpoint, a different musical theme and a clear end condition. Eight minutes per phase is a test estimate. If a skilled player solves one early, the next phase begins immediately.

**Avoid padding.** Alternate a demanding section with a quieter choice or discovery. Retire a puzzle once its solution is obvious. A reused path must change what the player knows or can do there. Review footage of every section that players describe as waiting, walking to a marker or repeating an earlier solution.

### Optional extension, 90–120 minutes

Offer six authored side stories of 15–20 minutes each. Follow a musician from Mithila, trace the regency's effect on a village, revisit a forest household after the rains, reunite a missing search party, follow a Lanka family's journey and return to a changed Ayodhya neighbourhood. Each ends in a new conversation or visible change. A player who watches every scene and completes these stories would spend roughly 10–10½ hours. Schedule these only after the main path passes its tests.

**Source and adaptation.** Use the [Bala](https://www.valmikiramayan.net/baala/baala_contents.htm), [Ayodhya](https://www.valmikiramayan.net/ayodhya/ayodhya_contents.htm), [Aranya](https://www.valmikiramayan.net/aranya/aranya_contents.htm), [Kishkindha](https://www.valmikiramayan.net/kish/kishkindha_contents.htm), [Sundara](https://www.valmikiramayan.net/sundara/sundara_contents.htm) and [Yuddha](https://www.valmikiramayan.net/yuddha/yuddha_contents.htm) books of the Valmiki Ramayana for narrative order. The festival tasks, supporting households, routes and puzzles are proposed original connective scenes. Record the source passage and the adaptation choices for each scene, and review names, pronunciation, portrayals and regional variants before recording final dialogue.

## Camera and control

For the God of War reference, borrow the continuity of performance and camera movement described by [Santa Monica Studio's cinematic team](https://blog.playstation.com/archive/2018/09/28/3-key-scenes-from-god-of-war-that-helped-define-its-incredible-cinematic-style/). Stage original Ramayana scenes with the game's own actors. A conversation can look like a film while the same character, pose, light, camera and ambient sound carry across the handoff. Reserve prerecorded video for rare distant vistas if testing shows a real benefit. Streaming a film at every transition would add download, decoding and synchronisation work.

| Moment | What plays automatically | What remains in the player's hands |
| --- | --- | --- |
| Travel and discovery | Companions speak, point, catch up or fall silent | Movement, observation, camera and route choice. Looking around immediately yields the camera to the player. |
| A decision by another character | Performance, subtitles, reactions and camera blocking | Pause, replay line, skip scene or adjust accessibility. Hide the movement controls during a fully directed shot. |
| A new objective | The camera reveals a landmark and settles behind the lead | The player recognises the task, tries an approach and sees the result. Show a prompt only for a meaningful action. |
| A large confrontation | Short entrances and reversals establish a changed situation | Play each consequential phase. Save the completed phase and restore the next one without replaying the entrance. |
| Aftermath | The characters respond to the outcome and the music resolves | Explore, speak to someone or move toward the next goal. |

### First sequence to prototype

1. **0–20 seconds.** Open close on Rama as Lakshmana speaks. Movement or camera input immediately takes precedence, as in the revised road.
2. **20 seconds–3 minutes.** Let the player discover that the procession is waiting on the opposite bank. Lakshmana points out the two approaches. Both routes teach looking and movement.
3. **3–9 minutes.** Find a path across changing water and guide the musicians back together. One route rewards careful observation, the other asks for confident traversal. Both reach the same festival.
4. **At the reunion.** A short, skippable exchange identifies the next landmark. Keep the last camera direction and return movement before the companion finishes speaking. Save at the crossing and again at the city gate.
5. **Prototype another 6–11 playable minutes.** Use a festival passage and a courtyard encounter to prove crowds, touch controls, a mid-scene interruption and the move back into gameplay. Separately test a short late-game scene under the heaviest expected effects load.

### Handoff rules

- Extend the [director](../ramayana/scripts/director.gd), [film](../ramayana/mithila/space/story.gd) and [story data](../ramayana/scripts/story.gd). Give each sequence a stable ID, active lead, control mode, start and end poses, objective, camera target, audio cues, required pack, checkpoint, skip destination and retry state. Retain the existing voice envelopes and animation library. Use [AnimationTree](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html) selectively for blending between locomotion, acting and recovery.
- Prepare the next area before the current performance ends. Keep the current scene visible until the replacement has drawn a valid frame. Blend from the actual pose and camera direction over roughly 0.25–0.6 seconds. If data is late, keep a stable local view, show progress and offer retry. Never run a challenge or play an unseen line while the world is loading.
- Both natural completion and skipping apply the same outcome exactly once. Discard a held skip or dialogue button before accepting the next action. Restore touch, keyboard and controller prompts together. Aim for under 100 ms from restored control to visible feedback. Avoid repeated taps and offer toggles for sustained holds.
- Autosave before a difficult sequence, at phase changes, on character switches and about every 3–5 minutes of traversal. Persist the objective, party, collected evidence and completion flags. Test pause, tap-away, lock screen, browser reload, interrupted downloads, graphics changes and repeated skips at every handoff.
- Budget 15–45 seconds for most directed beats. Reserve a few longer scenes for the exile, Jatayu, Sita and the ending. Offer captions, reduced camera motion, adjustable text and a story log. Leave quiet moments intact. Keep a fixed viewpoint option for players sensitive to camera movement.

## Technology

### Keep the engine and change the way the campaign loads

The [engine pin](../engine-version.json) and [project settings](../ramayana/project.godot) specify Godot 4.7.2, GDScript, GL Compatibility, 30 Hz physics, a 1280 × 720 base canvas and expanding UI. The [export presets](../ramayana/export_presets.cfg) include Windows, single-threaded Web and Android. The Mithila build has its own curated [staging list](../tools/mithila_project.ps1). Python generates and fits assets. Node and Playwright drive browser testing. Neither tool runs the gameplay loop.

| Choice | Recommendation and decision test |
| --- | --- |
| Godot with GDScript | Keep one set of controls, animation, story, save and testing code. The [Godot Web documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) requires WebAssembly, WebGL 2 and Compatibility. Godot 4 C# projects currently cannot export to Web. Test Safari early because the guide flags WebGL 2 issues there. Keep the single-threaded browser path as the first target. |
| C# or native C++ | Avoid a whole-project language port. Profile the main thread first. Only prototype native code for a demonstrated CPU bottleneck after simplifying the algorithm. Require a working Web build or maintain the portable implementation. Texture transfers and first-use shader work need their own fixes. |
| Unity 6 with C# | A credible alternative with [desktop and selected mobile browser support](https://docs.unity3d.com/6000.0/Documentation/Manual/webgl-browsercompatibility.html). Rebuilding animation, tools and saves carries substantial risk. Consider a small representative comparison only after a repeatable blocker in Godot. |
| PlayCanvas with TypeScript | A possible browser-first fallback with [WebGPU and WebGL 2 support](https://developer.playcanvas.com/user-manual/engine/). Test the same actors, lighting, scene transitions and low-end device. Account for the cost of replacing the native pipeline. |

Only approve a rewrite if the current engine still fails a required device after profiling and two focused optimisation passes, and a candidate runs the same benchmark within the budgets below. Compare frame spikes, load time, memory, image quality, battery use, accessibility and the effort of adding the next chapter. A faster empty scene proves very little.

### The first engineering changes

1. **Unify the campaign.** Keep the new road, replace the abrupt switch to a different Rama face at court, and reuse one facial rig with separate costumes and levels of detail. Unify the new Mithila and legacy scene paths. Migrate old scene IDs and save files carefully, especially the meaning of the preview's ending. Keep backups, chapter select and the separate rooftop practice mode.
2. **Shrink the first download.** Compressing each existing Web export file locally with gzip level 6 gave the figures below. The preview's engine alone fell from 37.68 to 9.77 MiB, but its pack only fell from 71.45 to 65.54 MiB. The full builds have different content. They are not estimates of bytes per chapter.
3. **Make optional downloads real.** Aim for a compressed engine, title and settings under 15 MiB and a first controllable area under 25 MiB cumulative. Start the first route without downloading the palace. Use a persistent shared core, small area packs, separate voice and texture tiers and versioned manifests. Serve compressed files with appropriate cache headers, the correct content encoding and application/wasm for the engine. Compare gzip against Brotli and a stripped export template. Try [Godot resource packs](https://docs.godotengine.org/en/stable/tutorials/export/exporting_pcks.html) on actual mobile browsers early. Measure retained memory after mounting and leaving ten areas. If it keeps rising, use a checkpointed restart between chapters or serve isolated chapter builds sharing one save format.
4. **Control work per frame.** Extend the [resource queue](../ramayana/scripts/resource_queue.gd) and the existing offscreen preparation. Prioritise the visible area and next required handoff. Delay decorative work, pause speculative loads on low memory and discard stale results after a skip. Check [load status before retrieval](https://docs.godotengine.org/en/stable/tutorials/io/background_loading.html). The single-threaded Web build needs small steps even when the loading API is asynchronous. Separate transfer, decompression, scene creation, texture upload and shader compilation in the trace.
5. **Warm the right materials.** On Compatibility, render each needed material, particle and lighting variant in camera view behind the loading artwork before first use. Check actual GPU work in a cold run. Godot documents the [different shader warm-up requirements](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html). The current opening already prepares a reverse view. Extend that technique to each important transition.
6. **Reserve detail for the camera.** Keep the high-detail head and hair for close shots. Simplify distant silhouettes and jewellery, reduce background face updates, instance repeated scenery, bake static light and cap transparent layers, real-time shadows and particles. Keep the lead's input and movement at full cadence. Stage large battles in layers of active characters, cheaper background animation and distant scenery. Verify each change against stills and motion. See [Godot's 3D performance guidance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html).
7. **Protect progress across devices.** Provide an explicit save export and import for browsers with restricted storage. Warn on failed writes and test reloads after losing focus. Let the first Play gesture unlock audio. Keep the game playable offline within a downloaded area. Cross-device cloud sync is a separate feature.

| Files measured | Raw | Gzip level 6 | Ideal transfer at 20 Mbit/s |
| --- | ---: | ---: | ---: |
| Current Mithila Web preview | 109.48 MiB | 75.44 MiB | 31.6 s |
| Earlier three-chapter Web export | 159.72 MiB | 105.82 MiB | 44.4 s |

The figures count every file in each Web export once. Transfer estimates exclude network overhead, initialisation and rendering. Real internet startup time remains unmeasured. The local timings below used loopback.

## Performance tests

**Aim for steady 30 FPS on the supported baseline, with 60 FPS where a device sustains it.** Unrestricted hardware, browser scheduling, background tasks, network speed, battery state and heat make a universal zero-lag guarantee impossible. Publish a tested minimum device list. If an unsupported browser lacks WebGL 2, show a clear compatibility message and an available native option.

### Evidence that changes the priorities

- The current road on Intel Iris Xe in headless Chromium averaged **30.00 FPS for 20.13 s** and **29.99 FPS for 60.05 s** at Smooth. The longer run included 16 turns. Its p95 was 33.335 ms and maximum was 49.995 ms. The [longer road tests](evidence/mithila/road-rama-performance.json) measured **29.98 FPS over 22 minutes at Smooth 30** and **45.91 FPS over 2 minutes at Smooth 60**. These samples cover the loaded road. Keep 30 FPS as the default.
- The new full preview run at 1280 × 720 recorded individual frame intervals of **2,804 ms during road preparation** and **262 ms during wedding preparation**. The largest active scene interval was **74.88 ms**. The browser process group peaked at about **1,196 MiB** on the laptop. Prioritise cold starts and transitions while retaining the character work.
- The [earlier endurance test](mithila-preview.md#windowless-measurements) recorded 12 active intervals above 100 ms in 30 minutes, an 883 ms outlier and an allocator error at shutdown. Check repeated chapter changes and exit for retained resources. The [Android evidence](ramayana-session.md#android) comes from an emulator. A touch layout test on desktop gives no estimate of a physical phone's sustained FPS.

### Starting profiles to test

| Target | Starting behaviour | Checks before support is claimed |
| --- | --- | --- |
| Android Chrome and iPhone Safari | Landscape, 30 FPS, 450–540p internal 3D height, reduced texture pack, baked lighting, no MSAA | Real budget and midrange Android devices and an older supported iPhone. Test tab suspension, audio unlock, saves, browser bars and heat. |
| Android and iOS native | 30 FPS, 540–720p adaptive internal height, higher detail after testing | Include a Pixel 6a or equivalent. Test the exported app directly. Native iOS requires a [Mac and Xcode](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) plus signing and device access. |
| Windows and laptop browsers | Smooth 30 FPS, start with the current 648p road ceiling, optional HD and 60 FPS | Ryzen 5 5500U with integrated Radeon and 16 GB, plus the existing Intel Iris Xe. Check Windows directly and Chrome, Edge and Firefox. Include battery and AC power. |
| Faster laptops, desktop and tablets | Offer 900p or 1080p and a separately selectable 60 FPS mode | Test high pixel density, resizing, tablet aspect ratios, macOS Safari, controller switching and thermal fallback. |

Consolidate the [legacy scale controller](../ramayana/scripts/display_budget.gd) and [Mithila viewport](../ramayana/mithila/space/world.gd) behind one quality policy. Reduce resolution first when the GPU is overloaded, then shadows, effects and distant detail. Reduce animation and simulation work if the CPU is overloaded. Recover quality slowly. Keep the HUD sharp using [independent UI scaling](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html). Respect cutouts and safe areas, offer larger captions, adjustable thumb controls and left-handed layouts. Test 16:9, ultrawide, 4:3 and portrait rotation. Pause and offer rotation guidance when the game cannot fit comfortably.

### Proposed release gates

| Measure | Pass target |
| --- | --- |
| Live rendering | At 30 FPS, p95 ≤ 36 ms and p99 ≤ 45 ms. At 60 FPS, p95 ≤ 18 ms and p99 ≤ 25 ms. No active frame above 100 ms in a 30-minute reference route. Record every outlier. |
| Player response | Input to visible action under 100 ms at p95 on the baseline. Measure with high-speed video on physical devices as well as engine timestamps. |
| Transitions | No blank world, stuck input or speech over a missing actor. For cached areas, first controllable frame within 1 s of the outgoing performance ending at p95. Include a separate cold-network test. |
| Startup | At 20 Mbit/s with 80 ms simulated latency, aim for the first playable area within 15 s from cold and 5 s from warm cache. Log request size and time to the first presented frame. |
| Memory and heat | No forced tab reload, crash, lost save or shutdown error. After warm-up, returning to the same scene ten times should leave memory within 10% of the initial settled level. Repeat for an hour on a warm phone. |
| Story and controls | Complete all ten chapters with scenes watched, skipped and interrupted. Verify every checkpoint, including after closing the app. Repeat the hardest transitions by keyboard, touch and controller. |
| Real duration | Recruit at least 12 fresh players across desktop and mobile. Log control time by chapter. Require the 25th percentile of first-clear control time to be at least 360 minutes overall and at least 30 minutes in each chapter. Review unusually quick routes and repeat with new players. |

Run the road, a crowd, a high-speed rooftop route and the final fight three times from cold and warm caches. Record median, p95, p99, maximum, device, build, network, resolution and visible quality. Repeat full journeys before release. If a chapter falls short, add a meaningful playable situation or deepen an existing one. Keep passive travel, health inflation and repeated chores out of the duration fix.

## Schedule

**Plan around five years for one experienced full-time developer.** The working range is **7,200–12,000 hours** for the main path. Eight hours a day, Monday to Friday gives 40 hours a week. That works out to 180–300 working weeks, or 3.5–5.8 years with every week worked. At 46 productive weeks per year to allow for holidays, illness and interruptions, budget **3.9–6.5 calendar years**. The midpoint is 9,600 hours, about 5.2 years. These are planning estimates based on the work below. There is no measured production rate for a finished chapter yet.

Assume one person who can integrate existing and licensed assets, review output from GPT-6.3 Astra Extra High, play the game, revise art and animation, profile builds and coordinate specialist reviews. Allow for heavy reuse of environment kits, rigs and motion libraries, three playable leads, one spoken language, subtitles, a linear main story and a limited number of bespoke performances. Use the strongest facial detail for story close-ups. Budget for access to test hardware, voices, music, permissions and cultural review separately.

| Work remaining | Basis of estimate | Hours |
| --- | --- | ---: |
| Integration and device baseline | One campaign branch, build identification, timing and early phone tests | 120–200 |
| First production-quality sequence | 15–20 playable minutes in Mithila, one polished cinematic handoff and a rough late-game stress scene | 480–760 |
| Shared gameplay and tools | Movement, companions, encounters, objectives, camera, area loading, saves, accessibility and authoring | 800–1,320 |
| Remaining ordinary sequences | About 80 short sections at 28–44 hours each, often several per chapter activity, using the shared tools | 2,240–3,520 |
| Major set pieces and bosses | Ten bespoke sequences at 80–144 hours each, including their animation and phase logic | 800–1,440 |
| Remaining story and sound | Writing, recording, facial performances, editing, music and mixing for the campaign's roughly 60 minutes of directed scenes and travel dialogue | 900–1,560 |
| Testing and release | Human playtests, mobile and browser performance, accessibility checks, save upgrades, packaging and fixes | 900–1,600 |
| Rework and contingency | Retired assets, design changes and technical surprises | 960–1,600 |
| **Main release** | **Excludes optional stories and a full engine rewrite** | **7,200–12,000** |

The first two rows together put the first polished playable sequence at **week 15–24**. The estimate assumes highly reusable assets and short performances. Creating the entire cast and every movement from scratch, matching a large studio's facial acting throughout, or adding several fully voiced languages would need a larger team or a longer schedule. Six extra side stories would add roughly 600–1,200 hours at 100–200 hours apiece if they reuse existing locations, characters and systems. Quote them again after the first chapter.

### Chapter I implementation checkpoint

The four playable districts now use the chapter’s 3D cast, with conversation cameras, a map, two route choices, moving companions, puzzles, automatic saves and an optional replay of the wedding. The Web page loads the later districts in separate verified packs. Timed tests and comparisons are in the [Chapter I report](mithila-chapter-one.md). The road, ceremony and wedding still share the older story identifiers. Keep the full campaign’s separate save intact when integrating these districts.

Retain 38 minutes as the design allowance until independent players have tried both routes. The cutscenes currently exceed the six-minute target by roughly two minutes and forty seconds. Review whether the extra dialogue earns that time before expanding the film budget for later chapters.

### Original first-week evaluation plan

| Day | Eight-hour objective |
| --- | --- |
| Monday | Freeze a copy of each working export. Map old and new scene IDs, character files and save formats. Confirm that both routes still finish. |
| Tuesday | Add separate timers for player control, directed scenes, loading, retries and idle time. Capture a cold launch and repeated transition on the laptop. |
| Wednesday | Put the same road, a crowded court and a rough late-game effects test through real Android Chrome and iPhone Safari. Record frame spikes, memory and input response. |
| Thursday | Separate the minimum opening assets from the palace. Measure compression, first render and the work in the longest preparation frame. |
| Friday | Test one intervention on the same devices. Compare identical camera paths, captures and timings. Keep a benchmark build, a defect list and a revised estimate for the rest of the first milestone. |

### Production order and re-estimation

1. **First 3–5 weeks.** Establish a reproducible device baseline and a single start-to-finish campaign path. Decide whether Godot has a measurable blocker. Prioritise the 2.8-second preparation spike and the size of the first area.
2. **By week 15–24.** Have new players complete the 15–20 minute Mithila sequence with and without films, using touch and keyboard. Show that the camera can return control cleanly and that the busiest scene can run on baseline hardware. Capture time spent on art, implementation, testing and revisions separately.
3. **Finish Chapter 1, then Chapters 2–4.** Validate 38 minutes of required play in Chapter 1 before scaling up. Reuse the forest route in changed conditions. Check a continuous save from the opening to Jatayu. Keep a short playable build available each Friday.
4. **Chapters 5–8.** Establish Hanuman's movement and the search loop before authoring the full city. Finish the return from Lanka and the crossing. Test long sessions, memory recovery and resume across chapter boundaries.
5. **Chapters 9–10 and release.** Turn the early stress scene into the final encounters. Test phase retries, the ending and a continuous six-hour-plus playthrough. Finish the device matrix and new-player duration study. Schedule optional content only once the required story passes.

For each milestone, count only work that passes the quality and performance checks. Record one-time tools separately from recurring hours per accepted location, encounter, playable minute and directed minute. Forecast the next milestone from those rates and the remaining inventory. Recalculate after the prototype and after Chapter 1. If the rate is too slow, simplify unique sets, costumes and background crowds before cutting playtime.

**AI capacity.** Use the model for scripting, tests, asset processing, first-pass dialogue and reviewing traces. An eight-hour workday still needs human judgment on movement, story, visual continuity and physical devices. [OpenAI's usage guide](https://help.openai.com/en/articles/20001275-chatgpt-work-and-codex) explains how tasks consume usage. A subscription and a reasoning setting alone do not give a reliable number of finished minutes per day. Eight hours of unattended agent time cannot be converted to this schedule without measuring accepted output.




for me

| Chapter | Story | Gameplay | Cinematics |
|---|---|---:|---:|
| 1 | Mithila and Sita's wedding | 38 min | 6 min |
| 2 | Ayodhya and exile | 38 min | 7 min |
| 3 | Life in the forest | 38 min | 5 min |
| 4 | Golden deer and Sita's abduction | 40 min | 6 min |
| 5 | Hanuman, Sugriva and Vali | 42 min | 6 min |
| 6 | The southern search and ocean crossing | 40 min | 4 min |
| 7 | Hanuman in Lanka | 48 min | 6 min |
| 8 | Building the bridge to Lanka | 44 min | 5 min |
| 9 | Kumbhakarna and Indrajit | 56 min | 6 min |
| 10 | Ravana and the return to Ayodhya | 66 min | 9 min |
| **Total** | | **7 h 30 min** | **1 hour** |