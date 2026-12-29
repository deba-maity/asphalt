# Proportions and gestures · 29 December

These are isolated GLBs in Cast-Refinement-28. The playable campaign still uses its existing cast. See Wind-29.md for the vanaras.

## First pass

- I moved the shoulder pivots inward by 43 mm per side on Lakshmana and 38 mm on Rama. Lakshmana's neutral waist measures about 330 mm across, up from 291 mm. I kept the face and rebalanced the upper arms, ribs, waist, hip layers, straps and shoulder folds together.
- Rama's bow now follows his palm. The string tracks the nock and the arrow moves with the draw. The largest nock error at the 97 recorded pose times was 0.003 mm. A denser test later exposed drift between poses. The finger pads still need work at close range. Lakshmana's five fingers meet the hilt within 0.04 mm of its contact radius.
- Sita now carries her offerings with both hands. The wrist and forearm flow into fuller palms, and the bangles follow the forearm. Finger clearances on the lotus dish ranged from 0.104 to 1.123 mm against the idealised surface. The thumb web compresses in the reverse view.
- A second set covers Bharata, BharataRegent, Shatrughna, Dasharatha, Janaka, Vibhishana and Suparshva. Their gestures, forearms, costumes and facial hair use the individual body and head shapes. Look especially at the open palm, prayer, drawn sword and the shoulder on the near side.

## Recheck

Run from the repository root. In these commands `S` stands for `exports/Cast-Refinement-28/Source`. Use the project Python with NumPy and Pillow.

- `python -B S/balance.py Rama Lakshmana Sita --write tools/cache/measurements.csv` measures the three studio poses of each saved character.
- `python -B S/propcheck.py --help` lists the options for sampling an entire motion. Read the docstring for the units and limits. Elbow reversals count triangles whose geometric normals point against the posed reference normals. A count can include tiny folds. It cannot identify a good or bad silhouette by itself.
- Across 53 samples per motion in the saved library, 53 of 154 human designs had at least one elbow reversal. 25 bent at least one wrist over 60 degrees. At 97 samples per motion the first 18 rebuilt designs had zero elbow reversals and no wrists over 60 degrees. The first set covers the eleven Rama, Lakshmana and Sita studies and seven court studies above. Checks on the palm and fingers are separate.
- Review the current three actual Godot views and the relevant detail angles before logging a verdict. The record in Critique.jsonl includes hashes. Rerun review.py after logging. No pose or validation result earns a visual score.

## Close inspection of the hands and sleeves

- The bow hand rolls to put the thumb against the wrapping. The measured gap at the pad is about 0.21 mm. Lakshmana opens his free hand with a gentler thumb rotation. The finger weights now use the range of the recorded gesture.
- The fitted blouse for Sita and her variants joins the sleeve darts and splits six edges at seam junctions. Look at both sides of the neck, the hem of the sleeve as the arm turns and the area under the braid.
- Each end of the courtyard garland rests between two fingers. Over 193 samples the signed offset at the knots stayed between -0.113 and 0.160 mm. The free fingers cleared the flower cores by at least 1.25 mm. These numbers describe the simple collision surfaces, not all petal edges.
- At 193 samples per clip the elbow, palm and finger checks found no reversed triangles on Sita, SitaCourtyard, SitaForest, SitaQueen, FalseSita or RamaKing. See the visual notes for the outstanding work on shoulder cloth, gestures and posture.

## Women of the courts and Malini

Seven rebuilt studies. The silk, jewellery and hands move with the shoulders and chest. The five new diadems fit the scalp. Sumitra's joined palms stay within 0.46 mm of their centre plane. For Kaikeyi, Kausalya, Mandodari and Shurpanakha we sample the hand against the posed sari. At 97 samples the smallest signed clearance is -0.031 mm, the largest 4.425 mm. This test excludes extra layers such as Shurpanakha's black sash.

Malini has a playable pose with six bored flute holes, active finger pads and a hanging silk tassel. The three changing fingers lift between 7 and 9 mm. The supporting left thumb overlaps the flute by up to 0.282 mm. The preview is silent.

