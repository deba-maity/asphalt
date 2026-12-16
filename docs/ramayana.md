# The Bow and the Bough

An original single-player Ramayana action-adventure. Begin in Mithila for the campaign, choose **Play the golden deer** to enter at Sita’s sighting, or choose **Lanka rooftop trial** for Hanuman’s separate traversal course. Continue journey restores the campaign scene and the most recent forest sign. Chapter replay and the two shortcuts have their own in-session retry points.

## Full campaign proposal

The [standalone Mithila chapter](mithila-chapter-one.md) runs from the road to the wedding. An [automated touch playthrough](mithila-cast.md) took 56 minutes 7 seconds. [Play Chapter 1 in your browser](https://deba-maity.github.io/asphalt/ramayana/).

The earlier three-chapter campaign takes about 6 minutes 3 seconds in an automated run with normal dialogue. The original [Mithila preview](mithila-preview.md) covers its shorter version of Chapter 1 in about 1 minute 29 seconds.

The [full campaign plan](ramayana-campaign-plan.md) proposes ten chapters from Mithila to the homecoming in Ayodhya. It budgets 7 hours 30 minutes of required play and an hour of skippable scenes. It also covers touch controls, browser downloads, performance tests, and a full-time production estimate. The playing guide below describes the existing three-chapter build.

## Playing

| Moment | Keyboard and mouse | Touch |
| --- | --- | --- |
| Directed scenes | Next or Space advances the dialogue. Skip scene advances to the next scene. Escape pauses. | Tap Next, Skip scene or Pause. |
| Shiva’s bow | Hold Space through the lift. Release, then hold again for the draw. | Hold Lift, release and hold Draw. |
| Following Maricha | WASD moves, Shift runs, right-drag looks and E listens. Approach the returning hoofprints to inspect them. | Drag on the left to move. A longer drag runs. Tap Listen with the other thumb. Drag in open space on the right to look. |
| The fork | Hold Space or the left mouse button. Move the mouse or use arrows to aim. Release when the sight is over the deer during its pause. | Hold Draw or touch the open right side. Drag to aim and release to loose the arrow. A second thumb can steer with the left stick. |
| The rooftops | Approach a roof edge. Hold Space to gather, then release to leap. Press Space on a catch to climb. | Move with the left thumb. Hold and release Leap with the other. Tap Climb to recover from a short landing. |

Normal at 30 FPS is the starting profile. Display and sound also offers High, Extreme, 60 FPS, adaptive resolution and volume. Lowering 3D resolution preserves the resolution of type, captions, buttons and the sight. The title and pause pages target 20 FPS. Losing focus pauses the scene and lowers the cap to 5 FPS.

## The three chapters

**Mithila.** The road dialogue follows Vishvamitra’s journey with the brothers to Janaka’s sacrifice. The lift and draw take their dramatic turn from the breaking of Shiva’s bow. At the wedding the court falls quiet. Rama and Sita wear ceremonial silk and fitted flower garlands beside the fire. [Bala Kanda 67](https://valmikiramayan.net/utf8/baala/sarga67/balaroman67.htm) · [Bala Kanda 73](https://valmikiramayan.net/utf8/baala/sarga73/balaroman73.htm)

**Ayodhya and exile.** Kaikeyi calls for her boons, Rama accepts exile, and Sita and Lakshmana decide to accompany him. At Chitrakuta, Bharata brings his hands together under the wooden sandals he will take back to govern in Rama’s name. The years of exile pass in a sequence of forest scenes. [Ayodhya Kanda](https://valmikiramayan.net/ayodhya/ayodhya_contents.htm) · [The sandals, sarga 112](https://www.valmikiramayan.net/ayodhya/sarga112/ayodhyaitrans112.htm)

**Panchavati.** The campaign follows the consequences of Janasthana, Ravana’s coercion of Maricha, the deer, the cry and Sita’s abduction. Jatayu intervenes and lives long enough to tell the brothers which way Ravana flew. The grove, dialogue and movement are original staging of those events. [Aranya Kanda, particularly sargas 35–52 and 67–68](https://www.valmikiramayan.net/aranya/aranya_contents.htm)

## Animation and rendering

Rama’s draw, ceremonial lift and examination of the prints use baked, retargeted skeletal tracks. The left hand anchors the bow. The right hand follows the quiver, string and cheek, with a separate release and recovery. A pose-specific shoulder correction preserves volume at full draw. The garment folds use baked joints. Heel and toe trajectories determine locomotion phase and contact sounds.

Hanuman uses separate gather, leap, reach, vault and loping motion. The high route computes hand contact from the animated palms. The fire sheets reuse a bounded pool around the foreground route. Cutscenes stream original speech, music and environmental sound. Selected conversations combine timed facial motion and animated actors with original environment plates. The remaining narrated scenes use illustrated compositions with depth and camera movement. Jatayu has an articulated wing and feather rig for the confrontation above the forest.

Rama touches the dry print and the stream bed with his index finger. The print is a pair of cloven impressions. A ripple starts at his hand when he reaches the water. Bharata’s palms support separate carved wooden sandals, with his thumbs outside the soles. His costume and the other court costumes carry baked contact shading and shoulder adjustments for the dialogue poses.

Watch the actual woodland shot, landing and vault at normal speed and at 0.4× in the [motion study](../exports/Ramayana/Motion-study.mp4). The [session report](ramayana-session.md) gives the measured frame times, temperatures, test conditions and build identifiers.

![Kaikeyi in the court, Sita at the hermitage, Rama drawing the bow and Hanuman reaching a rooftop](evidence/ramayana/story-and-play.webp)

The in-game credits include asset and engine notices. Source records and the clip-by-clip audit are in `source_assets/ramayana-*.json`. The Godot project is in `ramayana/`.
