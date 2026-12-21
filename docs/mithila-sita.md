# Sita in Mithila

Chapter I uses one face through the conversations, the assembly, the breaking of the bow and the wedding. The court and bridal costumes have separate bodies and share the same expression library. This pass starts from the Chapter I release at `d29224b`.

## Visual references

No historical likeness is known. The design interprets descriptions and art from different periods.

- In [Sundara Kanda 15](https://valmikiramayan.net/utf8/sundara/sarga15/sundarasans15.htm), the description of Sita informed the curve of the cheeks, long eyes, eyebrows and colour of her lips.
- [Raja Ravi Varma’s Sita Swayamvar](https://artsandculture.google.com/asset/sita-swayamvar-raja-ravi-varma/BwFb9d-zrT9DZA) informed the stance, draped silk and flower details.
- [The Marriage Ceremony of Rama and Sita](https://artsandculture.google.com/asset/the-marriage-ceremony-of-rama-and-sita/oAFbpv8EfEOuHg) guided the red veil and wedding palette.
- [Sita as Goddess](https://artsandculture.google.com/asset/IwFEwS5mZJZdBQ) was a reference for the silhouette of the head and the jewellery.

The small flower on the left side of the nose, the bridal ring and the pearl chain are artistic choices. All references stayed outside the game assets. In [Ayodhya Kanda 39](https://sanskritdocuments.org/sites/valmikiramayan/ayodhya/sarga39/ayodhya_39_prose.htm), Dasharatha arranges clothing and ornaments for Sita. Her journey costume keeps some jewellery and uses a simpler ochre weave. The colour is an art direction choice.

## Current meshes and lighting

The same face appears in the court, the wedding, Ayodhya and the forest. The court and wedding bodies have different garlands and ornaments. The eight additional calf controls in each garment join the moving waist to the hem. In `sari.gd`, the knee, calf, heel and toes drive different parts of the cloth. The side facing the next footfall opens first. Costume parameters in `performer.gd` and `kosala/wardrobe.gd` control length, front pleats, border and the cut at rest. The festival visitors use separate, simpler meshes.

The finished game reads the exported assets directly. To reproduce them, use the environment in [the figure notes](mithila-figures.md) and run from the repository root. Preserve Git revision `0ebe9ff5bb2e0f362b19b61148191e84d3cd8421`, the source for the current pass. Running the earlier `videha.py` export on its own overwrites the new fit.

1. Run `./tools/mithila/figure/rebuild_cast.ps1` to regenerate the cast. It runs `finish_cast.py` with `lotus_silk.py` for the garment and jewellery work, then `lotus_portrait.py` for the face and its 28 expressions. It also rebuilds the browser expression library, shadow meshes, visitors and palace ornaments.
2. Run `./tools/mithila/figure/check_silk.ps1` to replay the listening, speech and interrupted lines at six frame rates. The script records the expression weights after the final pose. It checks the added triangles for inversions and probes the ring for contact against the animated cheek. The tests cover the sampled performances.
3. To regenerate directional light and contact after changing the meshes, run `./tools/mithila/figure/check_silk.ps1 -BakeLight -SkipMotion`. The full-resolution lighting pass uses the offline ray tracer and can take over an hour. Sita uses a 1536-pixel face map and 1280-pixel body map. Malini uses 1280 and 1152. Only the finished textures ship.

## Rehearsal and checks

`sita_phrases.gd` adds neck, shoulder and expression changes timed to individual lines. Each cue is consumed once. The underlying spoken gesture and listening pose are restored before another pose is sampled. Her hands remain on the paired animation during the wedding handoff.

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