All seven pass GLB validation and the sampled elbow and finger checks. The sleeve caps, hairlines and the feel of weight in the standing poses still need attention.

## The people carrying offerings

The basket, brass dish and terracotta jar now have different wrist heights, curling fingers and thumb positions. Eleven basket and brass poses kept the nearest pad of each digit within 0.54 mm of the estimated surface across 97 samples per role. The potter's five contacts per hand stayed within 0.63 mm. This measures the ideal profile and raised rims, with a thickness allowance for the weave. Individual reed crossings and the incised clay decoration still need visual review.

The market garlands follow both hands. They use measured pinches and a constant length of thread, with marigolds, gardenias or jasmine. The smallest clearances between the other fingers and the neighbouring flower cores were 1.24 mm for the maker, 1.51 for the guest and 2.65 for the mourner over 97 samples. Petal tips can brush skin. Allow for the rig wrapper when checking knots in the studio scenes.

The torso and lower face share the same complexion adjustment. Reduced the two hand-held lamp highlights and fitted the woven belts including the plain versions with hanging cords. Look again at the intersections between the cords and pleats, angular sleeve joins, rigid veil corners and the similar partings across the women.

## Silk, the open jaw edge and the guards

Rebuilt all 31 supporting women on the Videha body. I checked their close, medium and full studio angles. The body narrows at the base of the head but the separate expression surface originally kept its wider lower ring. It diverged by up to 4.37 mm in Anasuya's resting mesh. The new taper, matched 44-point rims, shared normals and lighting in the moving jaw frame keep the edge continuous. The court blouse also has a shallower fold under the neckline binding.

Each carrier grips a tied bundle or folded fabrics with two hands. Anasuya has a flower motif, the dyer has double diamonds and the island dyer has waves. The embroidered ends roll over, with the top panel folding down to the fringe. In 97 samples per clip, the absolute distance to the fabric along the support direction stayed within 0.57 mm for the silk and 1.59 mm for the bundles. This samples the load-bearing surfaces, excluding fringe, bows and free edges.

Trijata reaches down with one palm and keeps the other at her heart. Tataka closes her claws at different rates beneath a mantle of curved thorns bound to her clavicles. Lankini has a vertical grip on two shield mounts, with the fingers solved independently for the sword and the shield. The grove sentry leans on a lance with a rounded tip. Over 97 samples its centre slid less than 0.09 mm along the floor and the nominal sphere stayed within 0.03 mm of ground height. The 31 final builds passed GLB validation with zero errors or warnings and had no inverted faces in the sampled elbow, wrist, palm and finger regions. The test does not cover all cloth contacts.

Keep these under review. Veil clearance over the pleated shoulder, several hair parts, the elbow silhouettes and the similarity among the flower bearers are the clearest remaining issues. Inspect the guard's shoulder armour and Tataka's teeth from the side. Leave the campaign unchanged.

## Ravana

The trident stays planted through the turn. Five checks including both ends of the loop put the leather soles within 0.4 mm of ground height. The right hand fits the 14.89 mm grip with the central three digits at 14.89 to 14.90 mm, the thumb at 15.35 mm and the little finger at 15.93 mm from the axis. The 193-pose check found no reversed triangles in either elbow, wrist, palm or set of fingers. The skin sole landmark is above ground inside the shoe.

The hinged open shoulder plate, fitted bracers and wrist cables move with the arms. The hem follows the pelvis, while the cape yoke and ends of the hair rest on the upper back. The beard, moustache and pendants have separate animation tracks. Two additional facial controls lift one corner of the lip as he offers a choice, then set his jaw when the hand closes.

The two leg panels of the silk wrap follow the corresponding thigh through the wide stance. The central fold was previously bound in places to both legs. Check the red sash texture and clearance of the inner shoulder cups again. Keep this king under review until all three views are at least 9.5.

## Royal silk

The same panel binding now applies when building male humanoids. I checked fourteen finished outfits in their three studio views and repeated their arm tests at 97 poses. The original and current leg meshes were tested at 0 and 4.3 seconds. The table gives the larger count per test on the lower garment. A stretched triangle here has more than 2.5 times its rest area.

