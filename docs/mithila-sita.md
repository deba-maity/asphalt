# Sita in Mithila

The [25 December SS3 workflow](sita-ss3-workflow.md) preserves the **Quiet Moment** preview, rated **8.5/10** by Debajyothi. It includes the five camera and pose presets and instructions for recovering the separate preview build. Follow the [campaign priorities](../README.md#campaign-priorities) before starting another character pass.

Chapter I uses one face through the conversations, the assembly, the breaking of the bow and the wedding. The court and bridal costumes have separate bodies and share the same expression library.

## Visual references

No historical likeness is known. The design interprets descriptions and art from different periods.

- In [Sundara Kanda 15](https://valmikiramayan.net/utf8/sundara/sarga15/sundarasans15.htm), the description of Sita informed the curve of the cheeks, long eyes, eyebrows and colour of her lips.
- [Raja Ravi Varma’s Sita Swayamvar](https://artsandculture.google.com/asset/sita-swayamvar-raja-ravi-varma/BwFb9d-zrT9DZA) informed the stance, draped silk and flower details.
- [The Marriage Ceremony of Rama and Sita](https://artsandculture.google.com/asset/the-marriage-ceremony-of-rama-and-sita/oAFbpv8EfEOuHg) guided the red veil and wedding palette.
- [Sita as Goddess](https://artsandculture.google.com/asset/IwFEwS5mZJZdBQ) was a reference for the silhouette of the head and the jewellery.

The small flower on the left side of the nose, the bridal ring and the pearl chain are artistic choices. All references stayed outside the game assets. In [Ayodhya Kanda 39](https://sanskritdocuments.org/sites/valmikiramayan/ayodhya/sarga39/ayodhya_39_prose.htm), Dasharatha arranges clothing and ornaments for Sita. Her journey costume keeps some jewellery and uses a simpler ochre weave. The colour is an art direction choice.

### Screen references for the wedding

I reviewed [a wedding still from the 1987 Ramayan](https://www.imdb.com/title/tt8976984/), the [Swayamvar still from Siya Ke Ram](https://watch.plex.tv/show/siya-ke-ram/season/3/episode/14) and its [bridal close-up](https://www.imdb.com/title/tt9605750/). The red bindi has space beneath the centre part, the veil rests close to the temples and the pearl strands follow the collar. A [short exchange from Siya Ke Ram](https://tenor.com/view/siya-ke-ram-siya-sita-devi-sita-mata-sita-gif-18296414) and a [reaction from Shrimad Ramayan](https://tenor.com/view/shrimad-ramayan-ram-sita-ram-siya-prachi-bansal-sujay-reu-gif-2482821597646509736) helped with posture and the slight head tilt as the listener responds. The game uses the original rig and costume.

## Current meshes and lighting

The same face appears in the court, the wedding, Ayodhya and the forest. The court and wedding bodies have different garlands and ornaments. The eight additional calf controls in each garment join the moving waist to the hem. In `sari.gd`, the knee, calf, heel and toes drive different parts of the cloth. The side facing the next footfall opens first. Costume parameters in `performer.gd` and `kosala/wardrobe.gd` control length, front pleats, border and the cut at rest. The festival visitors use separate, simpler meshes.

The game reads the exported assets directly. The [rebuild recipe](mithila-rebuild.md#sita) lists the clean inputs for the face and both costumes. A general cast rebuild overwrites the fitted models.

1. Use the [Vaidehi recipe](mithila-rebuild.md#sita). The game samples the independent Blender sculpt at 18,999 points. The complete portrait contains 24,195 vertices including the UV cut, throat, ears, eyes, mouth and ornament. It has 28 shape keys under the existing channel names. The brow and lip pigment travels with the surface, and the tapered lashes follow the two moving lid margins. Keep the fitted body files from the same source revision.
2. Run `./tools/mithila/figure/check_silk.ps1` to compare the Windows and Web meshes, UVs and all 28 expression displacements. The test then captures Sita listening, speaking and stopping mid-line at six frame rates. It verifies the fitted surface against the Blender samples, the costume joins, lip separation, blink closure, triangle orientation and moving nose ring. These checks cover the sampled performances.
3. To regenerate directional light and contact after changing the meshes, run `./tools/mithila/figure/check_silk.ps1 -BakeLight -SkipMotion -SitaOnly`. The full-resolution lighting pass uses the offline ray tracer and can take over an hour. Sita uses a 1536-pixel face map and 1280-pixel body map. Only the finished textures ship.

## Rehearsal and checks

`sita_phrases.gd` adds neck, shoulder and expression changes timed to individual lines. Each cue is consumed once. The underlying spoken gesture and listening pose are restored before another pose is sampled. Her hands remain on the paired animation during the wedding handoff.

The first comparison is the reaction to Rama at `wedding-3:scene:980`. The second is the invitation at `wedding-4:scene:1050`. The resting wrist follows the forearm while the fingers open in sequence. Check the joined hands at `wedding-8:scene:2440` to confirm that the invitation pose has released. Review the same face in daylight at `court-1:scene:3000`. For comparisons, retain the capture order, resolution and quality. The sampler waits in real time after selecting each line. Its clock can differ from the scene clock during first load or a slow frame. Beat 3 cuts from Rama to Sita when the scene clock reaches 1.27 seconds. If the first capture still shows Rama, include `wedding-3:scene:1430` and `wedding-3:scene:2260` to check her nod and return glance. Fire and falling petals can differ between runs.

```powershell
node tools/mithila/promise/sample.cjs --compact --inspect-promise --quality=2 --size=1920x1080 --shots=wedding-3:scene:980,wedding-4:scene:1050,wedding-8:scene:2440,court-1:scene:3000 --label=sita-rehearsal
```

For the narrow landscape test, repeat with `--size=915x412 --touch --quality=0` and a different label. Check that the opening palm stays clear of the flame, that her eyes meet Rama’s again as the line ends and that neither gesture covers the subtitle.

Use the capture scripts as Godot `--script` arguments in the staged project. After `--`, pass `sita`, an absolute output stem in `tools/cache/cast16`, `20,24,30,45,60,90`, the scenes and the optional mode. Use a separate output stem for each row.

| Capture script | Scenes | Mode | Coverage |
| --- | --- | --- | --- |
| `cast/movement.gd` | janaka,wedding | default | Costume movement |
| `cast/movement.gd` | janaka | delivery, then interrupt | Spoken gestures and stops |
| `cast/movement.gd` | wedding | circle | Procession and pivots |
| `figure/sita_listens.gd` | janaka,wedding | default | Court, bow reaction and wedding, with early cuts |
| `figure/sita_listens.gd` | janaka | delivery, then interrupt | River banner, assembly and evening conversation |

For each take run `python tools/mithila/figure/audit.py TAKE REPORT --material Skin`, choosing a fresh report name for each material. Repeat with `Choli`, `WovenBorder` and `Drape`. Run `python tools/mithila/figure/sita_pleats.py TAKE1 TAKE2 ... --stride 7` with the capture stems to check the upper panel against the blouse. This test casts rays along each row of pleats. It excludes the skirt and the free sleeves. A passing result covers the sampled directions and poses only.

For visual review, check the close-up on the river banner line about closing her eyes, the look back up at Rama after the bow breaks, the evening reply to Janaka and the nod during Rama’s promise. Watch both a complete scene and a skip to check that a gesture does not continue into a different shot.
