# Playing Tataka’s forest

Choose **Begin with Tataka** on the campaign title. This starts a new Chapter I save. **Continue journey** or **Continue Mithila** resumes it. Each of the ten chapters keeps its own save. **Begin in Mithila** still opens on the old road. Choose **Skip to road** and confirm to leave the forest early.

1. Use WASD around the fig tree, or drag the lower-left stick. Hold and release Space or the mouse to sound the bow. On a phone, press the clearing and release. The birds lift and the first throw knocks down a sapling.
2. Press E or tap a flying stone to intercept it, R to dodge, or move behind the split tree on the right. The two trunks fall separately. Hit the bronze shoulder ring while Tataka is exposed. After a dodge or a block at long range, hold Space or the target for half a second before releasing. The **Draw** and **Loose** buttons also work.
3. Advance with Lakshmana. Intercept the stone aimed at him. In the dust, follow the footstep, ground rings and caption. Select the left, centre or right echo with 1, 2 or 3, then E. On touch, tap its button. The second exchange has two throws. Wait for the final charge marker to turn green.
4. Approach Vishvamitra. Press E to accept his teaching, E to invoke the arrow, and E again while it is airborne to recall it. Continue to the road. A missed recall is safe to repeat.

Right-drag to look and press V to face the threat. Esc opens the pause menu. A defeat restarts only the current exchange. The forest saves seven beats under `tataka`, then hands the checkpoint to `road`.

## Checks and next steps

On 21 December, the HD browser run at 1280 × 720 reached the road in 47 seconds of scripted play, with 18 captures and no retries. The final headless check also verifies that Lakshmana reaches Tataka on either bank during his counter. The touch route deliberately breaks both trunks, misreads an echo, misses a recall and loses the final exchange. Its local retry took 1.4 seconds. Human first-clear time remains unmeasured.

Run `./tools/mithila/tataka/check.ps1 -Suite` in PowerShell from the game directory. The script stages a headless copy and separate saves in `tools/cache/tataka`. It exercises guided shots, touch cover and dodge, misses, local retry, disk resumes, slow frames, skipping and the old route. Check each log for **PASS Tataka**.

For the compact campaign export, check the initial download and repeat visit with `node tools/mithila/promise/sample.cjs --campaign --compact --no-shots --normal --start=mithila --quality=0 --saver=1 --label=tataka-repeat`. The browser check writes `first-play.json` and `errors.json` under `tools/cache/dec24/tataka-repeat`. Use a fresh label for each run.

The browser fixture’s ordinary `window.ramayanaInputState` reports `scene`, `ready`, `leg`, `part` and seconds in `time`. After the opening throw, fire at `flight` around 0.2 s and at `exposed` after 0.4 s. During leg 3, the sign of `target[0]` gives the echo lane. Fire at `charge` after 1 s. Walk toward `target` in `lesson`. Recall at `outbound` around 0.6 s. The expected finish is `scene == "road"` with `film_ready` and checkpoint `road`.

## Campaign update, 24 December

The [gameplay review](ramayana-gameplay-review.md) predates the playable defence of Siddhashrama and the later chapters. The campaign now reaches the coronation in Chapter X. The Windows and Web campaign builds share the same gameplay scripts.

### Encounters to try

- **I** · In the two eight-volley Tataka challenges, use **Call for cover** or X to ask Lakshmana for a shot. Watch which brother the next stone is heading for. **Cover each other** requires each brother to save the other twice.
- **II** · On the ride back to Ayodhya, the dyer and miller will wait by the road. Give them room to cross or keep going. On a new visit to Chapter X, the homecoming remembers who crossed.
- **III** · In **Crossfire**, use a sidestep and a roll across four volleys. **Khara on foot** carries Rama’s health from the mace to the falling tree to the final charge. Break the mace in three shots, split the tree in two, then make room for Indra’s arrow.
- **IV** · If Sita identified the bowstring at the cave, **Listen** becomes available at the second cry. Wait for the ring to fill to help Lakshmana trace the echo. Calling back immediately also continues the story.
- **VIII–X** · Escort people past the timber carriers, take Angada through the palace, rescue fighters between Kumbhakarna’s blows, and fight from the bank and Matali’s chariot. Rama’s final release is under player control.

### Replaying an encounter