| Outfit | Original reversed | Current reversed | Original stretched | Current stretched |
| --- | ---: | ---: | ---: | ---: |
| Lakshmana | 734 | 3 | 1288 | 27 |
| Rama | 14 | 1 | 286 | 4 |
| Shatrughna | 173 | 0 | 313 | 7 |
| Ravana | 61 | 5 | 190 | 10 |

The original and current models include the changes to the underlying stances. Some small inner folds still turn back on themselves. The full views of the crowned and wedding outfits, Bharata in both costumes, Shatrughna, Vibhishana and Suparshva now leave room under the feet.

## Kumbhakarna

Use `balance.py --armour` to include the shoulder plates and waist shell when fitted. The width across the plates divided by that of the cuirass is 1.79 to 1.83 in the three views, excluding the spikes and hanging chains. The underlying compressed skin is narrower. The close view is from below his eye line. Check the lip, ear and guard from the sides as well.

The mace travels with his right hand. The wrist bends between 2.44 and 6.97 degrees over 193 samples. No elbow, wrist, palm or finger faces reversed in those checks. The central three pads reach 24.35 mm from the shaft axis, with the thumb at 24.46 and little finger at 25.05 in the unscaled rig. The two ankle pivots stand about 2.63 m above ground after scaling. Measure the sandals for ground contact. In the lowered guard the leather at the heel and toe came within 1.1 mm of ground height.

The new nape follows the skull at its roots and the back plate at the tips. The profile and rear views are useful when checking its clearance from the horns and collar. A lighter version of this high-detail hair is worth testing in the compression session.

## Archers

The eleven court and Lanka actors in `archers.CHARACTERS` each have a bow length, cant, sight line and timing for the draw and hold. These are nocked aiming and lowering studies. There is no projectile release in the loop. Hand, bowstring and arrow travel together. The eye motion follows the lift and the blinks fall outside the hold. The shoulder plates swing with the upper arm and turn independently of its roll. Two silk costumes use fitted drapes and a wider folded waistband.

For each GLB run `propcheck.Probe(path).sweep(97)`. The greatest separation between arrow nock and bowstring was 0.004 mm. No sampled elbow, wrist, palm or finger triangles reversed. Wrist bend peaked at 35.78 degrees. Include the padded rim when assessing the raised shoulder and check the outer point of the drawing elbow in profile. These are separate visual checks. All eleven need another art pass.

## Sages, priests and attendants

The seventeen figures in `ashrama.WRAPS` use fitted linen folded around the final shoulder surface. The rolled edges and the necklace strands follow the supporting surface. The lean bodies use a shorter influence zone at the elbow. Compare the relaxed arm with the reach under the manuscript covers. The five light sources of the lamp travel on one tray. The father's gesture uses two independent palms and a long eye closure. The visitor carries a stitched shoulder bag with a folded flap.

For each exported rig I ran `propcheck.Probe(path).sweep(97)`. None of the monitored triangles at the elbows, wrists, palms or fingers flipped. The eight walking staffs slid at most 0.042 mm at their bases. The equivalent figure for the axe was 0.088 mm. The largest normal offset at the shoe of any staff or axe was 0.042 mm. Bare soles stayed within 0.6 mm of the floor. The maximum wrist bends were 36.14 degrees on the right and 38.96 on the left.

The contact checks for bowls and pots are distances to the lathed profile, lip and foot. They exclude the small decorative pieces. The manuscript check uses the outer envelope of the stack. All ten digits on each of the seven bearers remained within 1.22 mm of their supporting surfaces in these samples. These checks measure support and continuity. They cannot assess the weight of a gesture or the distinctiveness of a face.

## Celestial figures

Agni, Indra, Mainaka, Brahma, Ocean, Matali and Tumburu each have a new torso fit, hand poses and acting rhythm. Check the light on Agni's skin as the fire moves, Indra's blue crown band over the forehead, Mainaka's coverts at the shoulder, the timing of Brahma's side faces, and Ocean's staff in the wide view. Matali turns the reins. The veena hangs on two anchors and Tumburu rests the picking hand over the strings. He keeps his own head mesh with the clean Lakshmana pigment on the matching UV chart.

