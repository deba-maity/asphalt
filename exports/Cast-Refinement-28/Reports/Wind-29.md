# Vanara studio review, 29 December

The models and captures here belong to the isolated review studio. The three scores refer to the portrait, three-quarter and full-body angles in that order. Main characters need 9.5 in every view and supporting characters need 9. The owner decides whether to integrate them.

## Hanuman

The requested correction was the width and shape of the shoulders. The clavicles now sit closer to the chest, the deltoids taper into the upper arms and the waist has more width and depth. Both armbands and both cuffs follow measured cross sections of the arms. The left hand opens on a curved reach over the beads. The other hand closes around the leather on the gada. The sacred thread inherits the skin weights of the surface it crosses. The two strokes of the tilak follow the moving forehead.

I inspected the original angles at 2560 × 1440 in Godot, plus front, profile, rear, hand, blink and mid-reach views. My ratings are **9.2, 9.3 and 9.2**. The fingers now spread and settle individually. Both hands use the skin material and projected UVs for the nails. The inner arm has smoother weights and normals at full flexion. The elbow crease remains a little angular and the hair and lower cloth still look stylized.

- In the 2.517-second pose the shoulder span measured 650.5 mm and the waist 362.6 mm on the deformed skin in the chest frame. The ratio is 1.79. Wrist deflection measured 21.2° on the right and 21.6° on the left.
- Across 81 samples of the 5.2-second loop the smallest estimated hand clearance from the chest was 9.55 mm. I found no inverted triangles in the sampled elbow region when comparing face directions with weighted vertex normals. Both blinks closed in the rendered views.
- The closest measured skin on the gripping hand was 21.8 mm from the axis of the 18 mm radius shaft. At five samples of the hold, the fingers on the chest came within roughly 0.4–2 mm of the beads and the closest distance between the two arm ornaments was 2.16 mm. These estimates sample mesh vertices and cannot exclude contact elsewhere.
- With the studio world transform applied, the lowest points under the heels and forefeet rounded to floor height in the rest and held poses. Khronos validation returned zero errors and zero warnings.

Rebuild using the studio workflow with the Hanuman role. For the measurements run `Source/posecheck.py Hanuman 0 1.1 2.517 4.81` and call `motioncheck.report('Hanuman', 81)` from the Source directory.

## Vali, Sugriva and Angada

Each warrior has an individual shoulder and flank correction, hand and arm solve, gaze and blink timing, and tail arc. Their knees bend as the pelvis shifts while both foot anchors stay in place. The silk follows the shoulder and returns across the back to the belt. The clan marks follow the moving face and the cuffs and anklets follow the limbs.

I reviewed all nine original angles in Godot at 1920 × 1080 and used extra front, side, rear, mid-gesture and blink views during fitting. All three GLBs passed Khronos validation with zero errors and zero warnings.

| Character | Portrait | Three-quarter | Full | Shoulder span / waist at 2.517 s | Peak wrist deflection |
| --- | ---: | ---: | ---: | ---: | ---: |
| Vali | 9.0 | 9.2 | 9.1 | 653.7 / 354.7 mm | 18.3° |
| Sugriva | 9.1 | 9.1 | 9.0 | 638.4 / 349.4 mm | 12.7° |
| Angada | 9.0 | 9.2 | 9.0 | 600.8 / 338.3 mm | 11.9° |

The spans use the same chest frame as Hanuman. Wrist peaks use seventeen samples through the loop. At rest the lowest points on the heels, balls and toes were within 1.2 mm of floor level after the root scale and translation.

- Vali bears back on his rear leg. His riveted shoulder plates follow the deltoids, and the closest right-hand vertex was 21.4 mm from the gada axis in the hold. The open hand still reads stiff and the nose needs more depth.
- Sugriva turns to the council with an open hand. His eyelids, jaw and neck have a smoother outline. The dark locks, eye highlights and resting fingers need more variation.
- Angada leans forward to hold back the argument. His topknot, lighter tail and blue shoulder cloth separate him from the two kings. The hairline and the resting fingers in the full view still read as rigid.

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
