# Vanara studio review, 29 December

The models and captures here belong to the isolated review studio. The three scores refer to the portrait, three-quarter and full-body angles in that order. Main characters need 9.5 in every view and supporting characters need 9. The owner decides whether to integrate them.

## Hanuman

The clavicles and chest turn together and the deltoids taper into the upper arms. His free fingers open independently and settle on the two strings of beads. Both ruby studs sit in the lobes, the hoops swing independently, and tapered hairs follow the cheek into the mane.

The 14:04 IST review held the earlier model at **9.35, 9.4 and 9.4** for the ears, cheek, bent elbow and free thumb. Independent review at 15:18 IST gave **9.42, 9.5 and 9.4**. That checkpoint remained open for the bright sliver below the ear, the ends of the hair, shoulder beads and ankle profile.

For this revision I traced the exposed patch below the ear to the jaw between the cheek and sideburn. A separate layer of short hairs covers it. The lower locks now sweep behind the necklace. I fitted the seeds to the moving silk and clavicle, shaped the ankle bones and tendon, and pressed the heel and medial arch into the stance.

Independent review at 15:47 IST held the next revision at **9.48, 9.5 and 9.36** for the upper lash, short gripping thumb and a step at the inner wrist in the full view. I turned the upper eyelid into shadow, rounded the thumb pads and the free wrist, and posed the gripping thumb closer to the index finger. I checked the two hands in their saved angles, four separate wrist angles, three close views of the grip and two of the pledge.

I approve this studio revision at **9.5, 9.55 and 9.5**. I reviewed the three saved views in Godot at 2560 by 1440, nine movement frames and both sides of the face. I also inspected separate foot, hand, elbow, back and blink views during refinement. A fine line remains where the bent arm compresses and a narrow highlight catches the ear from the side. The second angle is the strongest.

- At 2.517 seconds the shoulder and waist measured 634.2 mm and 362.6 mm in the chest frame, or 1.75 to 1. Wrist deflection was 3.4 degrees on the right and 16.1 degrees on the left.
- At 81 samples over 5.2 seconds I found no arm, finger or foot triangles opposing the weighted normals. The skin loop closed within 0.001 mm. Both heels and balls reached within 0.1 mm of the floor. Every toe reached within 0.91 mm after the root transform. The marble in view 3 sits 12 mm higher to match the loaded sole.
- The earlier 18 mm measurement was the radius of the bare shaft. The outer leather reaches roughly 24.7 mm. I fitted each finger pad against the two spiral surfaces. Six sampled phases put the palm and all five digits 0.09 to 0.14 mm into the leather along the radial axis. The free fingertips reached within 0.81 mm of the ornaments at 2.517 seconds with a minimum sampled gap of 0.36 mm. The bracer and upper arm band stayed at least 4.34 mm apart in the sampled vertex check.
- The stud centres are within 1.42 mm of the ear surface. Over six phases the fitted shoulder beads averaged 0.37 to 0.46 mm clear of skin or silk per strand, ranging from 0.27 mm compression to 1.77 mm clearance. Sampling cannot rule out all intersections between vertices and frames.
- The stole and trim use 81 keys with maximum displacement of 45 mm and maximum sampled local stretch of 2.1%. The GLB passed Khronos validation with zero errors and zero warnings.

Repeat the studio checks with `Source/posecheck.py Hanuman 0 1.1 2.517 4.81` and `Source/vanara_check.py Hanuman --samples 81`.

## Vali, Sugriva and Angada

Vali wears a raised solar diadem, Sugriva an open lotus crown and Angada a slim circlet under his topknot. The hoops hang from fixed studs at the lobes and swing with a delay when each head turns. Fine cheek hairs follow the muzzle. Each warrior has his own shoulder and flank shape, chest and forearm weight distribution, gesture, blink and tail arc. Vali rotates the grip as he lowers the mace. Sugriva opens his palm in appeal and Angada raises a warning hand.

I inspected the nine saved angles in Godot at 2176 by 1224, nine movement frames each and extra front, side, rear, hand, foot and blink views during refinement. The earlier versions needed another pass on the loose fingers, thumb roots, hair, necklaces and stance. The revised shoulders support the beads, the heel pad and ankle bones follow the stance, Sugriva's second palm opens and Angada's bun meets his scalp. I approve these three for studio review. The second angle is my pick for each.

