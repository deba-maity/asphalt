# Ramayana campaign playtest

## Monday, 4 January 2027 — work in this order

**First, finish the environment and stability checks.** Review the remaining 3D scenery, lighting, backgrounds and water in motion. On 2 January an earlier automated run passed 155 locations and 1,976 phases. A later campaign run in Chapter VII and a Windows replay of Tara’s scene both reported memory allocation failures while running concurrently. Retest each alone and check the latest build before moving on. The findings below are the original 1 January observations.

1. **Dialogue and delivery.** Start with two-person conversations. Keep the meaning, relationships and events close to the Ramayana. Use *God of War* as a reference for how a reply responds to the preceding line. Give each speaker a distinct voice, pace, emotional intent and room to listen. Move routine button instructions to the HUD. Play each exchange through in Hindi and English, checking pauses, emphasis, subtitles, eye contact and lip sync. Flag weak moments by scene, line and timestamp for frame-by-frame review.
2. **Attack combinations.** Use *Elden Ring* as a reference for readable wind-ups, connected strikes, impact and recovery. Design original sequences around each fighter’s weapons, movement and established abilities. Give Shurpanakha no lightning attacks. Verify any proposed power for Ravana against the source before animating it. Check transitions, hit timing, dodges and counters in play.
3. **Crowds and reactions.** Check Hanuman’s and Angada’s separate appearances at Ravana’s court against the source. Identify who was present and whether either exchange drew laughter. Stage the appropriate generals, advisers and guards, with reactions timed to the speaker. Review other scenes where an audience is implied but the space looks empty. Keep faces and actions visible and measure the cost of the added crowd.
4. **Compression and loading — half a day.** Measure download size, startup, scene transitions, frame stalls and peak memory. Prioritize lossless changes and loading only what the current stretch of the chapter needs. Confirm that character detail, animation, dialogue and scenery retain their quality.
5. **Deployment decision.** Review the latest complete campaign run, saves and Continue, browser and device results, and outstanding blockers. Record whether the build is ready and what still prevents release.

Keep this temporary file through **Friday, 8 January 2027**. Carry forward unresolved items and delete the file after that date.

## Original playtest — Friday, 1 January 2027

**Hold the release.** The Windows campaign at `709a31e6` has two independent progression blockers. The first stops a fresh journey in Chapter IV. The second stops Chapter VI even if the player starts there directly. Quitting and choosing Continue reproduced both failures.

Tested Friday, 1 January 2027. No payment testing.