I checked 97 samples on each exported body. No monitored elbow, wrist, palm or finger triangles reversed. Wrist bend peaked at 26.4 degrees. Ocean's trident slid up to 0.096 mm horizontally with a 0.036 mm vertical deviation. Bare soles were within 0.03 mm of the floor. On Matali and Indra, check the underside of the sandals instead of the skin. At 2.55 s the heel and front pads met the floor on each shoe.

Tumburu's index and middle fingers came within 0.43 mm of the strings and his supporting thumb sat within 0.23 mm of the neck. Strap anchor drift was below 0.03 mm. The finger travel and expression still merit review with a musical performance. None of these seven met the 9.5 target in all three angles.

## The armed companies

The twelve fighters in `battle.CHAMPIONS` have separate timing for sight, turn, brace and recovery. Trishira's outer faces look to opposite sides and blink independently. Six planted weapons pivot at the ground. The sword arms reserve elbow travel as the chest turns. Khara keeps just over 40 degrees of elbow flexion at maximum reach. Four shield grips have their own fittings, an inset support and a boss that follows the shield. The sleeves turn with the arms.

For each of the twelve GLBs I sampled 209 times with `propcheck.Probe(path).sweep(209)`. No monitored elbow, wrist, palm or finger triangles reversed. Wrist bend peaked at 33.46 degrees on the sword side and 31.05 degrees on the shield side. Ferrule drift stayed within 0.283 mm. Check shield clearance at the back plate separately from the mount. Heel and toe measurements use the bottom of the bound sandal where present.

The batched pose sampler in `clipcheck.py` reads the exported channels. I checked it against the original pose reader at five times on ten rigs. It is useful for finding problems that last only a key or two, such as a half-turn in Pramathi's open hand. The new roll calculation uses the forearm axis at a half-turn.

## The captains and the watch

Fifteen captains shift their hips toward a chosen foot. The knee bends using the actor's own thigh and shin lengths, and the sandal retains the planted angle. Sword, elbow and shield follow that change of weight. A signed rotation around the forearm keeps the free hand from flipping as it turns. Watch Pramathi near 2.45 seconds.

Nineteen guards, attendants and claimants now use individual turns, grips and expressions. The cloth helmets have overlapping turns and bound ends. The horn rings follow each horn's centre line. The lower lip sets the tusk height, and the crown, shield relief and banner emblems follow the wearer's equipment. The younger men's low folds turn inside the shin guards. Eight archers and champions also received new fittings or crests, including Indrajit.

I sampled the 34 guards and captains at 209 points apiece. Maximum horizontal ankle range on either axis was 0.054 mm. Maximum absolute toe or heel height was 0.207 mm relative to the rig's ground plane. No sampled elbow, wrist, palm or finger triangles reversed. Peak wrist deflection was 33.61 degrees rounded up. The closest approach to a straight elbow was 19.63 degrees of bend. Pole tips moved at most 0.19 mm horizontally. These checks do not certify cloth contact or acting quality.

Rudhiraksha is my first approval in this group. Other portraits that read strongly still lose points at distance, especially hands at rest and evenly planted stances. Keep the models on the review stage.

## River, court and market

Reviewed 22 figures from Guha to the three drummers. Rounded the shoulder and elbow under load, shaped each torso through the waist, fitted the hip wrap with nine cross sections and rebalanced the feet. Replaced the borrowed archer posture with individual stances and looks. Added cloth wraps, fitted whiskers, threaded necklaces and working clasps. Guha wears a feather circlet and carries a leaf-bladed paddle. Sumantra has a wheel brooch and softer rein grip. The Lanka driver's shoulder guard pivots with his arm.

The carrier grips paired side handles. The miller and water bearer support their loads with both hands. The pilot and Venu hold wound rope. Coppersmith has a stitched apron with room over the trousers and an open copper ladle. The drummers use two slings fitted to the moving chest, independently timed hand strikes and views keyed to the drumheads. These are silent motion studies.

Checked 209 times on each figure. No reversed triangles in the shoulder, elbow, wrist, palm or finger sets tested. Maximum wrist bend 17.79 degrees. The largest measured paddle or staff slide was 0.194 mm. These checks do not assess overall appearance. In the pictures, exposed elbows on the drummers still want a smoother contour and some lower legs and cloth hems are too uniform. All 22 remain open for art review.