| Character | Portrait | Three-quarter | Full | Shoulder span / waist at 2.517 s | Peak wrist deflection L / R |
| --- | --- | --- | --- | --- | --- |
| Vali | 9.5 | 9.55 | 9.5 | 640.9 / 367.3 mm | 12.20 / 10.85 degrees |
| Sugriva | 9.5 | 9.55 | 9.5 | 627.6 / 364.4 mm | 12.71 / 6.23 degrees |
| Angada | 9.5 | 9.5 | 9.5 | 599.6 / 346.7 mm | 11.37 / 11.85 degrees |

Across 81 samples per model, the deformed skin returned to its first position within 0.001 mm. The arm and foot checks found no triangles facing against the weighted normals. After root translation and scale the lowest points of heel, ball and toes stayed within 0.11 mm of the floor. The highest small toe was 1.27 mm above it. The stud centres are within 1.53 mm of the ear surfaces. Vali's palm and all five digits press into the wrapped leather by 0.09 to 0.20 mm in six sampled phases. All three GLBs passed Khronos validation with zero errors and zero warnings.

Sugriva retains a small highlight on one eyelid. Angada's hand and tail briefly overlap in projection from the front during the gesture. The sample checks cannot guarantee clearance at all intermediate frames. Run `Source/vanara_check.py Vali Sugriva Angada` to repeat the measurements.

## Tara

I fitted the sleeves, shortened the neck, softened the cheeks and brow, reshaped the muzzle and darkened her irises. The collar, bangles and girdle sit on measured cross sections of the body and silk. Her fingers wrap two braided handles, and a separate animation lets the jasmine garland settle under them as her wrists roll up. The tail has a finer taper and outward-facing guard hairs.

I inspected the three saved angles at 1920 × 1080 in Godot. Additional checks included the shoulders, mouth, closed eyelids, profile, back of the hair and both hands in motion. My ratings are **9.1, 9.1 and 9.0**. Her smile and hair lengths look too regular. The weight stays fairly even across her feet through the lift.

- Across seventeen samples the shoulder span divided by waist width ranged from 1.59 to 1.64. These measurements use the blouse in chest coordinates. Her torso is covered by the garment.
- Wrist deflection peaked at 17.0° on the right and 26.0° on the left. The wrist meshes carry no residual root or spine influence. The closest finger vertices measured 8.2–10.8 mm from the centres of the roughly 9 mm radius grips at rest and at the lift.
- The sampled heel, ball and toe low points fell within 1.1 mm of the floor after the root transform. No triangles in the sampled forearm and elbow band faced against the blended normals. Up to five small blouse triangles still did near the shoulders. Khronos validation reported zero errors and zero warnings.

## Wrist and tail check

I removed small residual root and torso weights from the distal arms of the male vanaras and corrected the direction of the guard hairs on the tails. I rebuilt and rendered Hanuman, Vali, Sugriva and Angada in their original three views. My ratings stayed the same. The five characters above now have zero root, pelvis or spine weight beyond 612 mm on either side in the bind pose. Both gada clearances and Hanuman's hand-to-chest estimate stayed within the values above. The four rebuilt models passed Khronos validation without errors or warnings.

## Jambavan

I rebuilt his eye sockets, amber irises, moving lids, brow lift, muzzle, whisker pads and nose. The crescent, silver beard, layered mane and fitted diadem follow his head and chest. The open hand rises as he turns to advise the council. Five toes and curved claws now form a single silhouette with each loaded paw.

I checked all three original Godot angles at 1920 by 1080, both blinks, the profile and back of his head, the angled paw, waist and close hand views. My ratings are **9.0, 9.2 and 9.0**. The cheek and mantle locks still look too uniform at close range. The mouth stays set while his brow and fingers move.

At 2.517 seconds, shoulder and waist spans measured 683.7 and 383.8 mm in the chest frame. Over 17 samples the maximum wrist angles were 11.1 degrees on the staff and 9.2 degrees on the open hand. Fourteen world-space checks including the root transform put the loaded paw pads 0.36 mm and the base of the staff 0.41 to 0.42 mm above the floor. The floor test uses the paw geometry, as the original feet sit inside it. The closest vertices on each gripping finger were 21.2 to 25.3 mm from the axis of the 20.8 mm wooden shaft. The leather wrapping has a 24.8 mm radius. Khronos validation returned zero errors and zero warnings.