**The published [browser game](https://deba-maity.github.io/asphalt/ramayana/) is still the three-chapter version.** On that version use Continue to protect an active save. Begin in Mithila overwrote a city checkpoint without asking. The page stopped responding for 18.89 s and 18.09 s on two clean starts. Both recovered. On Windows, Begin to first movement took 13.11–13.59 s.

**The environments need another pass in motion.** Some of the most disruptive problems come from geometry obstructing the action. A roof or wall covered Hanuman’s climb in all 18 samples over ten seconds above the workshops. The chariot frame crossed a target while Rama was aiming. Prioritize these obstructions over adding more scenery.

[Visual priorities](#where-the-visuals-need-work) · [Coverage](#coverage) · [Windows timings](#loading-and-stalls-on-windows) · [Browser test](#published-browser-game) · [Blockers](#progression-blockers) · [Chapter index](#evidence-by-chapter)

## What to tackle first

1. **Restore progression.** Separate the old witness encounter from the new battlefield scenery and type the cave segment length explicitly. Run the five affected activities, both trapped saves and one new game through the end on a clean build. Add a build check that loads every encounter script and verifies the methods its caller uses.
2. **Make the opening responsive.** Check the interval from Begin to first movement and each pause after the loader disappears. Log input, frame presentation and audio starts together. Prepare the most expensive first-use graphics and characters before starting dialogue or timed gameplay.
3. **Keep the action visible.** Fix the branch in Tataka’s forest, the Ayodhya balcony crest, the rooftops in Lanka and the chariot sightlines first. Verify both banks, both camera directions and the other side of each transition. Give long objectives a second line.
4. **Let each line finish once.** Resolve silent counsel in VIII, repeated openings in V–VII and cut-off Hindi in II and IV. Match the scene clock to the selected recording. Retest uninterrupted, with Next, after a pause and after switching language. Listen to pronunciation and levels on speakers and headphones, and watch lip sync.
5. **Fix hands, clothing and shared actions.** Prioritize the bow draw, Dipika’s pots, Sita’s ring and litter, Rama and Lakshmana’s embrace, the bowl and boulder carries, and the bearers. Review entry, sustained contact and release from the player’s camera. Vary the spearmen and give supporting actors distinct blocking.
6. **Finish the environments from walking and flight height.** Mask grass from interiors and ritual floors. Close exposed set edges, blend the sea and sky, and correct the cut-off water in the reverse angles. Preserve the detail of the strongest shots. Recheck visual continuity after every camera fix.
7. **Test the actual release builds.** Give each build a visible revision. Validate a fresh browser export with cache empty, a reload, failed download recovery and a long session. Use a physical integrated-graphics laptop and phones before deciding a release date. Include pauses, refocusing, touch, controller, retries, checkpoint recovery and a full human playthrough without tooling.

## Where the visuals need work

| Start here | What the player sees | Check after the fix |
| --- | --- | --- |
| Mithila market and the Nandigrama milk jars | Malini’s eyelids and brows break up in close-up. Greeters share one stiff garland pose. Shadows differ on the same rug. Dipika’s hands sink into the pots. | Walk past the stalls, talk to Malini and inspect both jar choices. Check contacts at the hands and feet as each actor turns. |
| Samudra, Agni and the soldiers | Samudra wears two crowns. Agni has overlapping rings. Two formations reuse the same spearman. | Check for decorations already built into each model. Vary nearby faces, body shapes, armour and stances. |
| Rama, Sita and Lakshmana | Rama’s elbow folds into an S at full draw. His hand reaches Lakshmana’s mouth in the embrace. A canopy rail cuts through Sita and she sinks into the litter. | Watch the whole draw, hold and release. Inspect each two-person gesture and each boarding action at normal speed. |
| Mahendra, Lanka and the funeral shore | Water breaks into dark polygons near takeoff. The audience hall opens onto flat planes. Grass grows through the throne room. Water turns white on the reverse angle of the offering. | Compare the approach, the reverse shot and the camera on exit. Check vegetation after every move indoors. |
| Fire and coronation lighting | Agni’s flames read as horizontal strips. At the end Sita is visibly brighter than Rama. | Give the fire depth and check light on the actors’ faces. Match face exposure in the throne shot. |

The detailed entries below include follow-ups and cleared suspicions. A repeated finding in several shots can share one cause, so the number of entries is not a bug count.

## Coverage

| Chapter | Locations | Result on the unmodified game | First place to inspect |
| --- | ---: | --- | --- |
| I · Mithila | 13 | Completed | Tataka’s second bank order and Rama’s final draw |
| II · Ayodhya | 16 | Completed | Balcony sightlines, the Ganga and the return to Nandigrama |
| III · Dandaka | 12 | Completed | Floating sword, handoffs and water crossings |
| IV · Panchavati | 8 | **Blocked** | The animal clues after `askanimals` at the empty hut |
| V · Kishkindha | 9 | Completed separately | Kabandha vanishes, Shabari’s altar and Vali’s first duel |
| VI · Southern search | 11 | **Blocked** | `search_soundings` after the longer echo |
| VII · Lanka | 15 | Completed separately | Roofs hide Hanuman, the ring close-up and audience hall |
| VIII · The southern shore | 12 | Completed separately | Counsel with no voices, duplicate crown, beach and bridge |
| IX · Siege | 24 | Completed separately | Giant’s entrance, floating boulder and the throne-room floor |
| X · The final battle and homecoming | 35 | Completed separately | Aiming, Ravana’s fall, funeral, litter and marketplace |

A separate start from Tataka took the normal chapter-end buttons through I–III, then failed immediately after `askanimals` in IV. The first progression errors were the missing `begin`, `prompt` and `advice` methods. The test driver subsequently failed while requesting its debug sample. See `main/link.log` and `main/through/phases.log`.

An audit of 221 driver scripts and 529 encounter references found **five broken links from two causes**. The missing witness activity affects `emptyhut/5`, `fallenwheel/3`, `fallenwheel/5` and `kingofbirds/0`. The cave script fails at `darkcave/2`. See `middle/smoke/test.log`.

### How to reproduce the diagnostic run

In a disposable copy only, move the scenery helper from `borrowed/witness.gd` to `borrowed/proof_traces.gd` and update its reference in `borrowed/proof.gd`. Restore the original `borrowed/witness.gd` from `c2448b16`. In `borrowed/search_soundings.gd`, declare `length_m` as a float. These paths are relative to `ramayana/mithila/space/`. The scenery helper must remain available for the later campaign. A first attempt to swap the witness file in memory confused the test harness in IX, so the follow-up used separate files.

The corrected diagnostic route reached the Chapter X coronation using the chapter-end buttons from Tataka onward. It visited **155 locations** and logged 1,976 phase changes, 1,946 Hindi speech starts and 37,936 rig observations on 126 model or costume keys. The headless engine reported a peak of 2,421 MiB of tracked static memory. That counter excludes other costs such as browser and graphics memory. The checks for broken skeletons, joint separation and excessive wrist bend passed. The rendered evidence below shows how a hand can still miss its prop.

Both trapped saves advanced after the diagnostic changes. English and Hindi tests separately covered IV–VI. The combined Hindi run exported a valid portable journey at every chapter end. The diagnostic files stayed in a test copy. No changes to the playable campaign are included here.

The unchanged game imported the final journey and retained it through a fresh process. All **531 recorded moments** across the 114 locations in IV–X resolved to the expected area and step. This was a check of the saved records. Selected moments were also replayed in the engine. Cancelling the restart confirmation for each of the ten completed chapters left the save unchanged. Eighteen numeric values rounded on storage, with a maximum measured difference below 0.000001. Evidence in `main/linked/phases.log`, `main/imported.log` and `main/saved.log`.

### Checks that passed

- The title defaulted to Medium. All five difficulty options were available during play. Pro and the selected Hindi voice setting survived a restart. An English-to-Hindi switch took effect on the next line. Difficulty balance still needs human playtesting.
- Revisits covered all 16 Ayodhya and 12 Dandaka locations. The Nandigrama retest completed with 231 checks. The largest difference in its two position coordinates after saving was below 0.000001 metre.
- In VII–IX, the input run covered 51 locations using simulated keyboard and pointer input, with pauses. All 13 separate checkpoint retries preserved the save. Chapter X also completed on the unchanged game in both a headless run and a rendered run over 261 phase changes. Four trials of the final guard preserved the main save.

### Loading and stalls on Windows

These checks ran one native client at a time at 1280 × 720 with a 30 FPS target, hidden and without screenshots during measurement. Each opening used a fresh game profile on the same PC. The caches of the operating system and graphics driver may already have been warm. The launcher’s one-time source preparation is separate.

| Setting | Engine to title | Begin to ready | Ready to first movement | Begin to movement | Median / 95th percentile frame interval | Worst opening gap |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Smooth | 4.36 s | 10.67 s | 2.44 s | **13.11 s** | 33 / 34 ms | 2.41 s |
| HD | 4.09 s | 11.03 s | 2.56 s | **13.59 s** | 33 / 34 ms | 2.55 s |

The title was selected by the test script. Movement keys were simulated from the first ready update. Each run continued through the second bank choice and barrage. The two-second pauses recovered. A second hitch in the first reply took 491 ms in Smooth and 511 ms in HD. The close frame intervals between hitches make an average FPS figure misleading. See `main/smooth.log` and `main/hd.log`.

**Replay a moment** used Smooth adaptive on the original game after importing the diagnostic journey. Each row measures entry to the first ready draw, then the largest gap between draws in the next 5.1 seconds. These are selected replay starts, so timings may differ when walking naturally from the previous area. A voice start coinciding with a gap does not prove what consumed the time. The last two rows revisit the same selections in the same process. See `main/repeat.log`.

| Chapter and moment | Entry to ready | Longest gap after ready |
| --- | ---: | ---: |
| VII · `citygate.10` | 14.81 s | 3,865 ms |
| VIII · `wallwatch.25` | 4.19 s | 3,821 ms |
| VIII · `fivefigures.50` | 3.49 s | 157 ms |
| IX · `drumsbelow.10` | 2.86 s | 613 ms |
| IX · `stonepath.10` | 3.98 s | 2,106 ms |
| IX · `wreckwatch.10` | 4.08 s | 2,809 ms |
| IX · `firstlight.170` | 3.44 s | 1,444 ms |
| IX · `westsally.10` | 3.87 s | 812 ms |
| IX · `twobrothers.10` | 3.79 s | 406 ms |
| X · `swordroad.10` | 3.47 s | 207 ms |
| X · `wingsanswered.40` | 3.66 s | 1,115 ms |
| X · `weaponofbrahma.10` | 4.95 s | 1,145 ms |
| X · `opentothepeople.10` | 5.34 s | 3,362 ms |
| X · `pushpaka.10` | 4.67 s | 886 ms |
| X · `homestreet.220` | 5.74 s | 833 ms |
| X · `abhisheka.280` | 4.62 s | 1,695 ms |
| VII · `citygate.10` (repeat) | 3.51 s | 253 ms |
| VIII · `wallwatch.25` (repeat) | 3.82 s | 1,625 ms |

Ten of the 18 selected replay starts had a gap over one second. All recovered. The city gate pause fell from 3,865 ms to 253 ms on the second entry in the same process. The potter’s road still paused for 1,625 ms on repeat.

The timing log reports `SAVED false` when comparing against the original portable data. The import rounded numeric values. The on-disk save after all replays was byte-for-byte identical to the separately verified import.

### Published browser game

The live [GitHub Pages build](https://deba-maity.github.io/asphalt/ramayana/) identifies itself as Chapters I–III. These measurements apply only to that version. Two clean Chromium launches used the Intel GPU, an isolated browser profile, a 1280 × 720 viewport and mouse and keyboard input. The test used the page as published, without modifying the game. Only disposable saves were used. Nothing was uploaded or deployed.

| Road to Mithila | Longest browser main-thread task | Longest gap between animation callbacks |
| --- | ---: | ---: |
| First clean start | 18.89 s | 18.88 s |
| Second clean start | 18.09 s | 18.08 s |
| Repeat opening in the first browser context | 1.35 s | 1.33 s |

Both clean starts recovered. Browser frame callbacks measure page responsiveness. The game can render fewer frames. The first long pause began around 3.4 s after Begin while the screen still gave walking instructions. The second run requested no screenshot during that interval. The first trace recorded about 102.8 MB transferred by the opening conversation and 119.1 MB by the ford. The trace establishes long main-thread work. It does not identify the particular shader, loading step or memory constraint responsible.

**Save warning for the published version.** Continue restored the saved ford objective and score, but a single later click on Begin in Mithila replaced the city checkpoint without confirmation. A page reload confirmed the loss. On the current Windows game the same city data survived cancelling each Chapter I opening, and Continue returned to the market. Verify this behaviour on a fresh ten-chapter browser export before publication. Evidence in `main/published/`, `main/secondStart/` and `main/protect.log`.

## How to read the findings

Three agents covered I–III, IV–VI and VII–IX. The lead agent reviewed X and ran separate connected, save, controls and performance checks. Windows 11, Intel i7-1185G7, Iris Xe, 32 GB RAM and Godot 4.7.2. Profiles were isolated. These were scripted playtests using the actual engine, with accelerated progression, rendered samples and selected real-time replays. Some drivers used game state to navigate, aim or advance an encounter. A successful route can still hide the target or give unclear instructions.

The chapter samples and close-up rechecks covered 2,989 game captures. Six additional normal-speed replays in `main/motion/` added 132 captures across three rooftop climbs and three Chapter X scenes. All six left the save unchanged. Review used contact sheets and individual frames. A sampled pose can expose clipping without establishing how long it lasts. Model and joint checks do not certify visual quality. Audio findings come from cue dispatch, playback position and caption timing with dummy audio. No listening test or physical phone test was performed.

**Blocker** stops progress. **High** seriously impairs playing, understanding or seeing an important scene. **Medium** and **Low** identify smaller improvements. Timing suspects need confirmation on the target build. Several observations can describe one underlying defect.

Entries were recorded during the runs and regrouped for triage. The local evidence root is `tools/cache/reviewJan01/`. Early frames use `early/flow`, `early/choice` and `early/cities`. IV–VI visual samples use `middle/visual` on the diagnostic route. VII–IX use `late/live` and `late/closest`. X uses `main/view`. Four-digit or three-digit numbers refer to the start of a filename. Test logs, saves and images are local only.

## Evidence by chapter

[I · Mithila](#chapter-i--mithila) · [II · Ayodhya](#chapter-ii--ayodhya) · [III · Dandaka](#chapter-iii--dandaka) · [IV · Panchavati](#chapter-iv--panchavati) · [V · Kishkindha](#chapter-v--kishkindha)

[VI · Southern search](#chapter-vi--southern-search) · [VII · Lanka](#chapter-vii--lanka) · [VIII · The southern shore](#chapter-viii--the-southern-shore) · [IX · Siege](#chapter-ix--siege) · [X · The final battle and homecoming](#chapter-x--the-final-battle-and-homecoming)

## Progression blockers

- **IV · No answer, animal tracks** · Blocker · observed<br>
  Follow the trail at the empty hut through the end of `askanimals` (leg 5). The next interaction cannot start. `borrowed/tasks.gd:77` calls `begin()` on `borrowed/witness.gd`, now a scenery helper with no `begin`, `prompt` or `advice`. Restore the encounter driver from the prior revision under its own filename, separate it from the scenery used by `proof.gd`, and retest through the end of IV. Evidence in `middle/survey/test.log`.

- **IV · Gold in the dust and Water for a friend** · Blocker · confirmed dispatch<br>
  The route table also sends `witness_bearing` and `witness_words` in `fallenwheel`, then `witness_rites` in `kingofbirds`, to the same missing encounter implementation. Skipping only the empty hut cannot resolve progression. Retest all four tasks and the IV to V handoff.

- **VI · Dark cave, soundings** · Blocker · observed<br>
  After following the longer echo at `darkcave` leg 1, the next activity stops at age zero. Godot cannot infer `length_m` in `borrowed/search_soundings.gd:64`. The driver fails to load at `tasks.gd:76`, and 215 simulated seconds passed with no progress. Give the segment length an explicit float type and test from the echo through the rift. Log `middle/onwards/test.log`.

- **IV and VI · Continue from title** · Blocker · observed<br>
  Restarted the unmodified game twice with copies of the failing saves. Continue IV reproduced the missing herd driver after the conversation. Continue VI dropped directly into `search_soundings` with a null driver. Pressing E could not advance either. An isolated test with the old witness script and an explicit float for `length_m` cleared all 28 locations and saved 126 moments across IV–VI. Check both existing saves when shipping the repair. Logs in `middle/retry-survey`, `middle/retry-onwards` and `middle/trial`.

## Loading and distribution

- **Setup · Windows source launcher** · High for developers · observed<br>
  On revision `709a31e6`, preparation asked to regenerate all 201 characters despite an existing 201-scene cache. The cast script revisions matched and the asset changes were environment lighting. The cast cache key changed. This happens before gameplay. Check the first upgrade path and show preparation progress separately from game loading. Review uses the already-built cast with freshly imported environments.

- **Distribution · public browser build** · High · observed<br>
  The public [GitHub Pages game](https://deba-maity.github.io/asphalt/ramayana/) still advertises Chapters I–III, with a 22 December 2026 Last-Modified header, whereas the Windows campaign has ten. Players following that link cannot verify this week's environment or streaming work. Show a build ID and test an updated staging URL before publishing.

- **Windows · Tataka, Smooth at 1280×720** · High · reproduced alone<br>
  The title was ready at 4.36 s. Begin took another 10.67 s to report the forest ready. The next update waited 2.41 s. With movement keys held from the start, the first change of position came 2.44 s after ready. Keep a responsive loading indicator until the first playable frames render, then check first input on a cold launch. Single real-time Godot client with simulated key events and no screenshot capture. `main/smooth.log`.

- **Windows · Tataka, HD at 1280×720** · High · reproduced alone<br>
  The title was ready at 4.09 s. Begin took 11.03 s to report ready, followed by a 2.55 s gap and first movement at 2.56 s after ready. The stall occurs on both quality settings. Check graphics preparation and first-use costs before changing model or texture quality. `main/hd.log`.

- **Browser · Published Begin in Mithila** · High · observed<br>
  A clean GitHub Pages session told me to walk with WASD while it displayed an empty painted road, Skip scene and Next. The next screen check, requested 3.3 s later, was still waiting over 10 s later. Give this stage visible preparation progress and only show movement instructions once a character can respond. `main/published/began.jpg` and `run.log`. This is the public I–III build.

- **Browser · Published Road to Mithila** · High · confirmed<br>
  In a clean 1280×720 Chromium profile on Iris Xe, clicking Begin at 16.51 s in the page trace led to an 18.89 s continuous main-thread task starting at 19.89 s. No animation callbacks arrived for 18.88 s. The scene recovered. The initial engine/title also had a 4.89 s task. Profile scene construction, upload and graphics compilation before blaming bandwidth or memory. The last festival response finished about 0.06 s after the long task began. `main/published/road.json`.

- **Browser · Published river crossing** · High · observed<br>
  After Skip scene the river crossing loading bar appeared. Two successive main-thread tasks lasted 3.87 and 3.90 s while entering bow practice. The range accepted Escape and showed Resume. Include this second load when checking transitions and keep input hints appropriate to aiming. `main/published/resume.jpg`, `paused.json`.

- **Browser · Published Begin in Mithila with an active checkpoint** · High · confirmed<br>
  Reached Malini in the city, then reloaded. Continue appeared. A single click on Begin in Mithila replaced the active save with `road`, zeroed both play clocks and removed the bridge choice, score and city state without asking. Add a clear overwrite warning to this route. Only a disposable browser test profile was used. Compare `main/published/title3.json` with `freshagain.json`.

- **Browser · Published second clean launch** · High · confirmed twice<br>
  Opened a new Chromium process and clean profile. Waited 29 s after Begin before requesting an image. A second main-thread task lasted 18.09 s, with an 18.08 s gap between animation callbacks. This reproduced the freeze without capturing any frames during loading. `main/secondStart/settled.json`.

- **Browser · Published pontoon approach** · Medium · observed<br>
  Coming up beside the flag on the starting bank counted the bridge choice and advanced to “Shoot the sluice release” while Rama still needed to cross the river. The new marker was 70 m away off to the right. Keep a waypoint on the far end until the player actually crosses. Lakshmana also filled the camera directly behind Rama at the flag. `main/published/farbank.jpg`, `turn.jpg`.

- **Browser · Published North ford** · Medium · observed<br>
  At the northern shore the diamond shows Mithila 29 m straight across uncrossable water. Clicking the far shore gave no visible route or message. The map showed the crossing to the left. The distance rose to 41 m while taking the correct detour. Mark the nearest usable crossing when the direct line crosses water. Lakshmana again stood in the camera on leaving the bridge. `main/published/seek.jpg`, `rivermap.jpg`, `fordstop.jpg`, `northend.jpg`.

- **Browser · Published Mithila market** · Medium · observed<br>
  Malini says a crowd prevents entry, yet the visible central lane under the garlands is nearly empty. Two bystanders in the same pale-yellow sari stand opposite each other and another figure overlaps Malini in the dialogue angle. Vary their work and clothes, and make the reason for the detour visible. `main/published/talkstreet.jpg` and `talkstreet2.jpg`. Check separately against the current Windows crowd.

- **Browser · Published repeat opening** · Medium · observed<br>
  The same Begin in Mithila opening on a later load in the same browser context had a 1.35 s longest task instead of 18.89 s on the original start. A further reload still showed `road` with zeroed play time. Keep first and repeat performance separate, and confirm overwrite protection on the next web release. `main/published/repeattrace.json` and `title4.json`.

## Speech across chapters

- **V–VI · automatic speech, both languages** · Medium · observed<br>
  The repeated playback starts also occurred in Hindi on Hanuman’s Pampa line and the first two lines at Mahendra. English replayed seven of the nine tested takes across Pampa, Mahendra and Surasa. Include both languages and letting the subtitles expire in the regression check. `middle/en/test.log`, `middle/hi/test.log`.

- **VII–IX · Speech timing follow-up** · Medium · observed<br>
  Real-time native replays with dummy audio reproduced the grove restart in Hindi, too. Angada’s assembly clip was still playing at about 3.25 s when stopped in both English and Hindi. The first hammer hit used the safety charge in both replays, but Lakshmana’s voice reached almost its full length with the slower real-time updates. The 2.8 s interruption in The last charge is specific to the 30-step simulation.

## Chapter I · Mithila

- **Tataka’s forest, A brother’s flank** · High · observed<br>
  At the second bank order, “Above the pool · 1/6” (31 s into this test route), a close wooden surface filled the entire 3D view. Only the two diamonds and the HUD were readable while Lakshmana asked which bank to take. The route continued. Check the camera sweep and fade obstructing scenery before the choice. Local capture `early/flow/0010-tataka-travel-2-flank-0.jpg`.

- **Shiva’s bow, final Draw** · High · observed<br>
  Hold Space for Lift, release and hold for Draw. Near the full meter, Rama’s bow arm bends into an S. The elbow rises almost to his eye level, the shoulder caves in and the forearm folds sharply back toward the wrist. His fingers still grasp the bow. Correct the elbow pole, shoulder roll and draw distance together, then inspect the whole draw from the trial camera. Capture `early/cities/0046-lift-stage-5.jpg`.

- **Begin with Tataka, opening wait** · High · observed<br>
  On the regular-drawing HD run at 1280×720 on Intel Iris Xe, title readiness took 7.54 s. Selecting Begin with Tataka took another 17.93 s to reach the playable state and there was a 4.06 s gap between early updates in Approach. No frame capture had started. This was a hidden desktop on a shared machine. Check the loading indicator, warm the first visible effects before handing over control and measure again on an idle laptop. Log `early/choice/review.log`.

- **Tataka, timed barrage after Above the pool** · High · confirmed at normal speed<br>
  Steer slightly left to about (−2.05, 68.46), choose the left bank twice and stay still. The trunk fills the second choice, then a branch covers the target through at least the first 1.9 s of “High throw. Duck or intercept.” Camera near (−3.32, 1.85, 71.98). Clear the line from the camera to Rama and to the incoming stone throughout the bank change and throwing sequence. Regular 30 fps target, no forced draws. Captures `early/choice/0011–0020`.

- **Tataka obstruction diagnosis** · High · confirmed<br>
  The barrage camera sits about 12 cm from the centreline of the low limb at (−3.32, 1.912, 72.08) in `space/promise/woodland_roots.gd:78–81`, inside its bark. `tataka_stage.gd:91–104` only screens the sapling and breakable trees. Shorten the camera distance before it enters `tataka_field.gd:8`’s `BOUGH` region. Preserve crouch clearance and confirm aiming on both banks.

- **Siddhashrama, The wind weapon** · Medium · observed<br>
  The defeated flying ranks return to hovering in formation in `calm`, then vanish on “After the rite”. `ashram_ranks.gd:97–100` keeps them visible during leg 4 and resets their dispersal to zero immediately after `scattered`. Keep the dispersal at its endpoint or hide them throughout the 1.54 s calm beat. Captures `early/flow/0054` to `0056`.

- **The flooded causeway, Rama close-up** · Medium · observed<br>
  On “Open a way to the lotus pond”, a wedge of skin comes through the leather quiver strap on Rama’s right shoulder. Further down, the strap also breaks under the bead chain. Correct the strap fit and its shoulder deformation in the walking costume. Capture `early/cities/0010-ford-travel-2-scene-1.jpg`.

- **Mithila, The Procession and The Blue Silk** · Medium · observed<br>
  Walk past Malini toward the garden without stopping at the stalls. Several greeters on the same side of the street repeat the same rigid garland pose and straight, cone-shaped skirt. In the gate close-up, the woman on the left has almost no contact shadow against the light rug. Vary their weight, hands and silhouette and check where the ground shadows sit relative to the rug. Captures `early/cities/0022` and `0023`.

- **Bow trial, Lift** · Medium · observed<br>
  In the wide view behind kneeling Rama the flowering trees have broad flat, slanted leaf layers and repeated pink clusters. The silhouette cuts straight through the arches, especially above the three spectators. Reorient and break up the canopy on the trial camera’s sightline. Check `early/cities/0044-lift-stage-3.jpg`.

- **Wedding, Beside the sacred fire** · Medium · observed<br>
  On “Then take this one with me”, a skin-coloured streak extends from Rama’s chin into the blurred background and the leaves around his hair smear horizontally. Compare the sharp profile edge to the immediately adjacent pillars in HD. Protect the foreground silhouette in the blur pass. Capture `early/cities/0081-wedding-story-4.jpg`.

- **Loading The Road to Mithila and the wedding** · Medium · suspected<br>
  On this Intel Iris Xe in HD, Begin in Mithila took 13.96 s from selection to the opening shot, and entering the wedding from Vigil took 12.00 s. Both resumed automatically. These intervals include the hidden capture driver and other tests running on the machine. Retest on an idle laptop with regular drawing before quoting player wait times. Check preloading and feedback during these transitions. Log `early/cities/phases.log`, `LOAD road` and `LOAD wedding`.

- **The Blue Silk, Malini close-up** · Medium · observed<br>
  The speaking face has a visibly broken outline at the eyelids and brows, and the flute sits almost vertically against her body as both elbows angle out. Behind her the man has a dark oval between his feet while the woman across the rug has almost no shadow. Check facial antialiasing and eye lighting, give Malini a more relaxed grip, and match the extras’ contact shadows in this specific camera. `early/cities/0023`.

- **Siddhashrama, Choose your ground** · Low · observed<br>
  In the “Five nights pass” shot a broad, evenly gridded ramp dominates the view behind Vishvamitra. Grass clumps also cut through the white and red altar rings. Break up the smooth slope with stone edge detail and mask the planted grass off the ritual markings. Capture `early/flow/0029-siddhashrama-travel-0-days-0.jpg`.

- **The Returning Riders** · Low · observed<br>
  Lakshmana’s first subtitle page ends “I thought I would hear the” before “wheels of Father’s chariot”. The sentence does continue. `screen_ink.gd:51–69` starts testing split positions at character 29, missing the full stop after “The riders are back.” Allow a shorter opening clause and avoid ending a page on an article. Capture `early/cities/0058`.

## Chapter II · Ayodhya

- **Ayodhya, The eve of the coronation** · High · observed<br>
  Finish defending the potters and wait for “Years after their wedding…”. The camera is behind a huge spiked sun ornament which hides almost all the balcony, including both people the line introduces. Its rays cross Lakshmana’s torso in the next reverse angle. Move the ornament or reframe the opening and test from both sides of the railing. Captures `early/cities/0108` and `0110`.

- **Kaikeyi’s apartments** · High · observed<br>
  The same palace sun ornament also completely obscures the street Manthara points out. On “Look down at the street, my queen”, only its back and a sliver of sky are visible. Give the opening street view a clear path beyond the ornament. Check this angle alongside the coronation opening. Capture `early/cities/0143-ayodhya-travel-7-scene-manthara-0.jpg`.

- **Guide the cattle to the western gate** · High · observed<br>
  Follow behind the herd near the first bend. The nearest dark cow has a hoof suspended on its own behind the lifted hind leg and several calves have visible air gaps above their hooves. One tail is broken into separate pieces. Verify the fitted hoof and tail transforms against each moving joint and check their contact at mid-stride. Capture `early/cities/0218-sarayu-travel-2-activity-herd-1.jpg`.

- **Guha and the Ganga, The night watch** · High · observed<br>
  On “How could I sleep…”, Rama and Sita look buried inside the blankets. Only the crown of each head protrudes through a vertical cloth face, with no readable face or neck. The two oversized blankets have nearly identical rigid arches. Fit the pillows and blanket openings to the sleeping poses and lower the camera enough to show them resting. Capture `early/cities/0291-ganga-travel-2-scene-watch-1.jpg`.

- **Vatsa, At the fork** · High · observed<br>
  Inspect the first deer tracks. Lakshmana’s head folds under his chest so far that his face is upside down and points back at his knee. His neck meets his equipment and his fingers hang straight down. Repose him in a shallow kneel with shoulders above the marks and eyes directed toward them. Capture `early/cities/0318-vatsa-travel-0-scene-traces-0.jpg`.

- **The Sound in the Reeds, young Dasharatha** · High · observed<br>
  On “I drew my bow”, the arrow crosses the base of Dasharatha’s thumb. His forward elbow stays sharply folded and the pulling hand is well in front of his face. Recheck the draw pose and arrow rest with this younger body and the trial bow as separate cases. Capture `early/cities/0425`.

- **A city without music, Kaikeyi’s apartments** · High · observed<br>
  On Bharata’s “When I came home I had a father and an elder brother”, the close camera shows the back of Kaikeyi’s waist and elbow. Her arm hides his face and his necklace crosses her belt, while her own head is cropped out. Reframe across their profiles and check kneeling distance. Capture `early/cities/0475-bereft-travel-2-scene-ashes-4.jpg`.

- **The brothers, Rama revives** · High · observed<br>
  In “I promised him I would come back”, Bharata’s crown presses against Rama’s eye and a feathered arrow bundle cuts through the assisting hand on the same side. Sita’s bowl also hides her face. Separate the two heads, stow the quiver and check hand contacts from this close-up. Capture `early/cities/0558`.

- **Nandigrama, the milk jars** · High · observed<br>
  When Dipika describes the jars, her right hand disappears inside the pot up to the bangles. Choose East landing and the other side shows her left hand sinking through the jar too. Fit the grip to the jar radius and have her support its weight underneath. Captures `early/cities/0609` and `0618`.

- **Father’s word** · High · confirmed in a timed replay<br>
  With the Hindi take playing in real time through the dummy driver, the game moved from `kosala-word-5` to `kosala-word-6` at a playback position of 5.57 s in a 7.27 s file. No Next input was sent. The recorded tail was cut off by about 1.70 s. See `main/voices.log`. Check the fixed timing in `kosala/direction.gd:159`.

- **Yamuna crossing** · High · confirmed in a timed replay<br>
  The Hindi `kosala-yamuna-0` take stopped around 6.32 s of 7.85 s without a Next input, consistent with a fixed 5.808 s cue and a 0.65 s grace period. Check that Sita can finish speaking before control returns. See `main/voices.log`. Check the override in `kosala/ferry.gd:193`.

- **Balcony obstruction diagnosis** · High · observed<br>
  `space/scenery/setting.gd:401–405` puts `SunGate` on the southern arch at (0, 78), scale 1.32 in `kosala-ways.json`. `tools/mithila/scenery/regalia.py:80–84` places rays on both faces at about 6.69 m above ground, directly across the gallery in `space/kosala/balcony.gd:4` at 6.887 m. Use a lower or side-mounted crest at this arch and verify both views before and after the coronation shot.

- **The wooden sandals, Kausalya welcomes Sita** · High · observed<br>
  On “Let me hold you” the shot cuts off both women’s faces and shows her feet poking through the folded cloth. In the embrace, Kausalya’s open hand juts past Sita’s shoulder, palm facing away from her. Reframe the kneel and settle the palm on the upper back. `early/cities/0580–0581`.

- **The Coronation Road, objective 05 of 08** · Medium · observed<br>
  Choose River steps and return to the fork. The 1280×720 HUD cuts “Practise with the captain or go to the water bearers” off at “water bear”. The marker itself says “Water from the rivers”. Shorten the text, wrap the entire objective and align the wording between the heading and marker. Captures `early/cities/0124–0125`, wording in `kosala/journey.gd:371`.

- **Kaikeyi’s rescue memory, transition** · Medium · observed<br>
  Immediately after Manthara holds up the bangle, the close-up shows Kaikeyi’s forearm disappearing into a rigid faceted cloth shape. The floor also ends against empty blue behind her on the left. Keep the hand and cloth contact visible, soften the folds, and frame against the furnished room. Capture `early/cities/0146`.

- **Trijata and the Sarayu** · Medium · observed<br>
  Trijata’s right arm forms a deep rounded hook immediately below the shoulder on “Give me room, then”. The lower arm looks broad beneath the pinched upper arm, especially compared with the other side. Check the staff pose and shoulder weights from this close camera. Capture `early/cities/0205-sarayu-travel-0-scene-furrow-2.jpg`.

- **On the Sarayu, staff throw** · Medium · observed<br>
  On the narrator’s line about the throw, the staff runs across Trijata’s eyes and Lakshmana’s forehead. The visible fingers extend above the shaft without curling over it. Move the camera slightly toward the throwing side and check the grip before release. Capture `early/cities/0209`.

- **Departure, The South Gate** · Medium · observed<br>
  Drive the chariot down the quay route. On Sumantra’s “They are running beside us”, the cut lands in foliage, obscuring the people and most of the chariot. Pull the camera out of the tree canopy or fade the near branches along the route. Capture `early/cities/0244-departure-travel-2-scene-wheels-0.jpg`.

- **Departure to Tamasa** · Medium · observed<br>
  During the escape, Rama and Lakshmana wear plain orange and Sita wears her teal outfit. On the road at Tamasa the brothers are back in the ornate gold and teal or red costumes and Sita wears her red bridal veil. No change is shown. Carry the departure costumes through the camp and convoy, or show a deliberate change. Captures `early/cities/0249`, `0258`, `0261`.

- **A house of leaves, carry the poles** · Medium · observed<br>
  After matching the poles, the brothers put them on the quiver side. Their arrows appear to emerge through the timber. On the first turn leaving the stand the two poles also cross at head height. Stow the quivers during the carry or switch shoulders, then separate their routes on the turn. Captures `early/cities/0385–0386`.

- **Ayodhya, midnight** · Medium · observed<br>
  When Kausalya says “It is the wick in the lamp”, the tiles behind her end in a plain blue void. A jagged opening also cuts across the king’s upper back in the foreground. Complete the reverse-shot wall or change the lens, then check his back mesh while he sits up. Capture `early/cities/0416`.

- **Before dawn, the ascetic’s mother** · Medium · observed<br>
  The overhead opening of “Here is his hair” looks directly into a large opening in the mother’s veil with a grey tuft poking through. Her face and reaching hand are hidden behind the cloth at the beginning of the line. Check the head covering in the deep kneel, then film the gesture from her son’s side. Capture `early/cities/0447`.

- **Chitrakuta to The Search** · Medium · suspected<br>
  After lowering the bow at the sal tree, the transition to the brothers’ search took 16.66 s before the opening scene was ready. This was the slowest of 38 locations in the accelerated run. It recovered without input. Confirm under ordinary rendering, then investigate the preparation of the cottage, the gathering and forest assets. Log `early/cities/phases.log`, `LOAD brothers`.

- **Ayodhya river steps** · Low · observed<br>
  At the checkpoint after choosing River steps, the two straw bundles beside the cart look like flat ochre cutouts with a dark band. They sit directly behind Rama and stand out against the more detailed tiles and cart. Give the bundles textured round sides, varied straw ends and contact shadows. Capture `early/cities/0124`.

- **On the Ganga** · Low · observed<br>
  In Sita’s “Mother Ganga” boat close-up, her veil passes through the woven seat and hangs below its right edge. Drape it behind the seat or author a seated cloth pose. Capture `early/cities/0308-ganga-travel-6-scene-prayer-0.jpg`.

## Chapter III · Dandaka

- **The sword, Sita’s story** · High · observed<br>
  Watch the soldier hand over the sword. The guard intersects his arm and the hilt crosses his open palm. In the next close-up the entire weapon floats in front of the hermit’s wrist while his closed fist sits below it. The blade also has a conspicuous row of square shading seams. Attach the hilt to each grip through the transfer and smooth the blade normals. Captures `early/cities/0700–0701`.

- **Atri and Anasuya, A wedding remembered** · Medium · observed<br>
  In the opening and closing shots of the cloth, Sita and Anasuya hold open palms by its upper corners. Neither visible hand closes around the cloth, which appears to hang unsupported. Curl their thumbs and forefingers over the border and attach the corners to the grips. Captures `early/cities/0643` and `0647`.

- **Viradha’s clearing** · Medium · observed<br>
  In the overhead “The brothers laid him in the earth” shot the forest floor reads as dozens of thick green crosses in the bare dirt, including directly under Viradha. Replace the nearest crossed strips with clustered, tapered grass and leave the burial patch clear. Capture `early/cities/0673`.

- **Monsoon crossing, The dry bank** · Medium · observed<br>
  On Venu’s kingfisher line, the lowest strand of beads vanishes partway across Rama’s orange sash and reappears several beads later. The close shot fills half the screen with that broken strand. Fit the necklace above the cloth in the forest costume. Capture `early/cities/0745`.

- **Panchavati, Raise the cottage** · Medium · observed<br>
  The timber collision from II recurs. Leave the timber stack on the banyan route after “Forked branches”. Lakshmana turns so his long tree trunk cuts through Rama’s shoulder and quiver beneath Rama’s two carried logs. Delay the escort’s first turn until both are facing the path. Capture `early/cities/0788`.

- **Fourteen lances, the reply** · Medium · observed<br>
  On “All fourteen answered together, raising their lances”, the shot faces Rama alone, with his feet behind a rock. The attackers first become readable when the player takes aim. Add a reverse shot of the group raising the lances before returning control. Captures `early/cities/0817–0818`.

- **Janasthana, The iron bar** · Medium · observed<br>
  Finish the axle encounter. Dushana stands empty-handed beside Rama as the narrator describes him arriving with an iron bar. Only after the cut to combat does he appear farther back behind the wheel holding the weapon. Equip the bar during the approach and match the distance across the cut. Captures `early/cities/0845–0846`.

## Chapter IV · Panchavati

- **The pilgrim’s hand** · High · observed<br>
  After Catch light, the circular bowstring mark appears beside the visitor’s torso, separated from his wrist. Sita’s line specifically depends on seeing that mark. Track the visible wrist through the return to the staff and move closer to the skin. The fruit in this close shot also looks like five solid flat discs. Captures `middle/visual/070–071`.

- **Ravana’s departure** · High · observed<br>
  During “There, above the trees. Jatayu!” thick foliage fills the screen. Only fragments of the canopy and chariot remain visible. Open a gap in the trees along this camera path or move the camera above the canopy before Sita calls to Jatayu. Capture `middle/visual/083`.

- **No answer, The broken bank** · High · observed<br>
  The fallen tree is a plain brown cylinder with green blocks above it. During “Set weight” the rope appears to run up from Rama’s head while the trunk hangs in midair. Give one end a grounded pivot, tie the rope to the visible hand and use a textured broken trunk with branches. `middle/visual/109–111`.

- **No answer, Where she waited** · High · observed<br>
  Choosing “Part leaves” pushes the camera directly behind Rama. His back and quiver hide the action and the progress ring centres on his shirt. The visible foliage is a wall of green polygon blocks. Offset the camera, expose the gap and replace the temporary leaves. `middle/visual/118`.

- **Gold in the dust, objective 2 of 6** · High · observed in diagnostic route<br>
  Press Follow after identifying the blossoms. At 10 m remaining, Rama runs through hanging trunks and the objective is clipped midword at “Line up a feather or a scrap of silk with the wrec”. Clear the route through the banyan or add collision to the walk mesh. Let the objective wrap within the HUD at 1280 × 720. `middle/visual/134`.

- **Glint, reuniting the deer** · High · observed<br>
  Let Sita return the fawn to the doe. Her Hindi “They always find each other” take lasts 3.147 s. The next conversation replaced it after 1.867 simulated seconds. The final state in `hunt_bloom.gd` completes automatically at 1.816 s. Wait for the active take before entering `wildflowers`. `middle/hindibook/phases.log`, `combat-a1147ae36177`.

- **The plea and the wrist clue** · High · observed<br>
  With Hindi selected, choose “Ask for his help”. Lakshmana’s reply replaces Sita’s 3.721 s plea after 2.333 simulated seconds. After examining the wrist, the 4.832 s explanation gives way to `guestname` at 3.667 s. Both cuts use fixed timers (`hunt_cry.gd:131`, `threshold.gd:153`). Wait for the selected voice before starting the next line. `middle/hindibook/phases.log`.

- **Glint, flower gift** · Medium · observed<br>
  After placing the blossoms, Rama’s open hand crosses the centre of Sita’s chest in the shot. It reads as misplaced contact. Sita’s near sleeve also rises into a hard hump at the shoulder. Retract the hand toward Rama’s own side, check the angle and smooth the sleeve around the raised arm. Capture `middle/visual/002_glint_00_activity.jpg`.

- **A handful of grain** · Medium · observed<br>
  In the overhead fawn walk, the green ground breaks into hundreds of conspicuous X-shaped grass cards. The route instructions ask players to read moss and dry leaves, but the crossings are hard to distinguish under the repeated shapes. Vary the ground cover, reduce the crossed cards near the camera, and give the two surfaces distinct textures. Capture `middle/visual/003`.

- **Maricha’s false trail, Grass tied to a branch** · Medium · observed<br>
  At the log-or-reeds choice the stream runs straight into the side of the cottage, under the timber wall and clay jars. Dry-land plants poke through the water. Move the cottage clear of the creek and exclude the bank vegetation from the water strip. Capture `middle/visual/025`.

- **Jatayu’s fall** · Medium · observed<br>
  His wings remain outstretched over “Ravana’s blade cut through Jatayu’s wings.” In the next shot the near wing covers almost all of his face while he reports the direction of flight. Let one wing collapse visibly at the strike, then frame his eyes and beak from the front as he lands. `middle/visual/100–101`.

## Chapter V · Kishkindha

- **Kabandha, Caught together** · High · observed<br>
  The monster vanishes between his attack and the struggle. For all three lines of `boundbrothers` the brothers stand freely and exchange ordinary gestures in an empty clearing. Kabandha reappears gripping both men as soon as control resumes. Keep the grapple visible throughout the exchange. `middle/visual/169–174` and the visible cast log confirm the discontinuity.

- **Shabari, Matanga’s altars** · High · observed<br>
  On the flower offering, grass and wildflowers grow through the patterned ritual floor, into the fire pit and through the lit lamp bowls. They also mask the flowers the player is placing. Mask the full platform radius when scattering plants, including the lamp positions. `middle/visual/198`.

- **First duel, Lower bow** · High · observed<br>
  The player is told the brothers look too alike for Rama to shoot. The aiming view clearly separates Vali in red with large shoulder armour from Sugriva in bright blue. The flower garland then solves a problem the player never saw. Let them cross and overlap under dust or backlight, and make the garland the first reliable cue from Rama’s angle. `middle/visual/289, 298, 305`.

- **Hanuman’s first approach, Pampa** · Medium · observed<br>
  Leave the opening dialogue to advance automatically. The English line “A pilgrim can approach…” finishes at 9.536 s, restarts at 9.546 s, then cuts to the next action at 9.686 s. Playback state was measured with a dummy audio driver. Listen for a repeated syllable on speakers. `soundtrack.gd` clears `current_line` on completion, but `monkey.gd:293` polls `event_span()` until the subtitle ends. Start each line once, then wait without restarting the clip. Log `middle/en/test.log`.

- **Shabari at the door** · Medium · observed<br>
  Shabari’s shoulder breaks through the side of her orange veil. Its broad, rigid silhouette and the visible gaps over the shoulders stand out in both the doorway profile and the farewell close-up. Give the veil a fabric surface, adjust its shape and weight it to the neck and shoulders. `middle/visual/189–190, 199–200`.

- **Rishyamuka, Wind among the rocks** · Medium · observed<br>
  Landing with both brothers exposes a flat, empty green field with abruptly ending dirt paths and a sharp boundary where the detailed grass stops. The round rock tops look more like bare cut logs than mountain ledges. Add broken stone rims, slope changes and a softer transition in the ground cover under the jump route. `middle/visual/237–243`.

- **Rishyamuka, arrival** · Medium · observed<br>
  All three lines after “Set down” use the same rear angle. Lakshmana’s bow and arrows run straight across Hanuman’s head. The yellow flash they discuss cannot be seen among the rocks. Show the brothers’ reactions and insert the cloth in the stones to set up the next scene. `middle/visual/247–249`.

- **Pact at Rishyamuka, objective 4 of 5** · Medium · observed<br>
  The HUD truncates “Show Sugriva your strength without disturbing the grove” at “disturbing t”, hiding what must be protected. This repeats IV’s objective clipping. During the following test the rocks are plain brown mounds and the trees form a rectangular clump. Wrap the task text and dress both aiming lanes so they are distinct. `middle/visual/270–276`.

- **Tara’s warning at the gate** · Medium · observed<br>
  In both of Tara’s speaking shots her raised shoulder folds into a narrow tube, the armpit pinches sharply and the neck has an abrupt join under the jaw. Black jagged patches also appear along the ground by the pillars. Check the shoulder weights in the reaching pose and inspect the depth blur around the ground cover. `middle/visual/300, 302`.

- **By the river, offering for Vali** · Medium · observed<br>
  Rama kneels to offer water, then Angada says “Father, take this water from my hands” standing with his hands down and his back to the camera. Tara’s foot protrudes through the side of her long skirt. Keep the camera by the water for Angada’s own cupped-hand gesture, and check the skirt during the turn. `middle/visual/324–325`.

- **Rama’s ring** · Medium · observed<br>
  The close-up makes the ring look suspended above the palm. Rama says his name is cut into it, but the camera shows a sun emblem alone. Settle the ring against his hand with a contact shadow and turn it to reveal the inscription, or adjust the line to describe the emblem. `middle/visual/346`.

- **Tara, farewell** · Medium · observed<br>
  At the cut from `alliance_question` to `alliance_kin` one main update took 492 ms on stock headless, 536 ms in the isolated headless run and 849 ms in the rendered run. It resumed on its own. Profile bringing in Tara and Angada before the cut. Parallel checks may inflate wall times. `middle/{onwards,trial,visual}/phases.log`.

- **Fire pact, anklet and cave** · Medium · observed<br>
  Quickly follow the bells and confirm as soon as the reticle aligns. This ordinary objective action replaces Lakshmana’s 4.714 s Hindi line after 1.067 simulated seconds. Walking away from the stone as soon as possible cut Sugriva’s 3.327 s line to 0.733 s. Let the current speech finish before the next conversation unless the player requests Skip. `middle/hindibook/phases.log`.

## Chapter VI · Southern search

- **Mahendra, One bound** · High · observed in diagnostic route<br>
  At the highest jumping platform and takeoff, the reflective water ends abruptly. Dark polygonal gaps cross the left side of the sea, followed by a flat blue strip to the horizon. Extend and blend the sea surface below the entire launch camera view. `middle/visual/461–463`, isolated run.

- **Mahendra, before the leap** · Medium · observed in diagnostic route<br>
  The same replay occurs under `ocean.gd:405` without pressing Next. Angada’s English take ends at 5.235 s, starts again at 5.324 s under the same subtitle, and stops at 5.430 s. Share the once-per-line playback fix with V. `middle/en/test.log` records mixer events, so the audible effect still needs a listening check.

- **Sampati, beach dialogue** · Medium · observed<br>
  Angada’s back and shoulder cover most of Sampati’s head during the vulture’s lines about Jatayu and Sita. The same angle repeats throughout the sequence. Raise the camera or move Angada off the eye line so Sampati’s face remains readable. `middle/visual/429, 432, 434–435, 450, 453`, isolated run.

- **Two young wings** · Medium · observed<br>
  Flat stacks of pale discs are scattered at regular intervals across the sea below Jatayu and Sampati. They look unfinished beside the textured water and sea stacks. Replace the repeated shapes with irregular islands or soft cloud cover, and raise the contrast of the rising-air counter against the bright sky. `middle/visual/436–442`, isolated run.

- **A way down** · Medium · observed<br>
  The path-clearing puzzle uses a bare brown beam with two straight prongs for a branch, three identical dark domes for rocks, and conspicuous green crosses across the sand. Use a fallen limb, distinct beach rocks and fewer intersecting grass planes while preserving the two route outlines. `middle/visual/443–445`, isolated run.

- **A brother’s offering** · Medium · observed<br>
  The camera cuts behind Hanuman when asked to lower the bowl. His leg hides nearly all of the bowl, and his sash crosses Sampati’s eye. Frame the offering from the side so the player can see the hands, bowl and waterline. `middle/visual/447`, isolated run.

- **Sampati, returns to beach** · Medium · observed<br>
  Coming back from the sky flashback and then from Lanka scouting took 688 and 670 ms in single rendered updates, also 817 and 732 ms headless. Both continued. Check the repeated cost of restoring the beach and four actors before switching back. Isolated parallel tests, `middle/{trial,visual}/phases.log`.

- **Golden grove, Swayamprabha** · Low · observed<br>
  During both lines introducing the keeper, the bright stream beside her starts in mid-air, with a visible cut end and no readable spout. Match the depth of field for `BronzeJets` and its outlet or move the fountain out of the portrait. `middle/visual/412–413`, isolated run past the cave blocker.

## Chapter VII · Lanka

- **Return to Sita after the fire, `groveagain`** · High · observed<br>
  Let the dialogue play without pressing Next. With the real-time English speech clock, Hanuman’s opening clip restarted after reaching 3.25 s and ran for another second under the same caption. Sita’s question about crossing the water also restarted for about 0.28 s. In `soundtrack.gd`, `speech.finished` clears `current_line` while `event_span` is still polling through the caption tail. Latch each line until its dialogue row changes. Check other `event_span` conversations for repeated first words.

- **Climbing the outer wall** · High · observed<br>
  Enter the first climbing challenge after the guardian. At 0/7 a large grey roof spike sits squarely between the camera and Hanuman. A second spike protrudes through a landing platform, and plain wall slabs intersect the roofs. The route is playable but the hero and his footing are hard to see. Clear the camera and climb corridor of decorative roof pieces and finish the exposed wall surfaces. Capture `late/live/0003-citygate-1-eaves_stair.jpg`.

- **Above the workshops and The inner patrol** · High · observed<br>
  During both rooftop climbs the camera looks straight into roof tiles and adjacent walls. Hanuman is completely invisible at 0/8 and 2/8, then 0/9 and 3/9. The progress counter and Keep low still respond. The driver could continue using internal state. A player cannot judge the jump. Hide intersecting roof meshes or raise the climb corridor and camera together. Captures `late/live/0009–0010` and `0018–0019`.

- **Search for the Ashoka garden** · High · observed<br>
  At “An ashoka garden behind a high wall,” the establishing shot is filled by oversized faceted green shapes with floating fruit. The following Search shot faces a blank wall with blue roofs slicing through it. Give the player a clear view of the garden and water channel, with scenery matching the grove that follows. Captures `late/live/0021–0022`.

- **Sita reads the ring** · High · observed<br>
  After turning the seal, Sita’s exposed left palm has a hard polygonal seam at the wrist and a raised thumb that looks detached. The hand pointing at the ring has fingers flattened together. The caption mentions Rama’s name while the visible seal only shows a sun. Repair the wrist skin weights, adjust the pointing gesture and reveal the inscription or revise the line. Captures `late/live/0047–0049`.

- **The king of Lanka, audience hall** · High · observed<br>
  Behind Hanuman and the palace guard, the carpet and floor lead straight into a flat green surface facing an untextured blue plane. This unfinished opening remains visible in repeated reverse shots during Vibhishana’s appeal. Close the set with doors, a threshold and visible palace grounds or angle the camera towards the throne. Captures `late/live/0088`, `0092–0098`.

- **First rendered entry into Lanka via Moments** · High · observed<br>
  On Intel Iris Xe at 1280×720, Smooth adaptive 30 FPS, real-time native playback with dummy audio, `citygate.10` took 16.99 s to first ready draw, then 4.34 s without another drawn frame as `roofs_guardian` and the first voice came in. Later gaps settled near 33 ms. The game recovered. Keep the loading indicator responsive through character setup and preload the opening scene incrementally. Check first-play vs replay separately. Evidence `late/timing/godot.log`.

- **City gate, isolated replay** · High · reproduced alone<br>
  With the other game tests closed, the first draw with the interface visible took 14.81 s. Another 3.87 s passed before the next draw, coinciding with the guardian speech start. This explains how a player can see controls over a frozen screen. No screenshot capture during timing. See `main/repeat.log`.

- **Above the workshops, continuous rendering** · High · confirmed at normal speed<br>
  Replayed `highlanes.45` with ordinary drawing, Smooth at 1280×720. All 18 samples from 2.49 to 12.68 s showed the camera looking into roof tiles or a wall. The prompt advances through jumps and hangs, but the player cannot reliably see Hanuman or the ledge. Treat this as a practical obstacle even though the scripted route reached 8/8. `main/motion/0001–0018` and `main/motion.log`.

- **Inner patrol, continuous rendering** · High · confirmed at normal speed<br>
  At `nightwatch.105` the first three frames checked at 1.63, 2.23 and 2.83 s showed the inside of a wall with only the HUD and aim indicators visible. Roof obstructions persisted through the next jumps. Hanuman became briefly visible near 10 seconds. This also occurs outside accelerated play. `main/motion/0019–0036`.

- **Outer wall, continuous rendering** · High · confirmed at normal speed<br>
  At `citygate.15` a large roof spikes through the opening ledge. Only fragments of Hanuman are visible from 0.29 to 2.69 s while the first decision is available. The camera clears once the climb reaches the higher balconies. Test the starting position before inspecting the final platforms. `main/motion/0037–0062`.

- **Lanka rooftops** · Medium · suspected<br>
  Starting at the city gate, the headless driver recorded two long updates (744 and 614 ms) immediately after the area reported ready. The same pattern recurred on entering High Lanes (274 and 384 ms) and Night Watch (378 and 521 ms). Movement resumed. The isolated replay confirmed a longer pause at the city gate. Check the other two locations separately. Profile first-use cast and scenery setup after the loading screen clears.

- **Words behind shutters** · Medium · observed<br>
  During the eavesdropping task the three hiding screens appear as flat teal boxes that cut off both speakers below the waist. The objective says to creep behind a screen. Give these blocks visible fabric or reed texture, supports and a clear gap, and keep the dyer and carrier’s poses readable. Captures `late/live/0011–0012`.

- **The braid in the Ashoka grove** · Medium · observed<br>
  Hanuman says “A single braid. No ornaments.” In the same shot Sita wears a bright forehead chain, earrings, necklace, upper-arm bands, bangles and a belt. The braid is hidden behind her. Use a captive costume consistent with the clue and frame the braid against her shoulder. Capture `late/live/0026-silentbough-2-ashoka_braid.jpg`.

- **Trijata’s dream** · Medium · observed<br>
  Trijata’s purple hood looks like a rigid shell. One side projects away from her torso and the light sleeve breaks up its silhouette. The vines behind her read as rows of flat green squares in the close-up. Fit the fabric to both shoulders and give nearby vines shaped leaves. Capture `late/live/0033-silentbough-4-ashoka_dream.jpg`.

- **The wedding jewel** · Medium · observed<br>
  Sita’s jewel fills her palm as an upright, flat-looking disc. The pearls are visibly polygonal, the ruby has broad horizontal bands and the fingers never close around its edge. Give the prop a close-up mesh, a reflective stone and a clear point of contact in each hand during the transfer. Captures `late/live/0060–0062`.

- **Under the wet cloth** · Medium · observed<br>
  When escorting both residents over the first plank bridge, the destination diamond appears on a spiked blue roof that conceals where the path turns. The raised cloth mostly reads as a floating border. Keep the next foothold and marker clear of roofs and tint the canopy enough to show whom it covers. Capture `late/live/0112-fireescape-6-returnsky_sheltering.jpg`.

- **The returning wind** · Medium · observed<br>
  At Wind 7/7 the wave appears as a solid white wall with long straight streaks and detached triangles along its edge. Break up the foam silhouette and blend the leading spray into the sea so the height and approach are easier to judge. Capture `late/live/0127-northbound-1-returnsky_homewind.jpg`.

- **Madhuvana, What the bees left** · Medium · observed<br>
  The overhead camera reveals hundreds of identical green X shapes across the dirt path. They remain conspicuous while Dadhimukha retrieves the honeycomb, and obscure the ground clues. Clear the travel lane and vary the grass tuft orientation or use a top-down foliage mesh. Captures `late/live/0142–0143` and `0146–0147`.

- **Rama hears Sita’s message** · Medium · observed<br>
  On “Where is she?” and “You have crossed the sea twice for us,” the camera shows Rama’s back and quiver while Lakshmana’s face is framed as the apparent speaker. Cut to Rama’s face from just behind Hanuman before the embrace. Captures `late/live/0156`, `0166`, `0168`.

- **Only Rama would know** · Low · observed<br>
  The rightmost recollection card overlaps the left edge of “Tell Hanuman [R]” at 1280×720. The cards also cover Hanuman’s head. Separate the choices from the secondary action’s click area and reserve a clear strip below both faces. Capture `late/live/0052-sitasring-6-tokens_remember.jpg`.

## Chapter VIII · The southern shore

- **The four gates, The potter’s road** · High · suspected<br>
  After the scouts, `embassy_safewalk` took consecutive updates of 446 and 2,241 ms before the first crossing in the parallel headless run. The route resumed and all three crossings worked. In isolation, the first rendered entry also paused after the loading screen. The earlier `fivefigures` location appears as Ravana’s brother in the map.

- **The march reaches the sea** · High · observed<br>
  During Lakshmana’s first line at the ridge, a hard horizontal seam cuts across the horizon, a broad pale strip separates water and sky, and a mountain on the right appears to hover above empty space. Extend and blend the distant ocean, align the shoreline and seat the rocks in the terrain. Captures `late/live/0188–0189`.

- **A bowl from the sea** · High · observed<br>
  At the wave timing prompt Lakshmana stands upright with both hands at his waist. The bowl hangs unsupported beside his thigh, well above the shoreline. Move him into a crouch and constrain both hands to the bowl as it dips into the wave. Capture `late/live/0223-fivefigures-9-refuge_salt.jpg`.

- **Those who know Lanka** · High · observed<br>
  Ask both sides for counsel before Rama grants refuge. Dialogue captions change but none of the four `viii_fear` or `viii_reason` speech cues started in either English run. The assets exist in both language banks. `refuge.gd` sets caption and time in `next_reply()` without starting the clip. Play the selected take and sync the speaker and camera, especially when advancing from Angada to Jambavan. Capture `late/live/0206-fivefigures-4-refuge_counsel.jpg`.

- **The ocean answers, Samudra** · High · observed<br>
  Samudra has two crowns at once. Large solid yellow cones and turquoise balls sit across the detailed green crown and overlap his halo. `samudra.gd` builds an additional crown after assigning the Ocean model. Remove the duplicate or fit a single finished headdress. The rock just behind his head also has a sharp floating green shelf. Capture `late/live/0236-threewatches-1-samudra_sea.jpg`.

- **Beyond the wash, rescuing Mainda** · High · observed<br>
  On the return jump with Mainda, Hanuman’s upper body passes through a stone block. His fist emerges through the top while his legs hang down the side. The rescue still completes. Adjust the two-character landing height, edge clearance and carry attachment during this transition. Capture `late/live/0285-tidemark-0-bridge_mainda.jpg`.

- **The potter’s road** · High · observed<br>
  In a real-time `wallwatch.25` replay (Iris Xe, Smooth, 1280×720), 4.17 s to first ready draw was followed by 3.41 s without another frame during the Potter’s first voice cue and a further 414 ms stall. The voice cue had cleared by the third frame. Stage the escort actors before releasing the loading screen and start speech once frames are flowing. Evidence `late/timing/godot.log`.

- **Those who know Lanka, bilingual retest** · High · observed<br>
  Let both answers run to completion without pressing Next. In real-time replays the four captions lasted about 20 s with zero speech cues in English and Hindi. This also happens without rapid input. Use the chosen language’s take duration for each reply when connecting `next_reply()` to speech. Log `late/headCounsel/godot.log`.

- **Potter’s road, isolated replay** · High · reproduced alone<br>
  The controls and first cue appeared after 4.19 s. The next frame took another 3.82 s, followed by 353 ms to a frame with the cue already gone. Retain the loader through the expensive setup or distribute that work before starting the conversation. `main/repeat.log`.

- **Five Figures** · Medium · suspected<br>
  In the parallel headless run, updates paused for 1.04 s around the evidence check (`refuge_watch`) and 1.07 s when presenting Vibhishana’s answer (`refuge_answer`). Both finished without a retry. Recheck frame times in one client during these in-place encounter transitions and stage any heavy assets before input resumes.

- **The final embassy, An open court** · Medium · observed<br>
  Ride the hoists, choose “The full assembly” and give no input while Angada speaks. His line “I carry Rama’s words…” ended after 3.37 simulated seconds against a 4.169 s English voice clip. The Hindi clip runs 4.724 s. `embassy_eaves.gd` automatically exits `open` at 3.38 s, risking a clipped ending in both languages. Hold the open doors until the selected clip and caption finish, unless the player skips.

- **The broken file** · Medium · observed<br>
  With the rescue progress bar around three quarters full, Angada is already standing behind Hanuman while the instruction still says to lift the trunk off him. His body also hides one rescuer. Show him pinned or crawling clear until the bar fills and move the camera to the side so both helpers are visible. Capture `late/live/0187-southmarch-4-column_rear.jpg`.

- **Bridge construction** · Medium · suspected<br>
  Several task changes produced a frame of grey sky or distant mountains with the old action prompt still visible. This occurred on the first sampled update of Fourteen yojanas, Spanning the cuts and Twenty more. Check on a continuously rendered run before changing the game, as the sparse capture method can lag at cuts. If visible, retain the previous camera until the next bridge scene is ready. Captures `late/live/0254`, `0261`, `0266`.

- **Bridgehead to the four gates** · Low · observed<br>
  Sugriva says even the last of the army is off the bridge. The next scene opens with Rama ordering everyone to wait for the rear ranks to leave it. Align the two lines with the crossing state. Captures `late/live/0308–0310`.

## Chapter IX · Siege

- **Wings at Night, flying canopy** · High · observed<br>
  At “Take me back” the horizontal canopy rail enters Sita’s abdomen and comes out behind her. Her palms close below the bar. Move Sita fully inside the railing and align the hand pose with it. Check the camera from both sides. Capture `late/live/0405`.

- **Western sally, carrying the boulder** · High · observed<br>
  Pick up the boulder and run toward the culvert. The reddish oval hovers above Hanuman’s head while both hands swing at waist level. Attach an irregular stone to a two-hand carry pose that survives locomotion and the transition into throwing. Captures `late/live/0553–0554`.

- **Western sally, false Sita** · High · observed<br>
  Hanuman explicitly says “The same cloth she wore beneath the tree.” Indrajit’s mirage wears a richly patterned purple, red and gold sari while the earlier grove scene has plain orange clothing. The discrepancy reveals the trick before the story does. Build the decoy from the captive costume and braid, and reserve the visual tell for the intended reveal. Captures `late/live/0550` and `0026`.

- **Echo of grief, Stay with Rama** · High · observed<br>
  Rama is already lying flat before “Reach for Rama before he falls to the ground” appears. Lakshmana kneels too far away to support him, making a successful interaction look like a missed one. Trigger the prompt during the stagger and branch into an assisted descent, or change the action to checking on Rama after the fall. Captures `late/live/0569–0571`.

- **First sight of the giant and search for wounded** · High · observed<br>
  Playing Moments at native speed on Iris Xe, Smooth adaptive, 1280×720, the first ready frame was followed by gaps of 1.52 s at `stonepath.10` and 1.79 s at `wreckwatch.10`. The first giant dialogue had already started. The actual wake-up at `drumsbelow.10` had a shorter 542 ms gap. Spread the first group of character spawns over the load and gate dialogue on the completed first playable draw. Evidence `late/timing/godot.log`.

- **Fallen axle, At the wheels** · High · observed<br>
  The command is to watch the wheels and call named allies when a wheel comes near. The camera looks lengthwise at a nearly empty carriage, hiding both wheels edge-on. Choice labels obscure the nearest allies. Rotate to a three-quarter view exposing both wheels, stage a driver, and keep the call labels below the action. Captures `late/live/0645–0646`.

- **Closing scene in the throne room** · High · observed<br>
  After Sushena’s care, the indoor palace suddenly has dense outdoor grass growing through the royal carpet, tiles, throne steps and at the feet of Ravana and Suparshva. Earlier palace shots are clear. Disable field vegetation for the palace subscene and clear residual camp scatter on transition. Captures `late/live/0677–0680`.

- **Two brothers, reunion** · High · observed<br>
  During “Let me hold you” the brothers’ forearms cross into each other, hands fold back sharply at chest height and a hand presses into Lakshmana’s mouth. In replay `twobrothers.10`, inspect 7.5–8.7 s. Use paired embrace keyframes with offset shoulder contacts, relaxed wrists and palms anchored to the other actor’s upper back. Captures `late/closest/twobrothers.10-181.jpg` and `-208.jpg`.

- **Siege, first frames in isolation** · High · confirmed<br>
  The first sight of the giant stalled for 2.11 s and the watch among the wreckage for 2.81 s on the only running game client. First light held for 1.44 s. These were pauses after the controls appeared. At Western sally the replay’s longest gap was 812 ms. Profile each entry separately from the preceding loading screen. `main/repeat.log`.

- **Kumbhakarna, Where the earth shakes** · Medium · suspected<br>
  Just after the level reported ready, the first `giant_rally` dialogue update sequence included a 1.80 s gap. The next area, A king on his shoulder, had a 1.08 s gap on `giant_boulder`. The fight itself completed. A separate rendered test confirmed an entry pause at the first sight of the giant. Prepare the giant before starting the dialogue clock.

- **The last charge, The shock of the hammer** · Medium · observed<br>
  Wait for Lakshmana to finish giving the rescue instruction before jumping. The first shockwave hits about 2.8 s in on Medium, spends a safety charge and replaces his 3.20 s line with Nila’s reassurance. Hindi runs 3.53 s. Give the player time to hear the objective before starting the first damaging wave. Keep subsequent waves at the intended difficulty.

- **Wings at Night, Sita looks down** · Medium · observed<br>
  Sita identifies the brothers by their bows. The overhead shot shows two bodies and dark spiral rings in a field of X-shaped grass with neither bow visible. Place dropped bows beside them in her eyeline and mask the grass under the bodies. Capture `late/live/0403`.

- **Kumbhakarna, road to the gate** · Medium · observed<br>
  “Take up your spear” shows an empty field under the giant’s ankles with the target circle on his heel. No spear can be seen in this travel shot. Frame and place the spear upright at giant scale just ahead of him, then attach it visibly as he takes it. Capture `late/live/0437`.

- **Wreck watch, Hanuman’s torch** · Medium · observed<br>
  When Hanuman goes to check the wounded, his handheld light is a static solid yellow faceted egg on a plain brown rod. The ordinary camp braziers behind him have a much more convincing flame. Reuse their flame shape, animate the light and give the shaft a proper holder. Captures `late/live/0507`, `0511`.

- **Himalaya, disappearing plants** · Medium · observed<br>
  On “A copper gleam at the roots” the close shot cuts off Hanuman’s head and shows his left hand buried in his trousers, with blocky grass in place of a bare stone. Adjust the resting hand to clear his hip, place an actual stone there and cut back up to face or waist height when the leaves vanish. Capture `late/live/0526`.

- **First light, first words after revival** · Medium · observed<br>
  At “Lakshmana! You are awake” both brothers stand fully upright, arms down and eyes facing forward. Rama looks away from Lakshmana and the “Next” box covers Lakshmana’s waist. Stage one brother hauling up the other, turn their eyes toward each other, and center the two-shot to clear the dialogue controls. Capture `late/live/0540`.

- **Echo of grief, recovery mat** · Medium · observed<br>
  In the prolonged close-up while Lakshmana tends Rama, thick grass protrudes through the entire rug, both characters and the stool. Exclude the camp mat from the procedural grass footprint. Captures `late/live/0570–0575`.

- **Black soil, Separate the companies** · Medium · observed<br>
  When “The flank is open” appears on the right, Jambavan’s head sits inside the aiming ring, directly between the player and the opening. Offset allies out of the active firing line or give the player a clear side angle. Capture `late/live/0605`.

- **Nikumbhila, uncle and nephew** · Medium · observed<br>
  When Vibhishana answers Indrajit with “I know whose son you are,” he is staged in profile toward Hanuman. Hanuman alone faces him in the frame. The argument reads as if it is with Hanuman. Stage the relatives opposite each other with matched eyelines and move the others off that axis. Captures `late/live/0623–0625`.

- **Arrow of Indra, The opening** · Medium · observed<br>
  The center instruction is clipped to “Turn his bow away from Hanum” at 1280×720. Size the hint to its content, wrap or shorten to “Protect Hanuman.” Capture `late/live/0659`.

- **Lakshmana’s final shot** · Medium · observed<br>
  Over his shoulder during “If Rama has kept faith,” Lakshmana draws a plain bow with a separate fully strung ornate bow still on his back. The same prop doubles throughout the exchange. Swap the carried bow to his hand and hide the stowed instance when drawing, then restore on holster. Captures `late/live/0659`, `0662`.

- **Western sally, entry** · Medium · timing to verify<br>
  One accelerated update took 1.03 s on arrival and another took 1.64 s during `mirage_breath` in the linked diagnostic run. Play continued. The isolated replay measured an 812 ms gap at entry. Check the later mirage separately. `main/linked/phases.log`.

## Chapter X · The final battle and homecoming

- **Sugriva’s countercharge** · High · observed<br>
  A chariot rolls straight at the player with no visible horses, yoke or other means of propulsion. The carriage is very plain beside the rider and the near flag covers his face at impact. Fill out the vehicle and clear the flag from the rider’s silhouette. `main/view/0022–0024`.

- **A brother’s mace** · High · observed<br>
  When Vibhishana approaches the horse team, the handle is wider than his head, the mace head goes above the screen and the shaft swallows his hand. It covers the approach at the moment of the left or right choice. Check the scale inherited from the weapon mount and verify the grip and camera at both traces. `main/view/0039–0040`.

- **No one can move it** · High · observed<br>
  In the close shot pulling the spear from Lakshmana, Rama’s knees and feet appear to hover, the bow hangs behind him and the spearhead is a large flat yellow spike hovering over the wound. Fit knees and toes to terrain, anchor the weapon to the impact and match its material to the chariot gold. `main/view/0059–0061`.

- **The physician, Sushena** · High · observed<br>
  On “There is warmth in his hands”, Sushena leans forward with his left wrist buried in his green garment and neither hand visibly examining Lakshmana. Let him check the wrist before rising to give orders. `main/view/0075–0079`.

- **Below the cloud bank** · High · observed<br>
  On the return flight, several islands turn into single-colour mauve cutouts with no surface detail. The coast on either side has normal textures. Check the island material and depth haze over the ocean at this altitude. `main/view/0100–0103`.

- **The blinded driver and The exposed approach** · High · observed<br>
  The near gold chariot post sits directly beneath the aiming reticle and hides the enemy. On the same frame the centre label says “Matali · Draw” and the action button says “Loose”. A scripted shot can land, while a player cannot see the target. Hide or fade foreground fittings on the bow camera, reconcile the two action states and check both sides of each pass. `main/view/0171`, `0190`.

- **The last arrow, immediate aftermath** · High · observed<br>
  At the climax of the entire duel the foreground horses fill the camera, leaving fallen Ravana barely visible under a horse’s muzzle. Matali says the arrow has returned while neither Rama nor the quiver is in view. Reframe to hold on Ravana’s fall, then show the returning arrow and Rama’s reaction. `main/view/0389–0391`.

- **Mandodari’s lament** · High · observed<br>
  A second mourner’s head appears to grow directly out of Mandodari’s veil. Her elbows stay out, hands hover at the belt and her brow and stare change little through several lines of grief. Stagger the mourners, animate her hands and gaze toward Ravana and bring the camera closer for the last line. `main/view/0398–0404`.

- **A road south, leading the bearers** · High · observed<br>
  Vibhishana walks waist-deep through the stacked funeral logs. The bearers swing their arms as they walk. Neither hand grips the poles. Keep their route clear, add hand attachments and check the body and bier alignment through the turn. `main/view/0419–0420`.

- **At the water, Mandodari’s return** · High · observed<br>
  Behind the two mourners, the blue sea from the offering shot changes to an opaque white, stepped surface around the islands. The sand glows orange and the mourner’s shoulder clips the grey veil. Check reverse-camera water coverage and lighting, then refit the veil. `main/view/0423–0425`.

- **Water of Lanka, coronation** · High · observed<br>
  Lakshmana’s near hand disappears into the water vessel up to the thumb in a hero shot. The jar itself looks like flat bands of colour against the decorated throne. Reposition both palms on the outside, bend the fingers and give the vessel proper highlights. `main/view/0474–0476`.

- **Open to the people, Sita’s litter** · High · observed<br>
  Sita appears sunk into the platform up to her hips on the road. On “I know the way from here” a thick gold post covers part of her face and passes inside her folded arms. Seat her on the platform and move the camera into the gap between the posts before the dismount. `main/view/0516–0519, 0524`.

- **What Sita said, Agni’s appearance** · High · observed<br>
  The fire lies across the logs like flat orange ribbons. Agni stands next to Jambavan with two superimposed gold rings, while the lamp post behind crosses both the larger halo and the staff. Build height and depth into the flames, light the actors from the fire, give Agni a clear silhouette and test the transition into this shot. `main/view/0557–0561`.

- **Bharadvaja, gathering fruit** · High · observed<br>
  Sita’s bare toes jut through the back of her skirt just below her hip on the run, with her elbow pulled sharply back. The mangoes in the foreground look almost head-sized. Check running cloth weights, foot clearance and prop scale. `main/view/0641`.

- **Waiting king, Hanuman delivers the news** · High · observed<br>
  The white parasol takes up half the reverse angle and its tassel bisects Hanuman’s face through the announcement and repeated answers about the forest, sea and bridge. Offset the camera past the canopy and check every response branch. `main/view/0675, 0678, 0681–0682, 0685–0697`.

- **Home street, Dipika’s cart** · High · observed<br>
  Rama’s quiver fills most of Dipika’s angle. On Sita’s reply the same quiver hides everything below her eyes. The leather strap also disappears into Rama’s shoulder in broken triangles. Block both speakers ahead of the gear, re-fit the strap and check the following lamp procession. `main/view/0728–0730, 0737`.

- **Sita’s litter, isolated replay** · High · reproduced alone<br>
  `opentothepeople.10` loaded for 5.34 s and then the controls stayed visible during a 3.36 s pause. Check preparation of the visible crowd and litter before the escort begins. The opening sword road sample had a much shorter 207 ms gap. `main/repeat.log`.

- **The blinded driver, continuous rendering** · High · confirmed at normal speed<br>
  Replayed `wingsanswered.30` and the gold upright crossed the enemy at the exact centre of the reticle in consecutive samples at 9.61 and 10.41 seconds after ready. The action button read “Loose” while the centre prompt read “Draw”. Keep this sequence in the archery regression set. `main/motion/0072–0073`.

- **Opening battle and Sita’s public appearance** · Medium · concurrent run<br>
  In the concurrent run, a single travel update took 1.64 s at `swordroad` and 1.48 s at `opentothepeople`. Pushpaka also had a distinct 6.13 s loading interval. All three resumed. See the replay table for the three isolated timings. Evidence in `main/dawn/phases.log`.

- **Seventh day, The final guard** · Medium · observed<br>
  In the `weaponofbrahma` replay (step 30), the action reads “Loose” when the separate prompt says “Move left” or “Wait for him to turn”. In a Medium run with synthetic E input, eight of the fourteen “Loose” samples had no opening. Following that prompt alone took 14 arrows for six targets. With dodges and a confirmed opening, six arrows sufficed. Give a distinct signal for a charged bow versus a clear shot. The main save stayed unchanged in all four trials. See `main/guard.log`.

- **Suparshva’s last line at the grove** · Medium · observed<br>
  On “I will bring your orders to the gate”, his right wrist goes behind the hanging sash and the hand disappears into his hip. Sita looks unusually sharp and speckled in the distance. Move the hand clear of the cloth and check distant face filtering. `main/view/0011`.

- **Battlefield outside Lanka’s gate** · Medium · observed<br>
  The grass seen from above is a repeating pattern of dark X and star shapes, particularly to the right of the chariot. Blend ground colour and varied grass clumps into the path and check this elevated melee angle. `main/view/0024`.

- **The way home, flight markers** · Medium · observed<br>
  The instruction asks for gold streaks. In the mountain pass and above the sea the obstacles look like brown poles with yellow caps hanging in mid-air. The diamonds overlap the mountain Hanuman carries. Give the airborne markers a visible trail and clear space for the progress indicators. `main/view/0097–0103`.

- **Rama on the riverbank** · Medium · observed<br>
  The central instruction banner covers Rama’s chest and arms. The diamonds run across his legs and the rock masks his feet, making the shelter and dodge position harder to judge. Move the hint and progress strip below the danger ring, or frame the character higher. `main/view/0130–0135`.

- **Ravana’s challenge, Out on foot** · Medium · observed<br>
  On “Come out where my horses can see you”, a chariot post divides Ravana’s body and passes directly beside his face, and the driver overlaps his silhouette. Offset this camera to the open side of the rails. `main/view/0138`.

- **The first circuit and Along the southern tents** · Medium · observed<br>
  A circular patch of the same X-shaped grass sits in the wheel ruts of an otherwise bare city road. The switch to the clean surface forms a hard arc across all lanes. Rows of identical lamps and blank walls repeat into the distance. Mask grass under the lane mesh and vary the silhouettes and storefronts. `main/view/0151–0158`.

- **The king loses his grip** · Medium · observed<br>
  The charioteer talks facing forward while Ravana is slumped immediately to his right. His hands hover near the belt and rail and no reins are visible. Turn his eyes to Ravana for the reply, place the hands on the reins, and move the vertical poles clear of the actors. `main/view/0199–0203`.

- **Agastya’s appearance** · Medium · observed<br>
  The sage is squeezed between thick roots and a red and gold basin has grass sticking up through its contents. The same two-shot holds for almost the entire speech. Move him forward, clear the basin footprint and use a closer angle at the sun prayer. `main/view/0225–0231`.

- **Ravana’s bracelet** · Medium · observed<br>
  The close shot cuts off the crown and offering hand when Ravana says “Take this bracelet”. The next shot has already moved to the chariot inspection. Frame the bracelet and show the driver receiving it. `main/view/0218–0220`.

- **The racing team through Clear of the companies** · Medium · observed<br>
  The chariot runs repeat the same short street, three lane buttons, wheel ruts and red crosses. Long sections of the final duel feel like the same ride despite the change of objective. Use different landmarks and road shapes for the pursuit, storm and overtaking runs. Keep the riders visible by bringing lane prompts nearer the bottom edge. `main/view/0254–0265`, `0273–0284`.

- **Those who lay down their arms** · Medium · observed<br>
  Both formations use the same stocky spearman with identical armour, skin tone and trousers. Idle stance variation is limited, and the nearest row almost fully hides Rama at three metres. Vary faces, build and equipment, stagger the reactions, and keep a gap around the player. `main/view/0304–0306`.

- **Old awnings, the dyer and the blocked street** · Medium · observed<br>
  Her elbows are sharply kinked, her eyes sit in shadow and the blue-turbaned man is framed directly over her head. Loose foliage covers even the walking line across the stone pavement. Separate the two silhouettes, relax her arm pose and keep weeds along the edges. `main/view/0449–0454`.

- **The door is open** · Medium · check movement in real time<br>
  The prompt asks Hanuman to lift the beam with both families. The sampled start and end frames show the families standing away from the timber with mostly open hands. Show a shared grip and lift, and check the intervening movement in real time. `main/view/0452–0454`.

- **Grove revisited, Sita and Hanuman** · Medium · observed<br>
  Sita’s world-weary expression changes little from the question to relief and concern for the guards. The same close-up gives the tree trunk almost half the frame. Hold on her reaction to the news, animate her change of focus and bring Hanuman into one reverse angle. `main/view/0491–0504`.

- **Pushpaka, the line on the water** · Medium · observed<br>
  The aerial view sells the journey, but when Rama describes seeing the causeway to the mainland, the shot pushes into a blocky gate and loses most of the bridge. Stage the line over the wide view and add detail to the roofs, tree crowns and coastline on the approach. `main/view/0607, 0611–0612`.

- **A brother’s welcome, first standard** · Medium · observed<br>
  At the start of the sandals walk the post hides Bharata at screen centre and a yellow banner cuts across the target. Give the starting camera a clear path between the standards. `main/view/0709`.

- **Mothers, Kaikeyi’s blessing and Bharata’s reaction** · Medium · observed<br>
  Kaikeyi’s open palm hangs in front of Rama’s nose as he bows. Bharata’s shoulders pinch inward and the forearms flatten into a rigid triangle as he holds the same prayer pose through Sita’s lines and his answer. Check the contact from the side camera and relax his shoulders between beats. `main/view/0751–0752, 0759–0762`.

- **Abhisheka, opening the doors** · Medium · observed<br>
  The throne close-up makes Sita look considerably smaller and more brightly lit than Rama. Rama’s fingers are rigid and point down at his knees while the same hand pose persists into the last line. Balance the seated heights and face lighting, and animate a cue for the doors to open. `main/view/0780–0783`.

- **Matali calls for Brahma’s weapon** · Medium · observed<br>
  Matali’s opening stance with both arms held out looks almost identical to his pose delivering the decisive line 17.6 seconds later. A chariot upright also looks attached to the top of his crown. Give him a specific gesture toward the weapon and hold a close reaction from Rama. `main/motion/0084, 0106`, replay `weaponofbrahma.40`.

## Cleared after retesting

- **II · Nandigrama, Rama’s gift recheck** · Cleared · confirmed<br>
  Continue with a copy of the same save and press E for Follow trail. The ordinary 30 Hz travel code detoured past the rescued miller at (−20.14, 5.326), reached the herd and entered `pasture`. Only the automated tester’s direct movement failed. Update `tools/mithila/kosala/check.gd` to use Follow trail or `around_people` for a blocked waypoint. No campaign blocker here. Evidence `early/nandiRegular/review.log`.

- **Browser · Published archery and travel** · Cleared · confirmed<br>
  Bow practice awarded 30/30 in three shots. Escape, Resume, walking, sprinting, crossing the pontoon, click-to-move and E worked. One click shot the sluice release. The location advanced to objective 4/4 with the bridge and `2_gates` saved. See `main/published/bowhits.jpg`, `bridgehalt.jpg`, `released.jpg` and `aftergate.json`. This does not resolve the startup hang.

- **Browser · Published Continue** · Cleared · confirmed<br>
  After a page reload the menu offered Continue. Saved data matched the record after the sluice, including the 30/30 score and route. The restored objective was 4/4 at 91 m. Sprinting across the open causeway reduced that to 62 m. The longest observed main-thread task after reload was 1.96 s by the time movement resumed. `main/published/restored.json` and `across.jpg`.

- **Windows · Both Chapter I openings** · Cleared · confirmed<br>
  Copied the disposable browser checkpoint from the city into an isolated Windows game profile. Clicked Begin in Mithila and Begin with Tataka separately. Both asked for confirmation and Cancel kept the checkpoint. Continue returned to the city with all three hits, 30 points and the pontoon choice. The overwrite problem applies to the older public release in this test. `main/protect.log`.
