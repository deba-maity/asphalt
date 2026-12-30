# Ramayana · Gameplay and release

Working notes for the ten-chapter Godot campaign, updated 30 December 2026. The local preview is free.

## Order of work

The December 30 build uses the revised cast in the ten-chapter Windows campaign. Preserve saves, voice caches, the [original SS3 study and recovery archive](sita-ss3-workflow.md), and unrelated work. Keep test windows hidden. The published browser build is separate.

1. **Keep the campaign playable.** The free preview includes five difficulty settings, Hindi and English voices, timed subtitles and mouth animation, new introductions and distant 3D scenery. Human playtesting, a fluent Hindi review and checks on physical hardware are still open.
2. **Review the cast in motion.** Inspect the weakest frames in each encounter, including the transitions into and out of a pose. The targets are 9/10 for leads and 8/10 for supporting characters. Check faces, shoulder and waist proportions, wrists, grip, costume clearance and contact with the ground. Automated pose checks help find suspect frames. Visual approval still requires review. Compression and browser delivery follow the campaign work.
3. **Payment comes last, after the cast.** Defer all checkout, entitlement, pricing and billing work, including payment-specific tests. Keep the existing free preview unchanged. The [offer details](#access-and-prices) remain saved below.

### Rebuild the dialogue

The recorder reuses checked takes from `tools/cache/campaign-speech` and regenerates changed text. Keep the model and the cache. The authoring library holds 1,516 story lines, 54 field cues and 728 [conditional lines](../tools/mithila/event_lines.json) per language. These cover clues, alternate routes and different party members.

The [campaign exporter](../tools/mithila_project.ps1) keeps 37 of the 93 original procession lines in both languages. It leaves the other 56 in the authoring library. **Each build contains 2,242 campaign takes per language** across 1,460 story lines, 54 field cues and 728 conditional lines. The total includes mutually exclusive choices. The story edits on 26 December included 141 revised Hindi takes for kinship, forms of address, gender and meaning, including the anklet and Sita’s message from the grove.

Run these commands at the repository root after changing a script. Run the field commands when the opening action cues change. Legacy English story takes are kept as separate Ogg files. The rest travel in 13 indexed volumes.

```powershell
$env:PYTHONUTF8 = "1"
$env:RAMAYANA_VOICE_MODEL = (Resolve-Path "tools/cache/release25/kokoro.onnx").Path
$python = "tools/cache/ramayana-voiceenv/Scripts/python.exe"
& $python tools/mithila/record_campaign.py en
& $python tools/mithila/record_campaign.py hi
& $python tools/mithila/record_campaign.py en --field
& $python tools/mithila/record_campaign.py hi --field
& $python tools/mithila/record_campaign.py en --events
& $python tools/mithila/record_campaign.py hi --events
& $python tools/mithila/check_voice_packs.py
& $python tools/mithila/review_dialogue.py exports/Campaign-26-Dec/Listening.html
```

Open `exports/Campaign-26-Dec/Listening.html` locally to hear three lines per chapter from the exact speech files. The page works offline. Switching languages while a line plays starts that same line in the other language. Save notes before closing the tab. The JSON download identifies the chapter, language, speakers, lines and recording hashes. Rebuild the page after editing the script and refreshing both recordings and subtitles. Keep it outside the game package.

To check an exported copy, use the staged project that created it. The following command checks every audio file against the authoring library and compares the 583 speech resources in each of the three local packages against the staged files. Change both paths for a later build.

```powershell
& $python tools/mithila/check_voice_packs.py --stage tools/cache/work26/project --release exports/Campaign-26-Dec
```

### Campaign checks on 26 December

Two fresh automated Medium journeys went from Tataka through the coronation, one in each language. Each crossed 155 locations and 1,973 recorded phases. The Hindi run logged 1,323 distinct Hindi cues with no English playback detected. Another 419 conditional lines per language were added after those runs began. That includes alternate clues, directions, orders by different captains and both accounts of the cave. These are guided input runs that advance many conversations early. They do not establish performance quality or balance for a human player.

The first attempt stopped at Nikumbhila when Indrajit’s local function conflicted with a property of the base combat script. After the fix, the Chapter IX checkpoint continued through the end. Both fresh completion files passed the journey import check. It checked all 531 later-chapter replay entrances, launched five scenes and confirmed the completed save was unchanged. The import comparison uses the exact precision of Godot’s ConfigFile representation. All ten Hindi chapter checkpoints restored at the expected location and retained their language and difficulty. Peak Godot static memory was about 720 and 738 MiB in the headless runs. This excludes graphics memory and is not a device budget.

A separate Hindi replay from the Chapter IV save covered 114 locations and 1,432 phases. It identified 36 distinct pieces of dialogue without a matching cue. The final script includes all 36, plus alternate choices. After the updates, 18 scene launches covered nine areas in both languages, including the false trail, the correct footprint and three consecutive bridge lines. The recording check opened all 4,596 source takes and checked their length, signal and mouth data. Godot opened all 4,484 campaign takes from the staged game. These contain about 135 minutes of English and 176 minutes of Hindi.

After all 419 additional lines were included, another guided Medium journey in Hindi reached the coronation in 1,973 phases and 155 locations. It played 1,593 distinct Hindi cues. The instrumented run detected no English fallback or missing event or field lookup. Peak Godot static memory was about 746 MiB. All ten chapter saves resumed with the expected location, speech and difficulty in the updated game. The completed save passed the same 531 replay entry and five launch checks. A diagnostic observed a missed shadow during Jatayu’s scene. No progression failure followed. This full run preceded the 141 Hindi revisions and the export filter for retired lines. The final checks below cover the updated recordings.

### Local builds and limitations

The free Windows, Web and test-signed Android builds are in `exports/Campaign-26-Dec/`. The [test report](evidence/mithila/campaign-26.json) records their checksums, chapter checkpoints, sample timings and test limits. Nothing was pushed or deployed during this session. These builds contain the current campaign cast. The new Sita performance is a separate review project in `exports/Sita-Performance-26-Dec/`. The [workflow](sita-ss3-workflow.md) lists its original frames, spoken clips, offline review, standalone viewer and recovery archives. Keep the exports when moving to another computer. Git ignores these local outputs.

- Across all three exports the 13 voice packs, 24 JSON files containing indexes and dialogue data, and 546 individual English recordings matched the staged files byte for byte. The offline listening review decoded every clip in Edge, played three consecutive lines, switched a line between languages and saved separate notes. The checks covered seven viewport widths.
- The standalone Windows campaign reached the title in a hidden smoke test. The two full language runs and the additional Hindi audit used the staged game and automated input.
- In 1280 × 720 Chromium on loopback, a fresh Indian time zone selected Medium and Hindi. Tests changed both settings, checked the saved values and measured the opening voice through Web Audio. Nine sampled areas took about 4.3 to 18.9 seconds to enter in the last district run and drew about 30 frames per second for 2.5 seconds each. The opening itself can take longer. After the final dialogue changes, two more samples measured 30.1 and 30 frames per second for about 2.5 seconds each. The transitions took 20.1 seconds at the ford and 11.2 seconds at Chitrakuta. These local numbers exclude Internet delivery.
- Stream verification covered 2,932 files across 65 packs. A clean Godot project mounted the five groups containing speech and played a cue from each of the 13 indexed volumes. The local title assets totalled about 14.6 MB.
- The Android 14 emulator used ARM translation and muted audio. In the first run, touch input changed Medium and English to Very Easy and Hindi, opened Mithila, switched to Pro and English from Pause and resumed. A subsequent build reopened the saved journey after reaching the title in 10.44 seconds. The game showed loading progress before the 3D scene, kept Pause available and restored the walking controls and dialogue on reveal. The opening subtitle wrapped at the sentence break. The emulator logged a shader cache miss and recompiled it. The final test-signed ARM64 package installed successfully and reached the title in 9.41 seconds. Startup, heat, frame pacing and speech still need checks on a real phone.
- Shader compilation can dominate a first visit. A clean Chromium profile took about 94 seconds to reach the isolated court viewer. A repeat with the same profile took about 36 seconds. The current loading screen gives feedback while resources and characters are prepared. Fast first loads remain a performance target.

## What players can change

From **Settings and access**, open **Difficulty, speech and game access**. The choices apply across chapters and are saved on the device. A fresh profile and older saves without a difficulty value default to Medium. Pause to change it at any time, including in a fight. Story outcomes, required story beats and puzzles are independent of difficulty.

| Difficulty | Damage taken | Attack strength | Reaction time | Aim radius |
| --- | ---: | ---: | ---: | ---: |
| Very Easy | 0× | 3× | 1.90× | 2.50× |
| Easy | 0.55× | 1.50× | 1.32× | 1.45× |
| Medium | 1× | 1× | 1× | 1× |
| Hard | 1.50× | 0.80× | 0.87× | 0.88× |
| Pro | 2× | 0.60× | 0.73× | 0.72× |

These are the [shared tuning values](../ramayana/mithila/space/promise/challenge.gd). Each encounter uses the values appropriate to its mechanics. Named targets still need to be hit in order. Very Easy protects against health loss in tuned fights and adds aiming, defence or traversal help. Scripted setbacks, puzzles, movement and some timing inputs remain. In Pro, Kumbhakarna demands tighter dodges and accurate countershots. Ravana can interrupt an exchange and each hit removes less guard.

### Playtest before calling the balance finished

- Give a first-time player the controller on Very Easy. Record where they need instruction in Tataka’s clearing, Kumbhakarna’s hall and the last chariot duel. Check whether the temporary prompt and the pause menu’s **Adjust difficulty** shortcut help after three setbacks. They leave the selected level in the player’s hands.
- Have experienced players try Pro without coaching. Log successful dodges, reaction times, most frequent failures and attempts to win. A bot clearing a fight proves a route exists. It cannot measure whether the fight feels fair or reaches the requested Malenia level.
- Check intermediate modes, switching mid-fight, touch aiming, reduced motion and low frame rates. Review each custom encounter that bypasses shared combat logic.

## Speech, subtitles and introductions

The first launch uses Hindi for an Indian region or a recognised Indian time zone and English otherwise. This uses device settings. There is no GPS request or IP lookup. An explicit choice takes priority. A line already playing keeps its original voice until the next cue. Menus and subtitles remain English.

Story dialogue uses recorded audio, timed mouth shapes and a loudness envelope. Long subtitles break near phrases. A two-line subtitle uses the font width to keep the lines balanced, including large text on a phone. Speaker names appear inline, with a contrasting shadow for readability. Skip and Next recede during the opening film. Players can still pause, skip and replay. God of War Ragnarök also supports [skipping cinematics in New Game+](https://support.sms.playstation.com/hc/en-us/articles/14428174940557-Patch-Notes-v-04-00-New-Game).

The [recording tool](../tools/mithila/record_campaign.py) builds local Kokoro speech from the story, [draft Hindi script](../tools/mithila/hindi.json) and [field cues](../tools/mithila/field_lines.json). The Hindi draft began with a local IndicTrans2 translation. A Hindi speaker should review names, gender, formality, relationships, pronunciations and pauses before release. Synthetic performances still need direction and listening tests. A role assigned to a shared body is cleared when that encounter ends. The vanara mouth and the articulated beaks on Jatayu, Sampati and Garuda follow recorded sound. Check the actual performance in close-up. Offscreen voices and narration have no visible speaker.

- Ravana emerges in silhouette with a low drum, struck metal and changing light. Check that normal lighting returns both after skipping and after watching.
- Kumbhakarna’s breath stirs suspended lamps before the reveal. Check the scale against the guard, the sound on phone speakers and the camera after the fall.
- Tataka approaches through leaves and heavy footfalls before she enters the clearing. Indrajit appears through the broken chariot wheel. The volley lanes stay visible with sound off.
- Sita’s first courtyard shot holds a silent stitch for 4.4 seconds with the original garden music. The existing performer then looks up and begins her dialogue. Check normal play, Next, Skip, pause, replay, low frame rate and both languages. Keep the separate SS3 portrait work outside the campaign until approved.

## What makes the scenery look flat

The actors, nearby sets and cameras already use 3D. The new [terrain geometry](../ramayana/mithila/space/promise/foothills.gd) and [distant buildings](../ramayana/mithila/space/promise/skyline.gd) move in perspective with the camera. They cover the shared inland districts, shorelines and Lanka. The mountain route has a lower valley and the rooftops have a lower city. These meshes sit beyond the playable paths. Sky, fog, water shading and some set dressing still use textures.

The geometry test covered 142 mapped locations in the later books and 54 combinations of quality and landscape. The two layers peaked at 14,080 and 17,676 triangles. With all tested meshes cached, headless static memory was about 40.6 MiB. The road to Mithila has smoothed slopes and two batches of wind-driven trees and shrubs rooted on the bank. The nearest new foliage was over 32 m from the centre and the view toward the palace remained clear. Distinct architecture for each settlement, reflection checks and low-end device profiling remain environment art work.

Estimates assume one focused developer reusing this project’s assets. They overlap and depend on access to suitable environment art and target hardware.

| Delivered scope | Rough working time |
| --- | --- |
| One outdoor area, terrain, trees, lighting and performance review | 1–3 days |
| Replace major painted land horizons in recurring outdoor sets using shared terrain and modular buildings | 10–20 days |
| Distinct terrain and architecture across all ten chapters, with lighting, collision, streaming and mobile/browser testing | 6–12 weeks or longer |

Check parallax from two points along each route, reflections, fog, shadow distance, streaming seams, low-end frame time and peak memory. Keep the sky cheap. A bespoke AAA art pass needs a separate art budget.

## Where character designs live

Start with the [costume roster](../ramayana/mithila/space/company/roster.json) and [campaign model loader](../ramayana/mithila/space/company/library.gd). The [source models and fitting scripts](../exports/Cast-Refinement-28/Source/) generate 201 role and costume entries, plus 51 lighter crowd versions. One character can have several costumes. The [performance controller](../ramayana/mithila/space/company/perform.gd) and [motion transfer](../ramayana/mithila/space/company/motion.gd) connect the visible cast to the existing acting, combat and dialogue. Chapter scripts still direct blocking, prop contact and camera placement.

### Prepare and verify the Windows cast

Run `tools/play_ramayana.ps1 -PrepareOnly` from PowerShell at the repository root to prepare the same project used by the launcher. Python 3.11 or newer is required. The launcher creates a private environment and installs NumPy 2 if needed. The first build can take over an hour. The [generator](../tools/mithila/company/prepare.py) saves completed batches in `tools/cache/campaign-cast` and links their Godot scenes into `tools/cache/mithila-player/project`. Subsequent builds reuse valid scenes. Keep this cache local. The 201 full scenes used 6,181 MiB and the 51 crowd scenes used another 473 MiB on the development machine, about 6.5 GiB in total. Allow extra space for temporary files, Godot imports and the project itself.

Use [check_cast.gd](../tools/mithila/company/check_cast.gd) as a Godot headless script with the prepared project, `--fixed-fps 30` and a private test profile. Pass `--external-input --mithila-preview --label=cast-check` after Godot’s `--` separator. Use one mode per run.

- `--stances` checks the forest cast through stance changes, including relaxed and loaded wrists. It also tracks both hands through the speaking and listening gestures of Angada, Hanuman, Vali, Sugriva and Jambavan.
- `--strides` checks Sita’s hands and clothing through walk and run transitions.
- `--contacts` checks the lifted hands during the wedding, the farewell clasp, the shared grip on Agastya’s bow and sideways movement of the shaft against the hand.
- `--journey <completed-test-journey.json> --props` follows Lakshmana’s offering bowl and Indrajit’s sword through the end of each action. At 15 frames per second it checks how Indrajit changes bows and how Lakshmana switches from running to drawing on both approaches to the second spear attack.
- `--journey <completed-test-journey.json> --activities --frames=86` exercises campaign entrances and replay activities, then checks both the dyer and coppersmith branches in Lanka. Replace `--activities` with `--walk-ups` to focus on the approaches.

For a visual check, use the replay menu to watch Angada accept the mission at Suvela, confront Ravana in the hall and bring his report back to Rama. Check the idle hand as well as the gesturing hand. At the cave, try both approaches and check the reverse shot while Sita listens. At the crossing, double back on the stones and watch the companions pass one another. During Vibhishana’s welcome, wait at the choice and check that the bowl stays in Lakshmana’s hands. At the western gate, watch the hilt and canopy until the cut to Hanuman.

After changing an archer’s mesh or rig, run `python tools/mithila/company/calibrate.py` with NumPy 2. Review any differences before using `--write` to regenerate the finger poses. Inspect the draw, release and recovery in play as well.

### December 30 campaign checks

The Windows launcher prepared 201 full scenes and 51 crowd scenes from source. A separate build without the generated model cache reproduced the meshes, rigs, texture pixels and animation tracks. The regular campaign and two alternate rooftop encounters together exercised every roster entry.

Automated English and Hindi runs each reached the coronation through 155 locations and 1,974 phases. Those runs preceded the last shot corrections. A later Hindi run picked up incompatible versions of two bow scripts during a rebuild. With the prepared files held fixed, the saved game resumed at Indrajit’s duel and completed the remaining 37 locations. Keep long tests in separate project directories when editing performance scripts.

The focused checks passed 5,648 forest poses, 2,142 walking and running poses, 905 English contact frames, 772 Hindi contact frames and 392 prop frames. The hand checks compare bone positions and rotations. They cannot guarantee clearance between every fingertip and a garment, or a minimum artistic score.

For the next review, watch the wedding lift from the first touch through the turn towards the fire. Look for daylight between the palms and fingers passing through skin. At the Lanka gate, let Indrajit finish a draw before breaking his bow. Watch his hand while the next bow appears. Try both paths to intercept the second spear. Vibhishana should clear the aiming view as Lakshmana raises his bow.

## Access and prices

Open **Campaign access and prices**. Every build currently runs in free preview, including localhost. Both offers support selection, cancellation and test confirmation. No card details, receipts or real charges are involved. A test order grants no permanent rights.

| Planned release offer | Rule |
| --- | --- |
| Free trial | One journey through Kumbhakarna’s introduction in Chapter IX, ending as the campaign leaves `drumsbelow` for `stonepath` |
| ₹25 | One full playthrough, resumable until the final transition from `abhisheka` to credits |
| ₹200 | Permanent access with replays |

The [access controller](../ramayana/mithila/space/promise/game_access.gd) separates the preview, trial, active run and ownership from player saves. Production rules are testable in isolation. Uploading the game does **not** activate billing.

Before paid release, connect the appropriate platform checkout, account identity, verified purchase records and restoration. Keep the one-time trial and playthrough state on the service. Handle interrupted payment, refunds, reinstall, multiple devices, offline resumes and a lost connection at the trial boundary. Decide how a fresh start during an active run should work. Test direct chapter entry, replay, old saves and the journey map with each access tier. Keep localhost free.

## Verification

Use the repository’s staged Godot project and isolated test saves. The checks are under [tools/mithila](../tools/mithila/).

- `check_game_options.gd` covers settings, saved preferences, speech switching, terrain, damage and simulated access states.
- `borrowed/check_boss_modes.gd`, `check_giant.gd`, `check_arrow.gd` and `check_reveal.gd` cover the final defence, Kumbhakarna, the arrow release and Ravana’s reveal.
- `check_voice_packs.py` runs in the dialogue authoring environment. It checks the scripted recordings, durations and animation data. It cannot judge delivery or translation.
- `check_local_access.cjs` combines the Hindi opening with both offers. Run with `--gameplay-only --districts` to verify actual browser audio and sample the outdoor areas without checkout. Use `--gameplay-only` on `check_game_options.gd` too. `promise/test_stream.cjs` covers streamed loading and recovery.
- `check_pad_menu.gd` sends controller events through Godot’s input system. `borrowed/check_difficulty_help.gd` covers the optional prompt on desktop and simulated touch. `borrowed/check_siege_modes.gd` exercises three encounters on all five modes at 14 simulated frames per second.
- `check_opening_load.gd` checks loading progress, Pause and Resume, blocked early Next and the first 3D frame on four opening sets. `check_landscape.gd` covers slopes, road vegetation, bounds and parallax. Add `--approach` to the browser test to see the reverse angle and the river.
- `check_dub.gd` covers the opening and coronation. Add `--all-dialogue` to open each staged stream and check its duration, language and speaker. `borrowed/check_cast_voice.gd`, `check_vanara_speech.gd` and `check_bird_speech.gd` measure mouth motion and role assignment. `borrowed/check_event_voice.gd` checks dialogue in nine areas, the tracking clues after right and wrong choices and the timing of the bridge conversation.
- `borrowed/check_chapter_restore.gd` reloads real checkpoints. `borrowed/check_completed.gd` checks the completed save and replay entrances. Keep these test saves in an isolated profile.
- The automated boss checks completed all five modes. Ravana’s last defence needed 6, 6, 6, 8 and 10 successful shots respectively. Kumbhakarna’s planted ankle measured 2.045 m from the ground. Human difficulty, audibility, comfort and fairness still need playtesting.
- Before release, check a physical controller and an actual phone, including speech on a small speaker, sustained frame pacing, memory and thermal behaviour. Review Hindi delivery with a fluent speaker. The remaining commercial steps are in the pricing section and stay deferred until the cast review is complete.