## Sushena

The physician carries a split willow basket of folded leaves and flower buds. His hands, thumbs and the basket move together. A new twist rig distributes each forearm turn over six stations, including one directly beneath each wrist cuff. His gaze, brow and loose grey hair settle as he bends to inspect the leaves. His foot placement and relaxed shoulder line distinguish him from the guards.

I checked the portrait, action and full figure at 1920 by 1080, plus both hands, the brow, profile and a blink. The full shot now allows floor beneath both feet at the same yaw and time. My ratings are **9.0, 9.1 and 9.0**. The near eyelid catches a bright rim and the grey beard still breaks into regular sections. His tail looks pale in the wide shot.

At 2.517 seconds the shoulder and waist spans measured 614.6 and 347.0 mm in the chest frame. Across 17 samples, wrist angles stayed within 21.1 and 6.0 degrees. The soles were within half a millimetre of the ground. Both palms and middle fingers sit about 1.5 mm into the rounded base of the basket, with the other fingertips within 1.7 mm. I tested the loaded basket against the torso and drape in 13 poses. All samples cleared the woven sides. Khronos validation returned zero errors and zero warnings.

## Nala and Nila

I rebuilt the architect's chart with rolled leaves on bronze-capped spindles, ink coastlines, measurements and a red path across the sea. Nala's left index follows the same curve that draws the crossing. His right palm carries the board from underneath. At 2.6 seconds each supporting finger came within 0.3 mm of the underside and his pointing finger touched the chart within 0.3 mm. I checked the fold of the other fingers and the supporting thumb from above and below. His chest-frame shoulder and waist spans at 2.517 seconds were 605.7 and 346.7 mm. Wrist angles peaked at 25.8 and 11.5 degrees in 17 samples.

Nila lifts seven coiled turns of braided coir above the girdle. Each hand closes around its own straight binding. In the action frame the nearest points of the ten gripping fingers were 21.3 to 24.5 mm from the centre of each bundle, against a nominal outer radius of 24.6 mm. The ties clear both grips. His shoulders and waist measured 629.7 and 356.2 mm in the same chest frame. Wrist angles peaked at 13.9 and 21.4 degrees in 17 samples.

I checked both stages of the design with profile, blink, hand and reverse views. All four foot contacts stayed within 1 mm of the floor at the sampled poses. I also took the rear edge of the waistband farther over the hips and softened the transition from each circlet to the loose hair. I rebuilt Sushena to carry those changes through his design as well.

My three ratings for Nala are **9.0, 9.3 and 9.1**. His eyes can still feel fixed when he looks up from the chart. His knot has a stiff upper silhouette. My ratings for Nila are **9.1, 9.2 and 9.0**. The fingers need more variation around the coil. Some hair locks end abruptly, and the centre fold of his garment needs softer shading.

I checked all nine fresh review frames at 1920 by 1080. All three models passed Khronos validation with zero errors and zero warnings.

## Mainda and Dvivida

Mainda pledges with his hand on his chest while Dvivida turns with an offered palm. Their shared proportions, temple bands and cheek fur echo each other. Mainda wears a ray crown over rose silk. Dvivida has a silver crescent, a blue stone and an indigo shoulder cloth. I moved their arm bands to the part of the upper arm that stays round throughout the gesture. The action and full views now allow space for their hands and feet at the same times and yaws.

I checked six Godot views at 1920 by 1080, each blink, the profile, the rear hair, elbow folds and fingers. At 2.9 seconds the nearest points on Mainda's palm, thumb and four fingers were within 0.7 mm of the chest surface. I used the actual posed triangles and the depth along the chest's forward axis. At 2.517 seconds their shoulder and waist spans measured 631.6 and 344.0 mm for Mainda and 628.3 and 346.7 mm for Dvivida. Their maximum wrist angles over 17 samples were 25.9 and 4.4 degrees respectively. All four soles stayed within 0.5 mm of the floor over 15 samples. Both GLBs passed Khronos validation with zero errors and warnings.

