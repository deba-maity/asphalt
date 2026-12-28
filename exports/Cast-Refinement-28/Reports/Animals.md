# Creatures and mounts

The review unit is a GLB with all three matching captures. Use Review.csv to identify the current weaknesses in each view. These figures live in this studio only. They have a mix of joint, morph and rigid-part animations. Each performance covers the review scene. Campaign locomotion, attacks and hit reactions would need separate tests after approval.

- The great birds use sky.py and quills.py. Keep the asymmetric feathering and wing extension targets. Small birds use aviary.py with head animation and separate wing cycles.
- For deer, chital.py remaps bodies, antlers and the fawn skeleton. The camera in Stage/portrait.gd accepts a clip name to test alternate takes. For the cattle, pasture.py builds the volumes and Stage/pasture.gdshader adds the pelt.
- Rebuild Mahout before the two elephants. howdah.py copies his full hierarchy, adds a seat pose and bends his hands to the reins. The trunk is skin-weighted and the ears move independently. The old rider is excluded by joints.py. The tusk rings follow the taper and local direction of the ivory.
- Horses use the original procession surfaces refined by joints.py, then stud.py adds groomed mane, tail, bridle, lashes and inlaid eyes. Keep the expanded orbital bone around the eye. Stage/ashva.gdshader uses the group number in UV.x.
- The small serpent uses hood.py and Stage/naga.gdshader. A continuous skinned mesh goes from the tail around the coils to the jaw with two bones through the bend. Throat markings use the longitudinal scute coordinates so they travel with the turns.
- Surasa and Simhika use abyss.py. Keep their distinct anatomy, hood or horn silhouette, and separate jaw hinges. The new water set is for visual review at the waterline, with the wave phase controlled by the shot time. Stage/tide.gdshader is a studio surface. The rest of the night studio retains the old lighting.
- Kabandha uses hollow.py with an independent moving eye under fixed lids and separate finger joints. Keep the larger studio colonnade for wide views. Stage/terror.gdshader supplies material detail for the three large creatures.
- wild.py selects the current maker. Several files retained from the original study do not run. Do not edit terrors.py or the old river.py coils for these three creatures or the small serpent.