## Tara

Her two fists now turn with the flower cord. Fitted the sleeves and waist, shaped the tail, replaced the loose braid ornament, and placed the gold belt around the blouse and pleats at the heights of both the outer rims and the thicker central cord. The wrist peaked at 8.47 degrees and the blouse width ratio ranged from 1.51 to 1.55 over 81 samples. The hem cleared the floor and the lower skirt stayed clear of both legs throughout. Run tara_check.py with --girdle to test the waist ornament too.

## Loose hairstyles

Removed the detached end clasp from the 31 women with replacement hairstyles, plus Tara. The isolated piece was 69 vertices and 130 triangles on each model. Retained it on all five braided Sita models. Rebuilt and inspected all three views of the 31. The other mesh attributes, indices and animation values matched the previous exports on 29. GroveGuard and Lankini also picked up changes from the intervening armour work. Both still need attention at the shoulder. No ratings were raised for removing an accessory.

## Jatayu, Sampati and Garuda

Replaced folded breast tips, tail planes and a split upper beak. The new chart places the nostril on the same surface as the bend of the beak. Fitted a palate, tongue, feathered cheeks and mobile lids. The head and jaw use individual looks and pauses. Garuda has openwork rays around a red sunstone. Sampati keeps his lowered shoulder and shorter wing. The original wing morphs are intact. The feather shader filters fine detail at distance.

The eight claws on each bird follow the actual ledge triangles. Run perch_check.py for crossings between claws, pads and stone, the pad gap on each side and closure of all eight motion channels. No tested claw or pad cut the rock. The nearest points on the six feet lay 0.35 to 0.43 mm from it. Reviewed the studio views and sampled wing movement. These rehearsals do not include flying across a game scene.

## River and courtyard birds

Each of the six studies has curved iris geometry, two deforming eyelids per eye, three blinks, a timed head turn and folded or outstretched feather layers. Four have a moving lower mandible including the crow's two silent calls. All 36 animation channels return to the starting values over 5.2 seconds. Reviewed 18 Godot views and additional blink samples.

The five standing birds have separate toes and claw tips within 0.05 to 0.12 mm of the model floor. The studio path sits 17 mm below its origin. Raise the path for these views and shade the near-ground area under each foot. The dove remains airborne. The kingfisher meets the side cast target in my three views. Retain the other five for more work on wing shapes and feather rhythm.

## Two elephants and two seated performances

The standing mahout and both riders share the body and head builder. Seated variants use a fixed lower body with a separate cut of cloth and supports, a two-handed grip, independent shoulder and forearm solves, and braided reins attached at the grip rings and at the moving temples. The ear folds flank blinking eyes with a curved amber iris and individual lashes. The feet have flattened pads and matching contact shadows. The red and indigo saddles have distinct embroidery, edging, bells, tassels and ankle bands.

Both exports passed mount_check.py at 209 samples. Across four hands the maximum displacement of the upper rein knot from its ring target was 0.016 mm. The soles sat 0.237 to 0.263 mm above their treads. No tested intersection of an ear with a sandal or tread, a sandal with its tread, or a trunk with a front lower leg. The validation command now fails on missing or invalid models. Both rider views remain just below target. This seat is a studio pose. Moving the rider to another saddle or animating a dismount would require a new fit.

## Three horses

Lengthened the legs below the barrel and placed each hoof independently. Finished the hoof walls, rims and knee transitions. Each horse now has its own head carriage, blinks and grooming. Sealed the open muzzle, set the nostril rims into the skin, and replaced the old lip strips and eye discs. Rebuilt the crownpiece and breast strap clasps. Added two contoured saddles, worked cloth edges, raised emblems and the Lanka nose guard.

On the exported GLBs, all twelve hooves touch the floor with no movement over 105 samples of each 5.2 s watch. Ear, head and tail transforms close at the loop. A five-view blink inspection caught the eye protruding above the lid. I narrowed the exposed cornea and checked closure again. The bodies still have a formal stance and some hard transitions. No riding or chariot locomotion is approved.

