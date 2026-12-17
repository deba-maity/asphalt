# Chapter I · The people of Mithila

[Play Chapter I](https://deba-maity.github.io/asphalt/ramayana/) · [Controls](mithila-chapter-one.md)

The starting source for this session was `30e6ee3202028bd18cb41da0ec0be7f753ffd32f`. The starting Pages build was `739171173d930cebc502020759c3ebdc53d66ad0`. Work began December 16 at 9:16:59 pm New York time and had a six-hour limit. This pass covers the road to Mithila, the court and the wedding.

## What the text says

Hanuman describes Rama's broad shoulders, long arms, strong neck, well-covered collarbones and balanced limbs. He also says that Lakshmana resembles his brother. See [Hanuman’s account in Sundara Kanda 35](https://sanskritdocuments.org/sites/valmikiramayan/sundara/sarga35/sundara_35_prose.htm). [Bala Kanda 50](https://valmiki-ramayana.vidhyamitra.com/1/50/) describes how the two young archers look to Janaka.

Sita describes the shape of her brows, her fine dark hair and the proportions of her limbs in [Yuddha Kanda 48](https://sanskritdocuments.org/sites/valmikiramayan/yuddha/sarga48/yuddha_48_prose.htm). [Aranya Kanda 52.19](https://heritage.iitk.ac.in/VRAM/3.52.19) also describes her forehead.

These descriptions guide the silhouettes. The measurements, facial contours, colours, jewellery, expressions and relative amount of muscle are artistic decisions for this game.

## Rama

The painted profile guided the forehead, broad sweep of the hair, the turn of the nose, the curl alongside the ear and the heavier lower part of the gold hoops. The chin now turns gradually into the cheek. A strip of skin around the base of the neck links the moving portrait to the torso. The eyelash fan closes with the upper lid, and individual eyebrow hairs follow the changing surface of the forehead.

The new body carries more weight through the upper back, ribs, shoulders, forearms and calves. Rama's upper arm went from 29.6 to 41.1 cm and the chest section from 82.3 to 103.3 cm on the digital model. The changes taper into the wrist and heel so the original hand and foot contacts remain usable. The quiver and its arrows move as one piece, connected to the shoulder sling at both ends.

Six gestures were adjusted for the new build. Watch the thumbs at the greeting, the knee and lower silk as the bow comes up, the drawing elbow at release, and the free hand over the wedding flowers. Rama stands slightly farther around the circle. His path keeps the same radius around the fire and his forearm reaches farther to meet Sita.

Each of the 31 recorded lines has its own timing for the brows and mouth corners. In the drum exchange he briefly closes his eyes to listen. The question about the bow, his reply to his father and his vow to Sita each have a different expression.

## Lakshmana

His build follows the family resemblance in Hanuman’s description. He has a lighter rib cage than Rama with a developed drawing forearm and rounded shoulders. His upper arm went from 28.0 to 37.6 cm and the chest section from 77.6 to 96.0 cm. The neck, cheeks and lower face are fuller. The original level brow, triple line, red mark and hairstyle still distinguish him from Rama. Short hairs follow the edge of each brother’s own swept hair, including where it meets the curls at the temple.

The arm bands follow the new muscle contours. The gold bevels take their light from the same side as the arms. The beads and quiver were fitted on the moving body. The resting fingers steer past the tied silk while he listens and when he comes out of a bow. His scenes at the stepping stones, channels, drums, pools, embroidered sun and returning riders use closer views. Watch his face when he speaks about his father.

## Checks on the brothers

The geometry tests use the animated bone matrices from Godot. They check the signed area of every skin triangle against its moving normals. After the last thumb, breathing and procession changes, the full surfaces were checked again. The final set covers 107,986 poses for Rama and 65,521 for Lakshmana at 20, 24, 30, 45, 60, 90 and 120 Hz. No reversed skin triangles remained in that set. This test cannot detect all possible intersections between different surfaces.

A separate hand test found no collisions between Lakshmana's two hands, or between his thumbs and palms, in 1,908 samples of the greeting. In the close part of the gesture the nearest vertices were a median 1 mm apart. The moving lower hoops cleared his cheeks in 16,381 samples. The sweep over the bow is slightly wider to clear Rama’s outer beads. A continuous test initially missed an overlap at the latch because the necklace kept swinging after the wrist stopped. I added the pause, a partial second pull, release and full draw to the movement tests. The last seven-rate pass found no crossings of the hands against each other, the tested clothing, torso or beads in 3,291 lift and return poses and 3,264 samples of the interrupted draw. The revised motion also passed the skin checks on 7,644 court poses and the 3,264 poses from the interrupted draw.

Across six speech rates from 20 through 90 Hz, the 31 lines for Rama and 17 for Lakshmana passed the recorded lip closure and interruption checks. At 60 Hz the largest difference between the browser and desktop expression geometry was 0.016 mm for Rama and 0.021 mm for Lakshmana. Both pairs of eyes closed over the corneas. The comparison measures vertex animation. Screen appearance and device performance require separate tests.

## Sita

Sita has a fuller, rounded cheek below the outer corner of each eye, a softer line under the jaw, distinct arched brows and a small lift at the corners of the mouth. A shared strip around the neck connects the face to both costumes. The combed hair has 258 short strands along the part and hairline, with a few loose curls in front of the ears. Both earring pivots moved with the lobes. Light and shade were recalculated on the face, arms, hands and feet.

The silhouette widens across the upper back and the rib cage. The upper arm section on the model measures 30.4 cm, up from 22.3 cm. The wrist measures 14.1 cm, up from 11.2 cm. The shoulder cap, fitted sleeves, cuffs and brocade all follow the new outline. Below the skirt the ankle and foot carry the change. The toes follow the ball of the correct foot through the return turn.

The gold wire follows the skin beneath it between the settings. At the handoff her free hand rests over the flowers. Her right index leads, then the other fingers settle over Rama's palm. The motion is fitted to the other actor in the recorded performance and stored in the animation library. The player's browser needs no additional hand collision solver.

## From the hall to the sacred fire

The camera moves closer as Sita turns her attention to the bow in court. Rama asks Janaka for permission in a closer reverse angle. The first part of Sita's vow keeps both people in frame. The camera comes closer for the second half and follows their joined hands when she asks Rama to remember the moment. These shots use the live characters and the existing controls for skipping and camera movement.

The turn at the end of the circle now begins with a shorter last step. Sita's left heel lands where it will support the turn. Rama's stride uses the knees to soften his change of support as he matches her pace. The ordinary road gait retains its earlier timing. The waiting poses use a smooth segment across the join between the first and final breath.

At 60 Hz, the highest vertical speed of Rama's eyes during the procession dropped from 1.09 to 0.36 m/s. Sita's peak sliding speed fell from 1.09 to 0.39 m/s. The slide measure uses the slowest heel or toe within 12 mm of the floor on two consecutive frames. Some sliding remains during pivots. These velocities are movement measurements in the scene and say nothing about how fast a device draws frames.

The final motion tests for Sita cover 34,820 poses, including both costumes, turns, procession, speech, interrupted speech and the handoff. The 9,132 wedding poses were checked again after fitting the fingers. Neither the exposed skin nor the blouse showed an inverted triangle in the sample. In 2,433 paired poses the largest overlap measured from Rama's hand vertices to Sita's hand surface during the hold was 0.11 mm. This directional measurement is an approximation.

All 11 recorded lines passed the closure and interruption checks across the six speech rates. The maximum measured difference in face positions between the browser and desktop expression paths was 0.030 mm at 60 Hz. Both eyes closed in each of five sampled gaze directions.

## In the court and on the road

[Vishvamitra's history as a king](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga51/bala_51_prose.htm) and [his life of austerity](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga65/bala_65_prose.htm) guided his bearing. He has defined shoulders and a lean waist. His free arm swings clear of the ochre fold while his other hand plants the staff.

[Dasharatha's prowess as a chariot warrior](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga6/bala_6_prose.htm) suggested a heavy chest and upper arm. The elbows open around the new rib cage as he joins his hands. [Janaka tells the story of the bow and ploughing the field](https://sanskritdocuments.org/sites/valmikiramayan/baala/sarga66/bala_66_prose.htm). I gave him a sturdy mature build. Ketu and Malini were designed around the work they do in this game's procession. The proportions for all five are artistic choices.

| Character | Upper arm before and after (cm) | Forearm before and after (cm) |
| --- | --- | --- |
| Vishvamitra | 26.0 → 34.5 | 19.7 → 26.3 |
| Janaka | 29.6 → 37.6 | 22.1 → 29.2 |
| Dasharatha | 29.6 → 40.6 | 22.1 → 30.0 |
| Ketu | 29.4 → 38.0 | 23.2 → 32.6 |
| Malini | 22.3 → 29.7 | 19.1 → 24.9 |

The sections cross the unposed mesh 40 cm and 57 cm from its centreline. Each face has its own cheek, chin and jaw contour. The eye closure was fitted for each performer. Across 47 lines the recorded closures and interruptions passed at six rates. The largest difference between the desktop and web expressions measured 0.030 mm at 60 Hz. At full blink neither eye showed through the lids in the five sampled directions for each actor.

A check at 24, 30, 60 and 90 Hz found no reversed skin triangles in 17,729 samples for Vishvamitra, 26,852 for Janaka, 14,749 for Dasharatha, 24,628 for Ketu and 38,230 for Malini. Tests include interrupted dialogue. The drum strap follows five moving guides. In 2,737 sampled poses the strap cleared the body, cloth and beads. Malini's fitted sleeves and cuffs follow her new arms as she signals the musicians.

Seven guest models received separate adjustments at both detail levels. Checks of 113 poses per guest and detail level found no hand crossings against the head, clothing, torso or opposite hand. The tests measure sampled triangles. Small overlaps are still possible in other poses.

## On the river

At the gardeners’ sluice the braced timber stand, stone bath and axle are fixed. The twelve scoops and twin rows of spokes turn after the player opens the sluice. The lowest point of the wheel is about 71 mm above the base. The water sits at 128 mm. The offline check samples a full revolution in one-degree steps.

The ground slopes into six irregular banks. As the middle channel falls, the exposed rocks and soil show the wet edge. Lotuses follow the height of the water and the tips of the reeds move in the same gusts as the trees. The water uses a distorted sample of the bank’s shade map to suggest the grove on the opposite shore. The reflection is approximate. The deck, stones and causeway receive the existing moving shadows in HD and Ultra HD.

The detailed fig and mango each have 1,824 bark triangles and 504 leaf triangles. At a distance the trunk and branches use 426 triangles with the same canopy. Both detail levels share a baked estimate of how much sky reaches each part of the canopy. The gameplay paths, the positions of the crossing stones and the goal markers are unchanged.

## The palace gardens and the procession

The potter’s stall carries glazed bowls and handled vessels. The weaver’s stall has folded silks under a new canopy. Brass bells, draped marigold strands, individual leaves and wrapped columns frame the trip to the wedding. Close and distant versions of the stalls and arches share their placement. The palace basin has curved lotus petals and floating leaves, with reflections animated separately from the flowing water at the ford.

The oil lamps in the gardens and on the wedding road use two instanced meshes for the flames and their soft halos. The light on the pavement follows the same lamp state, including after a reload. Run `tools/mithila/promise/test_lanterns.gd` in the staged project. The 1,177 checks cover two districts, four observer positions, the lighting sequence at 20, 30, 60 and 90 Hz and skips at five different times. In Ultra HD, dialogue uses the speaker’s eye height for focus. The opening shot transfers focus to Lakshmana and the player gets a clear view when movement resumes.

The web captures at 1600 × 900 are development measurements on a single machine. They do not establish a guaranteed frame rate on other devices.

## The wedding pavilion

A carved border follows each step of the hearth, with 32 additional flowers on the ledges. The 52 oil lamps stand at three different heights on the marble and two inlays. The pools of light split at the seams of the inlays so the shadows stay in contact. One group now draws all 21 ascending sparks.

The Smooth preset uses a smaller mesh for each lamp and blossom. The number of triangles for the combined decorations drops from 91,064 to 29,096. These figures exclude the characters and the rest of the scenery. Switching between Smooth, HD and Ultra HD leaves the actors, poses and timing unchanged.

`tools/mithila/promise/test_pavilion.gd` checked eight quality changes, the feet of all 52 lamps, clearances and all 292 triangles used for shadows and reflected light. The closest rim clearance was 17.7 mm. `tools/mithila/cast/showers.gd` and `petal_check.py` checked 240 petal trajectories at 24, 30, 60 and 120 Hz. No sampled flight crossed the canopy roof, the hearth or the exclusion areas around the actors.

At a 915 × 412 touch viewport on this computer, seven sampled ceremony shots ran at 29.68 fps over 621 measured frames with the 30 fps cap. The slowest frame took 51 ms. The 1920 × 1080 Ultra HD viewport averaged 25.86 fps in an extended ceremony capture with adaptive internal resolution. These browser tests use different selections of shots. A physical phone may run differently.

## Jaw and cheek movement

The face checks follow 13 pairs of points down the sides of each face. A horizontal slice through the model finds each pair, taking only the portion in front of the plane at Z = 50 mm. The points stay attached to the same triangles as the jaw moves. At a height of 15 mm in local head coordinates, Rama’s jaw narrows from 118 to 106 mm, and Lakshmana’s from 116 to 99 mm. At 60 mm, both brothers keep approximately the same cheek width. Sita’s jaw narrows from 87 to 85 mm and her cheek section fills out from 119 to 122 mm.

The imported neutral head and all 28 expression shapes matched the source at every vertex used by the mesh. Across 25,018 recorded speech poses at 60 Hz for the eight speaking roles, the adjacent points stayed in order with at least 4.79 mm of the initial 5 mm vertical separation. The check measures local distortion. View the portrait pairs and the performances to judge the shape in perspective.

Run `tools/mithila/figure/jawline.py` with one or more folders in the figure cache containing the matching data from `compare_faces.gd` and `verify_speech.gd`. Each role should be present in just one folder.

## Motion under load

I followed two narrow rings of skin on each arm through the animated poses. Each ring starts where the resting model intersects a plane 400 or 570 mm from the centre of the body. The intersections stay attached to the same triangle edges through the recorded bone matrices. This tests whether the fuller arms stay full as the elbows bend.

The 333,779 pose samples include takes for all eight main and supporting performers, two costumes for Sita and a separate retry test for the bow. Across the four rings, the smallest circumference was 94.35% of its resting value and the largest was 101.84%. The lowest value for Rama was 94.86%, for Lakshmana 94.47% and for Sita 97.27%. These checks cover the sampled cross sections only.

`tools/mithila/figure/arm_circuits.py` also records the projected area of each ring. The projection varies when a ring bends out of plane. The measurements describe the digital models and have no historical significance.

## Comparing the two builds

Open `exports/Mithila-Character-Review.html` locally. Use the group buttons or arrow keys to move between comparisons. Use the slider to reveal either side of the frame, or open a single image to zoom and save it. The gallery includes 21 pairs of fixed poses from Godot and 46 pairs of in-game captures. The original build appears on the left. Gameplay images use a 1920 × 1080 viewport. The internal rendering resolution can change with load. The two builds can be a few frames apart within a gesture.

The three portrait sheets in `exports/ramayana-evidence/mithila-portraits` show the fixed poses above their in-game scenes. The scenery sheet includes the river, market, pool, wedding road and pavilion. The final 46 in-game images were captured again from the published package in the `figure-last-pass` test. After collecting both sets of captures, run `tools/mithila/figure/gallery.cjs` and `sheets.cjs` with Node to regenerate the review. The offline test in `review_check.cjs` decoded all 134 images and checked the four viewing modes at six sizes from 320 × 640 to 1440 × 900.

## Testing the release

Source for the playable build is `46bec132e175c540e751300eb4a237951207505e`. The Pages release is `cb96406c40b76eb34f1fd55021e047c9ec8ded2c`. All 37 live files matched the checked package by byte count and SHA-256, including 851 packed resources. In fresh browser profiles, both the touch test at 915 × 412 and the keyboard test at 1600 × 900 entered the first conversation at the ford. Both reloaded the public page and continued at the saved area, objective and coordinates. A transient HTTP 503 occurred during the touch test. The game retrieved the pack on retry. A separate local test deliberately interrupted two downloads of the same road pack and verified that both gameplay and the subsequent reload worked.

The Windows archive contains the executable and a controls file. Its SHA-256 is `0e09883b6f123433c116ca421dddd5f26c89cbfd111e4e1f39873afd38530f67`. Extraction and byte comparisons passed. Tests launched the extracted executable in headless mode. Both route choices reached Chapter I’s ending with 42 objectives and 30 encounters, with 28 puzzles on the western route and 27 on the eastern route. The final route tests kept the dialogue and films, with a simulation step of 1/60 second in the west and 1/20 second in the east. The recorded times reflect simulated game time. These checks do not measure graphics performance in the native window.

Separate browser tests covered walking, running, turning the camera and advancing a line in the opening conversation. The touch tests turned the viewport during the opening and at the ford, checked pause and resume, opened the map and changed the picture quality. These use browser emulation on the development machine.

### The lighting sequence

An editor run of the first release stalled after the final lamp puzzle. The code that moves the camera still referred to individual lamps after the district switched to instanced meshes. The packaged game got past that point, which is why a test of progression alone missed the error. The corrected sequence uses the district’s lamp positions and one clock for the flames, halos and pools of light. The final lamp reaches full brightness by 4.59 seconds. The camera returns to play at 4.87 seconds. Skipping the shot immediately restores the complete row pattern.

The focused browser test starts before the conversation at “A thousand flames”, solves the puzzle through touch controls and observes the transfer back to the road. The observer measured 4.72 seconds from first detecting the shot to seeing the walking controls again in the initial fix and 4.79 seconds in the final release. The observer samples at intervals, so it can miss the first few frames of the shot. Run `tools/mithila/promise/sample.cjs` with `--compact --inspect-promise --walkthrough --from=vigil-9 --distance=6 --touch --probe --east --check-replay --check-street` against the local package. The inspection flag chooses the starting area and cannot be used on the public site through this test.

### Repeated visits to the pavilion

The first headless test retained every frame time from six runs. Peak process memory increased each time. To isolate the cost of the measurements, `tools/mithila/figure/replay_memory.gd` runs the staged project five times and releases prior timing samples. The observer logged the same shot at 4.05 seconds into the ceremony, with a fixed 20 Hz simulation step. Godot reported 150 nodes, 597 resources and no orphan nodes each time. Its static memory varied between 370.15 and 370.47 MiB before the test records were cleared. Removing the records released 4.8 to 5.8 MiB per pass. The first four passes cleared their measurements. The fifth closed normally.

This is an editor diagnostic. The dummy texture driver logged initialization errors during the repeated headless run. Neither the release executable’s route tests nor the touch browser tests reported these errors. Process memory and engine allocation statistics measure different things. This check cannot rule out a memory leak on other configurations.

### Touch playthrough

The full browser run used a 915 × 412 touch viewport and Smooth graphics. From the title to the ending it took 56 minutes 28 seconds, including 44 minutes 46 seconds of game activity and 8 minutes 39 seconds of directed scenes. The rest includes loads, transitions and waits in the automated test. The route included all 42 objectives, 30 encounters, 27 puzzles and the draw and release of Shiva’s bow. The test replayed the wedding, reloaded the page and restarted the chapter.

That run began on the first release. The 87,100 measured active frame intervals averaged 29.97 fps. The 95th percentile was 35.7 ms. Two intervals exceeded 100 ms, with the longest at 852.8 ms near the ford. The GPU trace showed shader compilation during that interval. The last four objectives, ceremony and replay were also tested on the corrected lighting build. That test averaged 29.58 fps over 8,200 active frames, with two pauses over 100 ms near the first flower urn. Other tests were active on the computer during portions of these runs.

### Preparing the river plants and flowers

The browser can pause the first time a new shader is needed. The final build draws a sample of the river vegetation, urn and petal on the hidden layer before the walk starts. This requests the same programs and materials the player will see. The extra samples disappear before the first playable frame. There is no change to the controls, art assets or path through the district.

For a comparison under the same conditions I repeated the opening in two fresh browser profiles. Each ran at 915 × 412 with Smooth graphics, touch input and the same 30 fps limit. Each entered the ford at about 42 seconds on the test clock. The earlier version compiled six plant programs during the walk and had a 361.7 ms frame. The final version compiled them while loading and its longest frame at the ford was 36.8 ms. A separate run measured 36.2 ms. These short runs cover the opening conversation and the first objective at the ford.

Starting at the final lamp puzzle, the revised build recorded 8,312 active frame intervals through the wedding, with an average of 30.00 fps and a longest frame of 55.2 ms. The trace showed the urn and petal programs during loading. The earlier full chapter test and the focused follow-up tests are separate measurements. No complete frame-rate guarantee is possible from these samples.

### Remaining pause on a direct start in the gardens

In a new browser profile, a direct start at the palace pools can stall during the conversation immediately after the first banner activity. At 1280 × 720 with touch input I measured a peak interval of 821.1 ms in HD and 803.4 ms in Smooth. Six program variants compiled at that transition. Both tests continued to the gardeners’ wheels. In the earlier continuous playthrough the browser had prepared these programs along the road, and the worst interval in the garden was 83.7 ms. The direct-start test uses the inspection fixture to enter the court. It does not prove that every saved game will show the pause.

For the cold test, use `tools/mithila/promise/sample.cjs` with `--compact --inspect-promise --walkthrough --from=court-0 --distance=10 --probe --touch --size=1280x720 --quality=1 --speed=run --stop=court-3`. Use `--quality=0` and `--stop=court-2` for the shorter Smooth run.

## Performances

`exports/Mithila-Performances.mp4` shows seven pairs of real-time takes, 2 minutes 36 seconds in total. The left side uses the starting Pages snapshot. The right side uses the revised game, with its own dialogue and sound. Recording preceded the last change to shader preparation. All the still pairs use the final character models and the in-game stills use the final release. The source recordings are 1280 × 720 browser captures in HD mode. The starting location for each take is selected in the test harness. Walking, talking and drawing the bow use the game’s ordinary controls. The two performances are aligned to the first spoken or action cue and play at their original speed. Later cues differ by up to 106 ms.

| Start | What to look for |
| --- | --- |
| 0:00 | The brothers talk on the road, then Rama walks forward |
| 0:25 | Ketu’s arms and the strap over his shoulder |
| 0:43 | Malini’s wrist and expression as she answers |
| 0:56 | Sita and Janaka at court |
| 1:15 | Rama releases the bowstring and takes hold again |
| 1:26 | Dasharatha speaks on the wedding road |
| 1:41 | The complete ceremony, including the turn and hand contact |

`tools/mithila/cast/paired_reel.py --figures` assembles the captures and checks the decoded movie. The video contains both game canvases in full below the headings. The hands were tracked by the chapter’s own markers. For the raw wedding takes, the closest distance between marker origins was 62.9 mm before and 62.6 mm after. These are not measurements between skin surfaces.