My ratings are **9.1, 9.2 and 9.0** for Mainda and **9.1, 9.1 and 9.0** for Dvivida. The lowered hands still look a little stiff. The hair ends in regular clumps, especially at the edge of the beard. The sash could lie softer against the ribs.

## Rishabha, Rabhasa and the vanara warrior

Rishabha wears a paired horn device and a bronze harness. He closes his free fist while lifting an octagonal stone head on a bronze-collared haft. I moved the thumb aside during the curl, then brought it across the closed fingers. At 2.9 seconds each fingertip sat within 0.6 mm of his palm. The thumb came within 0.1 mm of the folded fingers, measured along the normal axis of the resting palm. Rabhasa has a silver wave diadem, blue enamel and a fluted steel head. He signals with his open hand. The vanara warrior holds a shorter wooden club in both hands. His second grip is 384 mm along the shaft.

I checked the hand contacts at 0 and 2.9 seconds. The nearest points of the gripping fingers and thumbs ranged from 21.2 to 25.2 mm from the shaft axis. The shaft radius is 18 mm with a wrap to 24 mm and stitching to 25.4 mm. I brought the hanging leather panels clear of the leading thigh and traced the panels against the trousers in the pelvis frame. The tightest sampled gap on Rishabha was 8.8 mm. I also inspected the backs, profiles, blinks, elbow folds, cuffs and hand poses.

At 2.517 seconds Rishabha measured 650.7 and 358.5 mm across his shoulders and waist in the chest frame. Rabhasa measured 644.3 and 355.7 mm, and the warrior 629.8 and 349.8 mm. Over 17 samples their greatest wrist angles were 16.2, 15.6 and 20.7 degrees respectively. Over 13 samples all six soles were within 0.4 mm of the floor. All three GLBs passed Khronos validation with zero errors and warnings.

I inspected all nine review shots at 1600 by 900. My scores for Rishabha are **9.0, 9.1 and 9.0**. His lower lip and combed beard look stiff and the supporting shoulder catches a sharp highlight. Rabhasa rates **9.1, 9.1 and 9.0**. The raised fingers are quite uniform and his weapon looks freshly polished. The warrior rates **9.0, 9.2 and 9.1**. His tail tuft nearly meets his upper arm in projection and the hair ends over his ear have a blocky edge.

## Shatabali, Vinata and Pramathi

Shatabali raises an open palm under a silver crest. Vinata gestures east under a crown of sun rays. Pramathi closes the fingers of his left hand, then brings the thumb over them. I brought the clavicle through the front of each shoulder, softened the transition into the upper arm, and let the silk travel over the ribs and clavicle. I checked the drape in four poses and measured at least 1.5 mm between the outer sash and the body at the sampled points.

Their shoulder and waist spans at 2.517 seconds were 622.8 and 350.7 mm, 638.6 and 348.8 mm, and 614.2 and 345.0 mm respectively. Over 17 samples their wrists stayed within 22.8, 10.8 and 3.7 degrees. Over 21 poses all six soles stayed within 0.35 mm of the floor. I also checked the open hand, knuckles and sides of the face in separate views. In Pramathi's action pose the four folded fingertips each came within 0.4 mm of the palm along its normal axis. His thumb came within 1.4 mm of the bent fingers. Softening the folds reduced the area of reversed triangles on the inside of the closed hand to about 45 square mm at peak compression.

I reviewed all nine final 1600 by 900 views. Shatabali rates **9.1, 9.2 and 9.0**. His right arm crease is still sharp and his resting fingers look a little stiff. Vinata rates **9.0, 9.1 and 9.0**. His eyes stay wide and the shoulder opposite the sash pinches slightly. Pramathi rates **9.0, 9.1 and 9.0**. There is still some compression inside his fist and a tight curve in the sash near the ribs. All three files passed Khronos validation with zero errors and warnings.

## Supporting cast motion review

I approve Shatabali, Vinata, Pramathi, Rishabha, Rabhasa and the vanara warrior for this studio review. I checked nine additional Godot frames per role across 5.2 seconds and traced skin positions across 65 samples. The loops closed and the gestures and grips held. These decisions concern the isolated studio studies.