## Four chital

Rebuilt continuous skin from the rump through the brisket to the nape. Used separate rows of spots on each side, a darker dorsal stripe and pale winter underfur. Recut the ears, muzzle and antlers, set the eyes in the head with moving lids and added a pale tail brush. Replaced cylindrical upper legs and round feet with shaped legs and two claws per hoof on the existing skeleton.

The lead forefoot missed the floor through an entire leap cycle. Limited the stifle lift and lowered the body into the landing before solving for support in local joint space. Replaced the old fold, where the feet and shins passed through the floor, with a staggered crouch. Dynamic grounding follows the four foot joints. In chital_step.py, 311 samples per clip across 32 exported clips gave at most 0.192 mm of penetration in bind scale. All feet touch in each loop. The test also measures the folded skin. This covers vertical contact in the studio. It does not measure horizontal foot slide with game movement.

## Cow and calf

Rebuilt the muzzle, bridge, nostril pads, eye sockets and ears. Fitted moving lids, shorter tufts and the down inside each ear. The calf follows a faster listening turn. The cow nods and checks to the side. Replaced the leg shafts with a new carpus, hock, heel, dewclaws and flat split feet. Blended colour and surface normals between the legs and flanks.

Each of the eight feet has 180 sole vertices in the contact test. Over 105 samples of each exported Watch clip the soles stay at zero height with zero slide and match the eight contact marks. Five close views of the calf blink showed full closure. The crease under the neck, on the near haunch and around the lower lid still needs work.

## Kabandha

Fixed the stance. The lower loft had extended about 462 mm below the studio floor. The new heel, toes, anklets and bent knees stay planted while the trunk turns between them. Changed the arm arc, timing of the two hands, claw spread, horn silhouette, brow, cheek and chin folds, and both dental arches. The low sweep now precedes the opposite hand closing.

On the exported Watch, bite_check.py found four conflicting pairs before the last canine adjustments. The 209-sample retest of 14 upper and 13 lower crowns measured 31 mm minimum clearance between the sampled ring envelopes. The 1,098 sole samples stayed on the floor. All meshes outside the planted base cleared it by at least 30 mm. This covers the review loop. Combat reach, collisions with a target and locomotion are separate.

## Surasa and Simhika

Separated the head turns, bite timing, jaw arcs, throat anatomy and upper lips. Surasa has a scalloped hood, a run of ventral scales, lip pits and a forked tongue that turns separately. Simhika has a new feline nasal plane, a curled snarl, a deeper neck and swept spines. The folding inner cheeks use three morph targets driven by the two hinges. The ocean now advances with playback and returns to its initial phase after 5.2 seconds.

At 209 samples each the 22 upper and 22 lower crown envelopes cleared by at least 33.0 and 44.9 mm respectively. A hidden Godot run loaded all three jaw actors, sought each view and advanced playback with orbit. The sea material time matched the actor clock in both sea views tested during playback. Lip, tongue and hair collisions still need individual checks.

## Cobra

Rewound the coil, using the preceding turn to set support height. Moved the flex to the raised section. Rebuilt the two curves that folded back into the mesh at the base and crown of the hood. A new skull and jaw hold recessed sockets, amber irises, nostril pits, a fitted lip line and scutes oriented across the nose. Added paired hood spots and changed the body bands.

The prior lowest point was 21.7 mm above the reference plane in the studio. On the new export, coils.py sampled the skinned mantle at 105 times. All 924 contact vertices stayed planted. Each section retained outward orientation through the sway. This checks the local bend and floor, with no claim about every possible self-contact between adjacent turns.

## Full-body views

Checked the stone court, central carpet and river path against the lowest skin or sole in each third view. The river path was 17 mm below the original mark. The court has two levels, 6 mm apart. Adjusted the stage under the feet and recaptured 115 full views. The largest remaining offset at the lowest sampled point was 0.52 mm or less in the court and 0.14 mm or less on the river path. These checks cover the studio pose at the capture time.

