# Sita in Mithila

This tool imports Sita from the playable court or wedding scene for editing and optional studio rendering. The camera frames a bust. The packed Blender scene contains the complete figure, the editable armature and the fitted head with its 28 expression controls.

## Open the portrait

Each packed scene opens in the camera view with solid colours. Use F12 for the Cycles materials and studio lighting. Orbit outside the camera to see the full figure.

In the Outliner, select **01** for the armature and enable Viewport Overlays to see the bones in Pose Mode. Select **02** for the dress, veil, hair and jewellery materials. Select **03** and open Object Data Properties to edit the facial shape keys. The lighting and camera are in their own collection.

## Rebuild from the game assets

From the repository root in PowerShell, run the following command with Blender 4.5 LTS. The default executable is `tools/cache/blender/blender-4.5.16-windows-x64/blender.exe`. Pass `-BlenderPath` to use another local installation.

```powershell
./tools/mithila/figure/sita_studio/build.ps1
```

The command replaces the selected outfit’s scene and render, then checks the saved scene in a fresh background Blender process. Save any edits to the exported scene under a different name before rebuilding. The build uses four CPU threads and renders at 1280 by 1600 with up to 320 samples. There is no denoising or compositor pass.

- `-Daylight` selects the 108-bone court outfit and saves `Sita-Daylight.blend`. The default is the 111-bone bridal outfit in `Sita.blend`. Combine this switch with `-Check`, `-Preview` or `-VerifyOnly` to choose the same outfit.
- `-Preview` renders a small proof in `tools/cache/sita23/studio/proof.png`.
- `-Check` builds and verifies `tools/cache/sita23/studio/package-test/Sita.blend` without rendering or replacing the exports.
- `-VerifyOnly` checks the existing exported scene.
- `-Check -VerifyOnly` checks the temporary scene.

## Source and checks

The model inputs are `sita-portrait.glb` and either `promise-bride.glb` or `promise-videha.glb` in `ramayana/mithila/space/art`. The studio materials translate the game's UV masks, pigment and fabric maps into Cycles. They replace the real-time shaders and light sources. Each mesh records its source hash in Object Properties.

The file `witness.json` preserves sample 3263 of the `lilyface-listen` garden capture, from `chapter/WitnessSita` at 33.067 seconds. It records the expression weights and 108 bone matrices. The file `vow.json` preserves sample 17539 of the `lilyface-listen` wedding capture, from `promise/VowSita` at 25.6 seconds. It stores the original expression weights and 111 bone matrices in glTF rest space. Each matrix is twelve little-endian floats, grouped as four columns of three. The build uses the selected pose without requiring the long capture archive.

The verifier checks all bone transforms and expression weights, the portrait attachment, packed textures and the absence of linked libraries. It also compares the reopened vertex positions, triangle indices, UVs and shape keys with the import digests.
