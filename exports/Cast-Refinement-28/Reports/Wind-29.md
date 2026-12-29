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