Bharata, Shatrughna, Suparshva and Vibhishana also needed their animated feet aligned to the leather, including its rolled edge. Rebuilt their models and all twelve views. Checked 209 times per clip. The lowest heel and toe on each sandal stayed within 0.01 mm of the model ground plane. Releasing Shatrughna's sword fingers on both sides of the grip fit removed the fold in the thumb and ring finger. No reversed hand triangles were detected across the four clips.

## Bow, guard and stance

For the principal Rama and Lakshmana studies, shared the lift between the collar and the shoulder cap, took excess axial rotation out of the humerus, and counter-rotated the forearm so the target stayed fixed. Rebound the upper sash to the posed shoulder. The bowstring and the nocked arrow now use the same reference frame. Rama's wide view shows him recovering with the string clear of his eyes. Refit Lakshmana's leather, including its extra binding rows.

Replaced the shifting knee lengths with two-bone leg solves. Set local contact shadows under the bare feet of the two princes and Sita. At 961 points per 9.6 second studio loop, propcheck found no inverted triangles in the tested shoulder, elbow and hand zones on either prince. The largest wrist angles were 33.7 and 31.8 degrees. Rama's arrow nock stayed within 0.003 mm of the string. The estimated signed gap from the serving to each of the first three fingers stayed within 0.18 mm of zero. The little finger remains clear by design. These are sample checks on the GLBs. The hand and elbow creases still need an art review.

## Sita at the offering

Set the elbows closer to the ribs through the lift. Reshaped the thumbs around the plate, redistributed the stretch in the palm and added soft shadows beneath the offering. The second view now includes both hands. Threaded the six cords over the finished bodice in the raised pose. Closed the sleeve panels, matched skinning on either side of each stitch and ended the covered upper arm inside the silk. The crown, veil edge, pearl trim and train share one fold and embroidery design.

At 961 points in the revised 9.6 second loop there were no reversed triangles in the tested elbows, wrists, palms or fingers. Both thumb pads stayed between 0.024 and 0.314 mm from the modeled tray surface and at least 0.208 mm from the rolled lip. The surface distances use the analytic plate profile in propcheck.py. At 385 points bridalcheck.py found no seam separation across the 117 joins or the crown. The 7,973 bodice, 39,208 upper veil and 19,024 train triangles kept positive signed area. The only open bodice boundaries were at the neckline, waist and cuffs. These measurements cover the review motion. The sleeve shape, collar shadow and weight of the train still need artistic refinement.

## Three shield guards

The Warden braces behind a sun with long straight and short undulating rays. His moustache lifts, then the eyes tighten on the approaching figure. The hermitage watchman raises his gaze and takes his weight on the opposite foot. The captain has a deeper forward stance, ivory horn sockets, paired hooks embossed in gold, a forked beard and a narrowed gaze.

At 261 samples per loop, propcheck.py found no inverted elbow, wrist, palm or finger triangles for these three. The largest wrist angle was 33.3 degrees. The lowest sampled points on the sandals stayed within 0.41 mm of the ground. The Warden's spear ferrule moved at most 0.20 mm laterally. The hermitage guard remains in the queue for shoulder trim, whiskers and trouser folds.

## Hermitage watchman follow-up

Moved the strap ends onto the shoulder plate and closed them with the same yellow stone as the shield boss. Joined the two waves of his beard, swept the whiskers up at the lip corners and gathered the saffron trouser ends against the inner calf. On the rebuilt model all three frames show the new fittings where visible. At 261 points of the watch animation, the maximum wrist angle was 30.7 degrees and no tested hand or elbow faces reversed. The furthest sampled heel or toe from the ground was 0.081 mm. The hilt fingers are evenly spaced, a detail to revisit for a closer camera.

## The two sentries

Set the hermitage lance 90 mm further from its bearer and the night guard's spear 69 mm further out in rig space. Changed each lean to retain elbow travel. Led the signal with the index and middle fingers, eased the last two fingers, secured the clasps and tucked the silk inside each greave. The blue shoulder fins now sit in separate sockets with two rims. At 401 samples per loop, lateral displacement at the ferrules stayed under 0.09 mm and vertical error under 0.08 mm. Maximum wrist angle was 12.3 degrees. No inverted elbow, wrist, palm or finger triangles were detected.
