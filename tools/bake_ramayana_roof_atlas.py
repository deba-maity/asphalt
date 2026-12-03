"""Batch the Normal rooftop materials into one tiled sheet and a few cullable street sections."""
from pathlib import Path
import math
import numpy as np
from PIL import Image
from compile_performance_assets import Builder, ROOT, Source

SETS = ROOT / "ramayana/sets"
TILE = 384
PAD = 8


def linear(rgb):
    return np.where(rgb <= .04045, rgb / 12.92, ((rgb + .055) / 1.055) ** 2.4)


def srgb(rgb):
    return np.where(rgb <= .0031308, 12.92 * rgb, 1.055 * np.maximum(rgb, 0.) ** (1. / 2.4) - .055)


def main():
    src = Source(SETS / "lanka.glb")
    materials = src.doc["materials"]
    if len(materials) != 16:
        raise ValueError("The rooftop atlas contains sixteen independent swatches")
    atlas = np.empty((TILE * 4, TILE * 4, 3), np.uint8)
    width = TILE - 2 * PAD
    for idx, m in enumerate(materials):
        pbr = m["pbrMetallicRoughness"]
        tex = np.ones((width, width, 3), dtype=float)
        if "baseColorTexture" in pbr:
            ti = pbr["baseColorTexture"]["index"]
            path = SETS / src.doc["images"][src.doc["textures"][ti]["source"]]["uri"]
            im = Image.open(path).convert("RGB").resize((width, width), Image.Resampling.LANCZOS)
            tex = linear(np.asarray(im, dtype=float) / 255.)
        dye = np.array(pbr.get("baseColorFactor", [1., 1., 1., 1.])[:3])
        if m["name"] == "Tiles":
            n = np.asarray(Image.open(SETS / "roof-tiles-normal.webp").convert("RGB").resize((width, width)), dtype=float) / 127.5 - 1
            tex *= np.clip(.99 + .19 * n[:, :, 0] - .16 * n[:, :, 1], .73, 1.24)[:, :, None]
        patch = np.uint8(np.clip(srgb(tex * dye) * 255., 0, 255))
        y, x = (idx // 4) * TILE, (idx % 4) * TILE
        atlas[y:y+TILE, x:x+TILE] = np.pad(patch, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="wrap")
    Image.fromarray(atlas).save(SETS / "lanka-street.webp", quality=93, method=4)

    regions = {}
    for mesh in src.doc["meshes"]:
        for prim in mesh["primitives"]:
            attr = prim["attributes"]
            p, n = src.array(attr["POSITION"]), src.array(attr["NORMAL"])
            uv = src.array(attr["TEXCOORD_0"])
            colors = src.array(attr["COLOR_0"])[:, :3] if "COLOR_0" in attr else np.ones_like(p)
            faces = src.array(prim["indices"]).reshape(-1, 3)
            mids = p[faces].mean(axis=1)
            # Each band is broad enough to keep the number of draws small. Whole rear sections are culled.
            zones = np.floor((mids[:, 2] + 17.) / 18.).astype(int)
            material = int(prim["material"])
            for zone in np.unique(zones):
                selected, indices = np.unique(faces[zones == zone].ravel(), return_inverse=True)
                region = regions.setdefault(int(zone), [[], [], [], [], [], []])
                offset = sum(len(v) for v in region[0])
                traits = np.tile([material + .5, 0.], (len(selected), 1))
                for bucket, values in zip(region, [p[selected], n[selected], uv[selected], traits,
                        colors[selected], indices + offset]):
                    bucket.append(values)
    b = Builder()
    b.doc["asset"]["generator"] = "The Bow and the Bough: Lanka brick, lime and copper"
    b.doc.update(materials=[{"name": "BakedStreet"}], meshes=[], nodes=[], scenes=[{"nodes": []}], scene=0)
    for zone, blocks in sorted(regions.items()):
        p, n, uv, traits, colors, indices = [np.concatenate(block) for block in blocks]
        # TEXCOORD_1 addresses a swatch. UV0 preserves the original repeating cloth, brick and copper scale.
        primitive = {"material": 0, "indices": b.array(indices, "SCALAR", 5125 if len(p) > 65535 else 5123),
                     "attributes": {"POSITION": b.array(p), "NORMAL": b.array(n), "TEXCOORD_0": b.array(uv),
                                    "TEXCOORD_1": b.array(traits), "COLOR_0": b.array(colors)}}
        stem = "RoofBand" + str(zone + 16)
        idx = len(b.doc["meshes"])
        b.doc["nodes"].append({"name": stem, "mesh": idx})
        b.doc["scenes"][0]["nodes"].append(idx)
        b.doc["meshes"].append({"name": stem, "primitives": [primitive]})
    b.write(SETS / "lanka-street.glb")


if __name__ == "__main__":
    main()
