# Sita in Mithila

Chapter I uses one face through the conversations, the assembly, the breaking of the bow and the wedding. The court and bridal costumes have separate bodies and share the same expression library. This pass starts from the Chapter I release at `d29224b`.

## Visual references

No historical likeness is known. The design interprets descriptions and art from different periods.

- In [Sundara Kanda 15](https://valmikiramayan.net/utf8/sundara/sarga15/sundarasans15.htm), the description of Sita informed the curve of the cheeks, long eyes, eyebrows and colour of her lips.
- [Raja Ravi Varma’s Sita Swayamvar](https://artsandculture.google.com/asset/sita-swayamvar-raja-ravi-varma/BwFb9d-zrT9DZA) informed the stance, draped silk and flower details.
- [The Marriage Ceremony of Rama and Sita](https://artsandculture.google.com/asset/the-marriage-ceremony-of-rama-and-sita/oAFbpv8EfEOuHg) guided the red veil and wedding palette.
- [Sita as Goddess](https://artsandculture.google.com/asset/IwFEwS5mZJZdBQ) was a reference for the silhouette of the head and the jewellery.

The small flower on the left side of the nose is an artistic choice. All references stayed outside the game assets.

## Authoring

Use the environment from [the figure notes](mithila-figures.md). Run from the repository root with the Python paths for `tools/mithila/figure`, `tools/mithila/cast` and `tools/mithila/river` available. The authoring tool reads the original meshes from Git at the revision recorded in `videha.py`. Keep that history available when regenerating them.

1. Run `python tools/mithila/figure/videha.py`. It applies `vaidehi.py` to both costumes and to the rest face and all 28 moving face shapes. The gold setting follows a triangle on the nose through each expression. The earring pivots, inverse bind matrices and jasmine weights move with the portrait and braid.
2. Run `./tools/mithila/figure/bake.ps1 -Roles sita` to regenerate both shadow meshes and the expression scene. The face shader recognises the new setting from its UV range. Deploy the mesh, expression scene and shader together.
3. For lighting, run `tools/mithila/cast/contact_poses.gd` with the staged Godot project and user arguments `sita janaka,wedding <absolute-path-to-tools/cache/cast16/sita-poses.json>`. The two offline lighting commands below write the contact maps. They take longer than the mesh export.

```powershell
python tools/mithila/cast/face_light.py --head sita-portrait.glb --body promise-videha.glb --output sita-scatter.webp --size 1536 --rays 2048
python tools/mithila/cast/body_light.py --role sita --head sita-portrait.glb --source promise-videha.glb --output sita-contact.webp --size 1152 --rays 384
```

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