The guards received another pass before sign-off. I moved Rishabha's turn down through his ribcage, changed the upper arm rotations on all three, softened the knuckles and reset the warrior's elbow and tail. The latest shoulder and waist spans for Rishabha, Rabhasa and the warrior are 646.9 and 357.6 mm, 642.4 and 355.7 mm, and 633.6 and 349.8 mm. Across 21 poses I measured no reversed shoulder triangles on Rishabha and Rabhasa. The warrior still has a crease with about 13 square mm of reversed triangles at the right armpit. The drapes cleared the chest at all four sampled poses. Rishabha's index is now 1.7 mm from his palm and the other fingertips are within 0.2 mm. All four grips on the weapons held in three poses. I checked the nine replacement images and retained the ratings above.

## Gavaya, Sharabha and the cliff scout

Gavaya shields his eyes with a level hand. His shoulder rises with the arm, and the hand tracks the moving brow. Sharabha looks out along the pointing finger and folds the other three against his palm. At 2.9 seconds their tips were within 0.5 mm of the palm and the thumb was within 0.3 mm of the curled fingers. The scout cups a hand behind the ear. I turned the palm around the moving forearm and brought the elbow farther out to keep the ear clear. At the top of the gestures I measured gaps of 9.5 mm on Gavaya and 2.3 mm on the scout between the hand and sampled head or headwear vertices.

I reshaped the underarms, spread the upper shoulder weights over the trapezius, and smoothed two rings of neck weights to remove a dark spot below Gavaya's chin. Their shoulder and waist spans at 2.517 seconds were 608.7 and 345.7 mm, 620.0 and 347.8 mm, and 612.5 and 341.0 mm respectively. In 17 poses the greatest wrist angles were 28.8, 7.5 and 22.0 degrees. Over 21 poses all soles were within 0.43 mm of the floor. The remaining small areas of reversed triangles included 23 square mm on Gavaya's raised shoulder, 27 on Sharabha's palm and 12 on the scout's shoulder.

I approve these three supporting studies. I inspected all nine 1600 by 900 frames, nine more frames per actor through the gesture, and traced the skin through 65 samples. Each loop closed and each file passed Khronos validation with zero errors and warnings. Gavaya rates **9.0, 9.1 and 9.0**. The elbow still has a sharp inner fold. Sharabha rates **9.1, 9.1 and 9.0**. His right armpit retains a crease. The scout rates **9.0, 9.0 and 9.0**. The spacing between his raised fingers is fairly uniform and the hair tips over the neck remain blunt.

## Dadhimukha and the two stone bearers

Dadhimukha wears a silver bee circlet and carries a copper jar decorated with honeycomb. His left hand holds its wrapped handle. His right steadies its foot. The change from silver to brown in his tail now extends along the shaft. Gandhamadana braces a dark mountain stone below a crown shaped like a ridge. The worker in a madder head wrap looks down at a dressed sandstone block. I adjusted the elbow paths to follow the wrists, then transferred surface corrections from three bent poses back to the exposed upper arms.

In that order their shoulder and waist measurements at 2.517 seconds were 592.8 and 345.0 mm, 636.9 and 360.1 mm, and 612.5 and 340.4 mm. Over 21 poses the largest wrist angles were 24.9, 21.0 and 18.8 degrees. The soles were within 0.41 mm of floor height. Across 13 poses the four finger pads of each supporting hand came within 0.22 mm of the bearing plane in object space. I measured up to 0.64 mm of compression at the base of the palms. The greatest remaining area of reversed triangles in a palm was about 26 square mm. In the four poses I checked the outer sash cleared the skin by at least 1.5 mm.

I approve all three supporting studies. I checked nine 1600 by 900 review frames, nine extra motion frames per actor, both sides of the carry, and 65 samples of each 5.2 second loop. The loops closed and the three GLBs passed Khronos validation without errors or warnings. Dadhimukha rates **9.1, 9.1 and 9.0**. Some beard tips are sharp and the holding fingers stay quite straight. Gandhamadana rates **9.0, 9.1 and 9.0**. The loose hair beside his jaw ends abruptly. The worker rates **9.0, 9.0 and 9.0**. His eyes stay intense and the left arm looks very smooth under load.
