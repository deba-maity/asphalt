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

The geometry tests use the animated bone matrices from Godot. They check the signed area of every skin triangle against its moving normals. The final greeting was retested on all changed joint frames and every triangle affected by the last thumb corrections, including the rest of the chapter. The final set covers 103,707 poses for Rama and 65,521 for Lakshmana at 20, 24, 30, 45, 60, 90 and 120 Hz. No reversed skin triangles remained in that set. This test cannot detect all possible intersections between different surfaces.

A separate hand test found no collisions between Lakshmana's two hands, or between his thumbs and palms, in 1,908 samples of the greeting. In the close part of the gesture the nearest vertices were a median 1 mm apart. The moving lower hoops cleared his cheeks in 16,381 samples. A sampled check of Rama’s hands detected a brief touch against his prayer beads during the bow draw.

Across six speech rates from 20 through 90 Hz, the 31 lines for Rama and 17 for Lakshmana passed the recorded lip closure and interruption checks. At 60 Hz the largest difference between the browser and desktop expression geometry was 0.016 mm for Rama and 0.021 mm for Lakshmana. Both pairs of eyes closed over the corneas. The comparison measures vertex animation. Screen appearance and device performance require separate tests.