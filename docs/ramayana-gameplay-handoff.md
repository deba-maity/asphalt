# Playing Tataka’s forest

Choose **Begin with Tataka** on the campaign title. This starts a new Chapter I save. **Continue journey** or **Continue Mithila** resumes it. Chapters II and III keep their own saves. **Begin in Mithila** still opens on the old road. Choose **Skip to road** and confirm to leave the forest early.

1. Use WASD around the fig tree, or drag the lower-left stick. Hold and release Space or the mouse to sound the bow. On a phone, press the clearing and release. The birds lift and the first throw knocks down a sapling.
2. Press E or tap a flying stone to intercept it, R to dodge, or move behind the split tree on the right. The two trunks fall separately. Hit the bronze shoulder ring while Tataka is exposed. After a dodge or a block at long range, hold Space or the target for half a second before releasing. The **Draw** and **Loose** buttons also work.
3. Advance with Lakshmana. Intercept the stone aimed at him. In the dust, follow the footstep, ground rings and caption. Select the left, centre or right echo with 1, 2 or 3, then E. On touch, tap its button. The second exchange has two throws. Wait for the final charge marker to turn green.
4. Approach Vishvamitra. Press E to accept his teaching, E to invoke the arrow, and E again while it is airborne to recall it. Continue to the road. A missed recall is safe to repeat.

Right-drag to look and press V to face the threat. Esc opens the pause menu. A defeat restarts only the current exchange. The forest saves seven beats under `tataka`, then hands the checkpoint to `road`.

## Checks and next steps

On 21 December, the HD browser run at 1280 × 720 reached the road in 47 seconds of scripted play, with 18 captures and no retries. The final headless check also verifies that Lakshmana reaches Tataka on either bank during his counter. The touch route deliberately breaks both trunks, misreads an echo, misses a recall and loses the final exchange. Its local retry took 1.4 seconds. Human first-clear time remains unmeasured.

Run `./tools/mithila/tataka/check.ps1 -Suite` in PowerShell from the game directory. The script stages a headless copy and separate saves in `tools/cache/tataka`. It exercises guided shots, touch cover and dodge, misses, local retry, disk resumes, slow frames, skipping and the old route. Check each log for **PASS Tataka**.

After rebuilding the compact web export, repeat the keyboard route in headless Chromium with `node tools/mithila/promise/sample.cjs --compact --tataka --inspect-promise --quality=1 --size=1280x720 --label=tataka-repeat`. Inspect `exports/ramayana-evidence/tataka-repeat/forest.json`, `errors.json` and the images. The test passes after all seven stages and the first road checkpoint.

The browser fixture’s ordinary `window.ramayanaInputState` reports `scene`, `ready`, `leg`, `part` and seconds in `time`. After the opening throw, fire at `flight` around 0.2 s and at `exposed` after 0.4 s. During leg 3, the sign of `target[0]` gives the echo lane. Fire at `charge` after 1 s. Walk toward `target` in `lesson`. Recall at `outbound` around 0.6 s. The expected finish is `scene == "road"` with `film_ready` and checkpoint `road`.

The [gameplay review](ramayana-gameplay-review.md) predates playable Dandaka. This pass covers Tataka and the recall lesson. The new dialogue is captioned, with existing music, directional cues and effects. The six-day rite is still summarized. The next playable gap is the defence of Siddhashrama. Test encounter readability and first-clear time on a phone before making this the default. Then route Chapter I’s fresh start through `begin_with_tataka()`, retain the direct road replay, and update the road-first QA scripts to select it.
