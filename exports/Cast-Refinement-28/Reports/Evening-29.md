# 29 December 2026 · Cast review

## Decision

Keep the revised cast in the Godot studio. Campaign integration remains on hold until the full cast clears the requested thresholds and the owner approves. The scores record a visual judgement of three specific frames per model. They do not establish campaign quality, animation quality at every angle or web performance.

| Studio entries | Target per view | Cleared | Open |
| --- | ---: | ---: | ---: |
| Lead designs and variants | 9.5 | 4 of 90 | 86 |
| Supporting designs and animals | 9.0 | 20 of 111 | 91 |
| Total | | 24 of 201 | 177 |

Costumes and alternate forms occupy separate rows. The lowest of the three scores determines eligibility. The [roster](Review.csv) includes every view score and an individual critique. [Evening.json](Evening.json) names each qualifying frame. [Proportions-29.md](Proportions-29.md) and [Wind-29.md](Wind-29.md) describe the anatomy, costume and motion work.

## Owner feedback and next fitting

Preserve the accepted faces. Start with the following open studies. The references to seconds use the studio clips.

1. **Lakshmana**. The waist now supports the spread of the shoulders. The left elbow looks angular in front view at 0.15 s. During the 4.131 s sword guard inspect the curl of the free fingers from his right, the outer cuff from his left, then the folds under the belt. Keep the sword grip and planted feet.
2. **Rama**. Both hands follow the bow and string. With the arrow drawn at 4.32 s, watch the short fold behind the right arm and the left thumb against the wrapping from both sides. Check that the quiver lower strap reads clearly from the bow side. Soften the hairline and heel.
3. **Sita**. Both hands now support the lotus tray. From the front at 0.15 s the upper sleeves still flare away from the torso. At 4.52 s round the sleeve junctions, soften the dark neckline and let the veil fall closer to her back. Retain the wrist volume, tray contacts and continuous gold border.
4. The vanara shoulder study cleared the three-view target after the arm, shoulder, bead and wrist work. At extreme side angles the mace can cover the face and the tail can overlap the shoulder. Recheck framing when the campaign cameras are available.

Then work through the other lead designs. The open queue starts with the owner feedback above, then the lowest-scoring entries. Shatrughna needs a softer lower lip and hair at the collar. Ahalya's outer pleat still lifts away from her body. Inspect Dasharatha's lowered hand and fine beard hairs. For Ravana, seat the shoulder cup and tuck the lower sash. For Kumbhakarna, pose the free hand and add a familiar object for scale.

## Additional angles and measurements

In addition to the scored frames I inspected 36 front and side shots of twelve designs. These are local diagnostics under `tools/cache/cast-review28/Dec29`. The folders are `turnStudyEnd29`, `vanaraEnd29` and `artnotesEnd29`. The first two sets use a front view at 0.15 s and profiles at 76 degrees either side at the second scored time. The third uses a front view and 55 degrees either side at the second scored time.

The same directory contains `final-figures.csv` from `balance.py --armour`. It measures 462 poses across the 154 compatible human rigs. The shoulder measurement includes the upper arm. Blouse and armour measurements include fabric or plates. Compare like materials in comparable poses. These numbers help locate issues, and do not define ideal anatomy.

- The largest sampled wrist bend was Mandodari's right wrist at 54.35 degrees in the 4.69 s shot. At 2.55 s the lower hand also turns sharply from the forearm across her waist. The gold edge of the veil appears to rise behind the other wrist. Move the elbow towards the ribs, let the palm follow the abdomen and keep the upper hand on the pleat.
- Wedding Rama's right wrist reaches 51.56 degrees at 6.45 s. The prayer gesture explains much of that angle. Keep the palms together and ease the elbow and cuff first. Reduce the hard corner on the outside of the right shoulder. The separate `gestureCheck29` folder has front and oblique detail shots of both poses at 4.69 s and 6.45 s.
- The largest blouse spans relative to waist width occur in the coronation, courtyard and forest variants of Sita. In the lamp view flatten the raised shoulder beads. Keep the jasmine string clear of the chest. In the fruit offering relax the collar and soften the sleeve cap. Recheck the different loads in both hands.

## Evidence and recovery

The final full-library pass loaded 201 GLBs, selected all three camera positions at the recorded animation times, advanced the motion and checked orbit. The glTF validator reported zero errors and zero warnings. The snapshot matched all GLB hashes and all 603 current PNGs. All 201 model files and 603 frame files have different hashes from the preserved 28 December records. File changes alone do not count as visual approval.

On the studio machine, open `exports/Cast-Refinement-28/index.html` for 72 qualifying views and animated GLB links. The portable `Evening-2026-12-29.zip` at the same location contains one selected picture per passing entry and an offline viewer. Both editions passed offline checks at six viewport widths. The dated records are in `Reports/2026-12-29`. The images, generated models, review cache and ZIP stay local. Git carries the studio source, inputs, credits and review history. A fresh checkout requires the local prerequisites in [Workflow.md](Workflow.md). The original SS3 work and the prior evening archive remain separate.
