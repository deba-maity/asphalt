# Chapter I · The faces of Mithila

[Play in the browser](https://deba-maity.github.io/asphalt/ramayana/) · [Windows download](../exports/Mithila-Windows.zip) · [Controls and story](mithila-chapter-one.md)

This pass covers **The promise at Mithila**, from the brothers’ first exchange to the wedding. The art direction keeps the colours of the original painting. The characters are still stylized. The clearest progress is in how faces, hands and clothing move in close-ups and how the same people appear when control returns to the player.

**Quality assessment.** Chapter I still falls short of the naturalism of God of War. The faces retain a painted finish, the eyes and brows have a limited range of expression, and some secondary gestures repeat. Watch the two households in the background of the ceremony to see where the staging is still apparent. Work stayed in Chapter I.

## Watch the changes

[Open the video player](../exports/Mithila-Review.html) to switch between scenes and versions. To take everything offline, [download the full review](../exports/Mithila-Review.zip), extract it and open **Mithila-Review.html**. The separate Windows download contains the playable game.

| Review | What to watch |
| --- | --- |
| [Cast comparison](../exports/Mithila-Cast-Comparison.mp4) | Six side-by-side exchanges from the same chapter before and after the character work. Watch Lakshmana’s opening question, then the return to player control. |
| [Updated cast in motion](../exports/Mithila-Cast-in-Motion.mp4) | The same six encounters at full width, including the playable approaches to the musicians. |
| [Wedding comparison](../exports/Mithila-Wedding-Comparison.mp4) | Both versions of the whole ceremony, from the first wide shot to the final vow. |
| [Updated wedding](../exports/Mithila-Wedding.mp4) | The new ceremony at full width with its in-game sound. |
| [Picture gallery](../exports/Mithila-Before-and-After.html) | All 28 pairs are embedded in the file. Choose an image to enlarge it. Press B to switch versions, use the arrow keys to change scenes and Escape to close the enlarged view. |

The viewer can show the current line and speaker below the video. Turn on **Dialogue below video** if playback controls cover the in-game subtitles. The text comes from Chapter I’s script, timed to the updated performance.

The recordings use the game’s own camera, sound and animation. Each video runs at normal speed. The two cast reels have chapter markers. On a player that supports them, use the chapter menu to move between scenes. Side-by-side recordings start on a common spoken cue and use the updated game’s audio. Player movement and later cuts can differ slightly between the two runs. The pictures come from 1920 × 1080 browser captures with adaptive resolution. The gallery shows each internal render size.

### Two-hour progress checks

The local snapshots show the work at each two-hour mark. I [checked all six galleries offline](../exports/ramayana-evidence/cast-milestones.json), including 80 pairs across the six checkpoints. Scenes repeat so you can follow a particular character as the work progresses. They use the browser captures made at the time. Earlier snapshots may use a different camera, display setting or resolution from the final gallery.

[Hour 2](../exports/Mithila-hour-02.html) · [Hour 4](../exports/Mithila-hour-04.html) · [Hour 6](../exports/Mithila-hour-06.html) · [Hour 8](../exports/Mithila-hour-08.html) · [Hour 10](../exports/Mithila-hour-10.html) · [Hour 12](../exports/Mithila-hour-12.html)

## Where to look

| Character | Moment | Changes to watch for |
| --- | --- | --- |
| Ram | The opening turn, his walk at the ford and the vows | The new face has sculpted lids and lips, a softer jaw transition and more detailed skin. The topknot, loose curls, bead chains and drape respond to movement. His hands stay relaxed when he starts walking. |
| Lakshmana | The reply on the road and the journey through Mithila | A distinct face, red embroidered cloth, gathered waist and pleats separate him from Ram. He turns to his brother, asks questions and settles back into his walk. |
| Sita | The first exchange in Janaka’s court, then the fire | The court sari and bridal veil use different fabrics and support points. Look for the pause before her reply, her eyes closing with the words and her hand reaching out to Ram. |
| Vishvamitra | The road to Mithila | New hair, beard, face and drape accompany his walking rhythm. His supporting hand follows the staff. |
| Janaka and Dasharatha | The court, the evening street and the blessing | The kings have distinct portraits, crowns and embroidered mantles. Their hands move differently when welcoming their families. |
| Ketu and Malini | The call across the water and the procession | Each musician has a new face, costume, instrument and set of gestures. Follow the rhythm of Ketu’s hands and the way Malini listens before replying. |
| The two households | The ceremony | Seven guest designs with animated eyes, hands, head turns, fabric, jewellery and flowers fill the court and streets. |

The same character assets appear in playable sections and directed scenes. A character may change clothes for the wedding. Near the river, look for the roots along the bank, the layered foliage and the moving water. In the city, shadows fall on the patterned paving. Carved screens frame the court. At the wedding, the cords support 522 marigolds, and 240 falling petals follow separate paths around the couple.

## How the motion was checked

The browser draws facial expressions from a texture. Windows uses the original face meshes and their blend shapes. The first texture version lost some of the smaller movements around the eyes and lips. Scaling the offsets before storage and keeping a separate component along the resting tangent made the two representations agree more closely.

The measurement below compares **the same finished models** on the two rendering paths. The first and last error columns show the effect of the precision fix. These numbers measure geometry before lighting, screen scaling or camera motion. They do not measure the artistic quality of an expression.

| Character | Voiced cues | Speech samples at 60 Hz | Earlier peak difference | Final peak difference |
| --- | ---: | ---: | ---: | ---: |
| Ram | 31 | 5,912 | 0.093 mm | 0.015 mm |
| Lakshmana | 17 | 4,143 | 0.098 mm | 0.017 mm |
| Sita | 11 | 2,608 | 0.107 mm | 0.029 mm |
| Vishvamitra | 7 | 1,823 | 0.094 mm | 0.015 mm |
| Janaka | 9 | 2,680 | 0.091 mm | 0.016 mm |
| Dasharatha | 5 | 1,536 | 0.093 mm | 0.015 mm |
| Ketu | 9 | 2,259 | 0.093 mm | 0.016 mm |
| Malini | 17 | 4,057 | 0.090 mm | 0.029 mm |

The face test covered 25,018 speech samples and all 28 expressions in isolation for each actor. The lip test found each of the 223 expected closures at 20, 24, 30, 45, 60 and 90 frames per second. A geometry check can detect missed closures. It cannot judge the voice performance or whether a line feels natural.

I also tested how the cast enters and leaves a conversation. The test repeated complete and interrupted dialogue with recorded browser frame intervals, a deliberately uneven schedule and three constant rates. The transition now advances using the time since the last displayed pose. All 48 hand and eye tracks at steady 24, 30 and 60 FPS matched exactly across 123,152 samples. In the uneven stress test, the highest measured hand speed dropped from 8.31 to 4.85 m/s. The test runs the game’s actor code with scripted approaches and exits. The speeds describe this particular stress test.

[Earlier face data](../exports/ramayana-evidence/cast-face-prior.json) · [Final face data](../exports/ramayana-evidence/cast-face-check.json) · [Pose timing comparison](../exports/ramayana-evidence/cast-transition-report.json)


## Running the chapter

Extract [Mithila-Windows.zip](../exports/Mithila-Windows.zip) and run `Mithila.exe`, or [play Chapter I on GitHub Pages](https://deba-maity.github.io/asphalt/ramayana/). Start with Smooth at 30 FPS. In the browser, story content continues to download after the title screen. The initial title and engine files total 12.58 MB and the complete site totals 103.82 MB before HTTP headers. The Windows ZIP is 206.38 MB and works offline.

### Windows route checks

The following totals come from the game’s activity and dialogue clocks in the extracted Windows build. These were headless, accelerated tests using the same input schedule for both routes. The counters exclude idle and loading time. Durations are rounded independently to the nearest second.

| Route | Objectives | Encounters | Puzzles | Player activity | Directed scenes | Total counted |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Ferry and potters’ lane](../exports/ramayana-evidence/cast-final-west-result.json) | 42 | 30 | 28 | 37 min 11 s | 8 min 46 s | 45 min 56 s |
| [Shallows and weavers’ street](../exports/ramayana-evidence/cast-final-east-result.json) | 42 | 30 | 27 | 37 min 21 s | 8 min 41 s | 46 min 2 s |

The [slower input run](../exports/ramayana-evidence/cast-release-west-result.json) allowed more time for puzzle answers on the ferry route. Its activity and scene clocks totalled 47 min 58 s. These tests establish progression, route length and save flow. They do not measure Windows graphics performance or predict a first playthrough.


### Browser playthrough

A [scripted touch playthrough](../exports/ramayana-evidence/cast-east-result.json) took **56 min 7 s** of wall time through the shallows and weavers’ street. It reached the wedding after 42 objectives, 30 encounters and 27 puzzles. It also exercised the wedding replay and chapter restart. The runner used the browser’s touch controls, observed the game state and knew the puzzle solutions. A first-time player may take a different amount of time.

This was a local Chromium session on a laptop with a phone-sized landscape viewport and the Smooth setting at 30 FPS. The game used the revised cast and scenery. Later script changes adjusted pose transitions, when wedding assets load, where the music pointer appears and when the browser prepares the fountain. The figures here describe the long run before those changes.

| Measurement | Result |
| --- | ---: |
| Active frame intervals | 87,017 |
| Average during active scenes | 29.97 FPS |
| 95th percentile | 35.1 ms |
| 99th percentile | 37.1 ms |
| Frames over 100 ms | 4 |
| Longest interval, during the evening conversation | 868.1 ms |

The average excludes loading screens, startup and menus. The internal render size varied between 916 × 412 and 668 × 300 in the sampled frames. Other jobs were using this computer during the run. These results cannot establish performance on a physical phone or guarantee smooth playback. The closest observed spacing between Ram and Lakshmana was 0.695 m. This measures the distance between character origins, so clothing and hand contact still need visual review.


### From Janaka’s court to the evening streets

The game used to request 19 resources for the wedding during the court exchange. It now waits until they are needed. A [paired HD test](../exports/ramayana-evidence/cast-cut-summary.json) used the playable trial, all three spoken lines after it and the return to walking. Both runs used a 1440 × 810 browser window.

| During the court exchange | Before loading change | After |
| --- | ---: | ---: |
| Longest frame during the first line | 229.0 ms | 35.8 ms |
| Longest frame across all three lines | 229.0 ms | 50.6 ms |
| Average across the exchange | 29.27 FPS | 29.97 FPS |
| Loading time after the exchange | 8.32 s | 8.44 s |

Each column comes from one pass on this computer. The change addressed a hitch during speech. The player still sees a loading screen before the next district. [View the first playable moment in the evening street](../exports/ramayana-evidence/cast-cut-update/returned.jpg).


### Following the musicians

The music pointer now sits below the controls on the right. The [pipe](../exports/ramayana-evidence/cast-music-touch/reed-start.jpg) and [drum](../exports/ramayana-evidence/cast-music-touch/drum-start.jpg) prompts each follow the camera. In the touch layout, the gold pointer was within 0.51° of the route bearing in [six screenshots](../exports/ramayana-evidence/cast-music-touch/measured.json) taken before, during and after a turn. The [desktop check](../exports/ramayana-evidence/cast-music-hd/measured.json) recorded a maximum error of 0.198° at 1440 × 810.


### Loading directly into the evening

I started the game near **Two households** in a fresh browser three times, once per build, and played the conversation three times in each session. The browser recorded the time between frames and the number of graphics programs it had to prepare during the conversation. The test used the touch layout on Smooth, with adaptive resolution. No screenshots were taken during the measurements.

| Browser version | Programs prepared during speech | Frames above 100 ms | Longest frame |
| --- | ---: | ---: | ---: |
| Direct start without the earlier river scenes | 8 | 1 | 630.3 ms |
| Water prepared while loading | 2 | 1 | 204.7 ms |
| Water and stone prepared while loading | 0 | 0 | 52.1 ms |

The [three direct starts](../exports/ramayana-evidence/cast-dusk-summary.json) exposed a delay on the second line when the camera turned towards the fountain. In the earlier uninterrupted playthrough, the 868.1 ms pause was on the third line, with no new programs prepared. That separate pause did not recur in these trials. Its cause remains open.

The final browser package also played the exchange three times in a single HD session at 1440 × 810. The browser recorded 1,141 active frame intervals, a 29.14 FPS average and a 45.8 ms maximum. It prepared no further graphics programs during the exchange.

This final change applies only to WebGL during loading. The Windows build and recorded scenes use the same characters and choreography as before this change.


### Wedding performance

During a [separate HD playback test](../exports/ramayana-evidence/cast-final-ceremony/timing.json) with the recorder off, the ceremony reached its ending after all ten beats. The 1,637 measured active frame intervals averaged 29.45 FPS. The 95th percentile was 39.4 ms, and the longest frame was 56.5 ms. Adaptive resolution varied from 1440 × 810 to 1180 × 664. This test covers the ceremony on the development computer.

## Published build

The [live file checks](../exports/ramayana-evidence/cast-live.json) compared all 36 responses to the local browser package and found a match for each SHA-256 hash. The final build is [7391711 on GitHub Pages](https://github.com/deba-maity/asphalt/commit/739171173d930cebc502020759c3ebdc53d66ad0).

I used fresh browser profiles with the public URL and tested touch at 915 × 412 and keyboard and mouse at 1440 × 810. The test started the chapter, walked to Lakshmana at the ford, entered the conversation and saved at the next objective. After a page reload, Continue journey restored the same district, objective and position. [Before reload](../exports/ramayana-evidence/cast-online-final/first-step.jpg) · [After reload](../exports/ramayana-evidence/cast-online-final/after-reload.jpg) · [Desktop checkpoint](../exports/ramayana-evidence/cast-online-desktop/after-reload.jpg)

I also switched between portrait and landscape during the opening and while walking through the ford in a local 844 × 390 touch test. Both scenes paused when rotated. The game resumed after switching from Smooth to HD, with no active movement touch left behind. [Recovered view](../exports/ramayana-evidence/cast-rotate-final/recovered.jpg)


## Reviewing the files

I unpacked the [review ZIP](../exports/Mithila-Review.zip) into a clean folder and disabled network access in the test browser. The offline viewer passed [24 chapter selections and 60 dialogue checks](../exports/ramayana-evidence/cast-player.json) across the four videos. I also [switched versions during playback](../exports/ramayana-evidence/cast-review-orientation.json) after rotating a phone-sized view. The player kept the selected scene and displayed its matching line. The player and [gallery](../exports/Mithila-Before-and-After.html) were tested at widths from 320 to 1,440 pixels. Play Chapter I opens the public game and needs a network connection. The Windows executable runs offline.

| Recording | Duration | Picture size |
| --- | ---: | ---: |
| Updated cast | 1 min 56 s | 1280 × 720 |
| Cast side by side | 1 min 49 s | 1920 × 600 |
| Updated ceremony | 56 s | 1280 × 720 |
| Ceremony side by side | 56 s | 2560 × 800 |

The longest difference between the recorded start of corresponding spoken lines was 0.147 s for the [cast comparison](../exports/ramayana-evidence/cast-paired.json) and 0.099 s for the [wedding comparison](../exports/ramayana-evidence/cast-movie.json). The recording process can affect frame pacing. To judge performance on your device, run the game.

[Release and verification data](../exports/ramayana-evidence/cast-delivery.json) · [SHA-256 checksums](../exports/ramayana-evidence/cast-delivery.sha256)