From the title, open **Journey map**, select a chapter and choose **View route**. Select a visited place, then **Revisit this place** to return to its entrance. If the place has recorded scenes or encounters, **Choose a moment** opens that list directly. For example, select Chapter IX and open the fifth place to replay Kumbhakarna’s awakening. The sixth place includes his arrival at the rampart.

The map in the pause menu only shows the route. Press B on a controller or Esc on a keyboard to return from the route to the map, then again to return to pause.

In Chapters IV–X the game records the entrance to each newly completed moment. Older saves retain their place. Only moments with recorded entrances can be replayed. **Next moment** uses the next available entrance from the same chapter. An alternate choice during a replay stays in that replay.

**Practice** counts attempts, clears and the current streak separately from the story. **Still to clear** filters out goals you have already beaten. **Next uncleared goal** goes to another unlocked challenge and skips the current one. Practice scores stay local when you transfer a journey. An older score shared by the two spear challenges remains in local storage. Each challenge now starts its own counter.

The focused checks in [check.ps1](../tools/mithila/borrowed/check.ps1) exercise encounters, retries, replay and save isolation. These checks use separate test profiles. They do not establish first-clear times, real phone performance or a continuous playthrough of the entire campaign.

- Use `-Case bookmarks,walking` to check the resume order, restart confirmation, all 155 location names and guided travel by key, touch button and gamepad.
- Build the compact campaign, then run `node tools/mithila/promise/sample.cjs --campaign --compact --normal --no-shots --touch --bookmark --label=resume-siege` for a browser resume into Chapter IX.
- Run `node tools/mithila/promise/sample.cjs --campaign --compact --normal --no-shots --quota --label=quota-recovery` to reject the first local storage write in an isolated browser tab. The test waits for Tataka’s save in IndexedDB, reloads, starts Chapter II and verifies that both chapters remain saved.

### Checking a completed journey

An accelerated headless run used the Windows campaign pack and a fresh test profile. It followed the chapter transitions from Tataka to the coronation in one process. The run reached all 155 locations, completed 143 guided walks and recorded 531 replay entrances across Chapters IV through X. It used scripted input and advanced some scenes early. Human play time remains unmeasured.

The final touch change gave the four ally commands at Indrajit's chariot priority over the movement stick. The browser test completed **At the wheels** with four taps. The Windows pack passed the same encounter with both thumbstick layouts. The Android 14 emulator resumed Chapter X after an update, accepted Draw and Release and returned to the title with the checkpoint intact. A physical phone still needs a separate check.

To verify an exported test save, use PowerShell from the game directory. Supply the path to the JSON file made by **Save transfers**.

```powershell
./tools/mithila/borrowed/check.ps1 -Case completed -CompletedJourney "C:\path\to\journey.json"
```

The check imports the file into an isolated profile and reads it back from disk. It checks the ending for every chapter, every location and each recorded entrance against the route tables. It then uses the map to launch Ravana's reveal, Kumbhakarna's awakening and arrival, the last arrow and the coronation. It checks that the journey remains unchanged after each replay and after reloading. Partial and older saves can still be played even when they lack the complete set of replay entrances.

### Browser downloads

The chapter chooser estimates the remaining compressed download for the engine and first area. **Cached** means the expected file keys were on this device when the page opened. The game checks each file again before use. Changing Data Saver recalculates the estimate. Disabling Keep downloads ignores the stored files.

On the forest approach, a network failure can interrupt the download of the ridge while the brothers are already walking. **Retry** keeps their position. **Back** leaves the area and returns to the menu. If files changed during an update, **Reload page** starts a fresh session from the saved checkpoint.

After a compact campaign build, run `node tools/mithila/promise/sample.cjs --campaign --compact --no-shots --touch --size=667x375 --recovery=resume --label=ridge-retry`. The test disconnects the next download three times, taps Retry and checks the player’s position and save. Use `--recovery=offline` to cancel the retry or `--recovery=changed` to test the page reload. All three tests use an isolated local server.

To check transfers in a fresh browser profile, put two different exported test journeys named `first.json` and `second.json` in `tools/cache/dec24/test-journeys/`. Use `node tools/mithila/promise/sample.cjs --campaign --compact --touch --size=740x360 --no-shots --transfers=test-journeys --label=browser-transfer`. This uses the file chooser, previews both saves before confirming, checks the downloaded data, rejects an incomplete file and restores the first journey.
