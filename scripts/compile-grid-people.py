"""Bake Rocketbox characters converted from FBX with Assimp glb2.
Usage: python scripts/compile-grid-people.py <folder of converted GLBs and original TGA maps>
For the roadside cast pass --street, then run bake-street-life.mjs on that folder.
Requires Pillow and NumPy. Source and license are linked in public/credits.html.
"""
import io
import json
from pathlib import Path, PureWindowsPath
import struct
import sys

import numpy as np
from PIL import Image

source = Path(sys.argv[1])
output = Path(__file__).resolve().parents[1] / "src" / "models"
crew = "--crew" in sys.argv[2:]
getaway = "--getaway" in sys.argv[2:]
hotel = "--hotel" in sys.argv[2:]
street = "--street" in sys.argv[2:] or crew or getaway or hotel
if street:
    output = source / "staging"
output.mkdir(parents=True, exist_ok=True)
components = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
dimensions = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def getaway_wardrobe(image, actor):
    # Re-dye only the original woven fabric islands. The source weave, seams,
    # buttons, leather, hands and face textures retain the artist's modelling.
    colors = np.asarray(image, dtype=float) / 255
    r,g,b = colors[:,:,0],colors[:,:,1],colors[:,:,2]
    y,x = np.ogrid[:image.height,:image.width]
    x,y = x/image.width,y/image.height
    luma = .26*r+.57*g+.17*b
    def dye(mask, tone, lift=0):
        value = luma[mask,None]
        colors[mask] = np.clip(value*np.asarray(tone)+lift,0,1)
    if actor == "courier":
        coat = (y<.835) & (b<=r*1.04) & (g>r*.86) & (r>b*.98) & (luma>.025)
        shirt = (x>.32)&(x<.68)&(y>.42)&(y<.90)&(r>g*1.16)&(g>b*1.08)
        dye(coat,[.84,1.34,1.10],.016);dye(shirt,[1.71,1.71,1.65],.056)
    else:
        knit = (((y>.29)&(y<.49)) | ((x>.336)&(x<.656)&(y<.91))) & (r>g*1.03)&(g>b*1.04)&(r<g*1.38)
        pants = ((x<.30)|(x>.705))&(y>.53)&(luma<.26)
        dye(knit,[.68,.93,1.16],.017);dye(pants,[1.48,1.44,1.32],.060)
    return Image.fromarray(np.uint8(colors*255))

def convert(filename, name):
    raw = (source / (filename + ".glb")).read_bytes()
    chunk = struct.unpack_from("<I", raw, 12)[0]
    original = json.loads(raw[20:20 + chunk])
    binary = raw[28 + chunk:]
    data = {k: original[k] for k in ("nodes", "skins", "scenes", "scene")}
    data.update(asset={"version": "2.0", "copyright": "Microsoft Rocketbox, MIT"}, meshes=[], images=[],
                textures=[], materials=[], bufferViews=[], accessors=[])
    packed = bytearray()

    def store(content, target=None):
        packed.extend(b"\0" * (-len(packed) % 4))
        view = dict(buffer=0, byteOffset=len(packed), byteLength=len(content))
        if target:
            view["target"] = target
        data["bufferViews"].append(view)
        packed.extend(content)
        return len(data["bufferViews"]) - 1

    def array(idx):
        acc = original["accessors"][idx]
        view = original["bufferViews"][acc["bufferView"]]
        dtype = np.dtype(components[acc["componentType"]])
        width = dimensions[acc["type"]]
        return np.ndarray((acc["count"], width), dtype=dtype, buffer=binary,
                          offset=view.get("byteOffset", 0) + acc.get("byteOffset", 0),
                          strides=(view.get("byteStride", width * dtype.itemsize), dtype.itemsize))

    def accessor(values, ctype, shape, target=None, bounds=False, normalized=False):
        values = np.ascontiguousarray(values, dtype=components[ctype])
        acc = dict(bufferView=store(values.tobytes(), target), componentType=ctype, type=shape, count=len(values))
        if bounds:
            acc.update(min=values.min(axis=0).tolist(), max=values.max(axis=0).tolist())
        if normalized:
            acc["normalized"] = True
        data["accessors"].append(acc)
        return len(data["accessors"]) - 1

    for skin in data["skins"]:
        skin["inverseBindMatrices"] = accessor(array(skin["inverseBindMatrices"]), 5126, "MAT4")
    # FBX geometric translations affect mesh vertices, not skeleton bind poses.
    # glTF skinning bypasses the mesh node transform. Bake the offset into its
    # vertices before welding or the affected character collapses when posed.
    translations = {}
    for node in data["nodes"]:
        if not node.get("name", "").endswith("_$AssimpFbx$_GeometricTranslation") or "translation" not in node:
            continue
        children = (data["nodes"][child] for child in node.get("children", []))
        meshes = [child["mesh"] for child in children if "mesh" in child]
        if meshes:
            offset = np.array(node.pop("translation"), dtype="<f4")
            translations.update((index, offset) for index in meshes)
    for mesh_idx, mesh in enumerate(original["meshes"]):
        prims = []
        for primitive in mesh["primitives"]:
            material = original["materials"][primitive["material"]]
            label = material["name"]
            # The driver wears the short cut already painted onto his scalp.
            if name == "commuter" and label == "m014_opacity":
                continue
            if "pistol" in label:
                continue
            idx = material["pbrMetallicRoughness"]["baseColorTexture"]["index"]
            img = original["images"][original["textures"][idx]["source"]]
            bitmap = Image.open(source / PureWindowsPath(img["uri"]).name)
            alpha = "opacity" in label
            bitmap = bitmap.convert("RGBA" if alpha else "RGB")
            if getaway and "_body_" in PureWindowsPath(img["uri"]).name:
                bitmap = getaway_wardrobe(bitmap, name)
            side = 1024 if getaway else 512 if crew or not street else 256
            bitmap.thumbnail((side, side), Image.Resampling.LANCZOS)
            encoded = io.BytesIO()
            bitmap.save(encoded, "PNG" if alpha else "JPEG", quality=84, optimize=True)
            idx = len(data["materials"])
            data["images"].append(dict(mimeType="image/png" if alpha else "image/jpeg",
                                       bufferView=store(encoded.getvalue())))
            data["textures"].append({"source": len(data["images"])-1})
            appearance = dict(name=label, pbrMetallicRoughness=dict(
                baseColorTexture={"index": len(data["textures"])-1}, metallicFactor=0, roughnessFactor=.83))
            if getaway and not alpha:
                normal_file = source / PureWindowsPath(img["uri"]).name.replace("_color.","_normal.")
                if normal_file.is_file():
                    detail = Image.open(normal_file).convert("RGB")
                    detail.thumbnail((1024,1024),Image.Resampling.LANCZOS)
                    normal_bytes = io.BytesIO()
                    detail.save(normal_bytes,"JPEG",quality=90)
                    normal_image = len(data["images"])
                    data["images"].append(dict(mimeType="image/jpeg",bufferView=store(normal_bytes.getvalue())))
                    appearance["normalTexture"] = {"index":len(data["textures"]),"scale":.44}
                    data["textures"].append({"source":normal_image})
            if alpha:
                # The short black bob has an opaque base. Its back-facing
                # fringe cards produce bright strips against the dark hair.
                short_bob = label == "f003_opacity"
                appearance.update(alphaMode="MASK", alphaCutoff=.20 if short_bob else .36, doubleSided=not short_bob)
            data["materials"].append(appearance)

            attrs = {k: array(v) for k, v in primitive["attributes"].items() if k != "COLOR_0"}
            if mesh_idx in translations:
                attrs["POSITION"] = attrs["POSITION"] + translations[mesh_idx]
            # Assimp's FBX importer splits corners. Weld only complete matching
            # vertices so normal seams, UV islands and skin weights all survive.
            keys = np.ascontiguousarray(np.hstack([v.copy().view("u1") for v in attrs.values()]))
            _, keep, remap = np.unique(keys, axis=0, return_index=True, return_inverse=True)
            attributes = {}
            for k, v in attrs.items():
                spec = original["accessors"][primitive["attributes"][k]]
                values = v[keep]
                component = 5121 if k == "JOINTS_0" else spec["componentType"]
                attributes[k] = accessor(values, component, spec["type"], 34962, k == "POSITION")
            indices = remap.ravel()[array(primitive["indices"]).ravel()]
            prims.append(dict(attributes=attributes, indices=accessor(indices, 5123, "SCALAR", 34963), material=idx))
        data["meshes"].append(dict(name=mesh.get("name", name), primitives=prims))
    data["buffers"] = [dict(byteLength=len(packed))]
    manifest = json.dumps(data, separators=(",", ":")).encode()
    manifest += b" " * (-len(manifest) % 4)
    packed.extend(b"\0" * (-len(packed) % 4))
    target = output / (name + ".glb")
    target.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(manifest) + len(packed),
                                   len(manifest), 0x4e4f534a) + manifest
                       + struct.pack("<II", len(packed), 0x004e4942) + packed)
    print(target.name, target.stat().st_size, "bytes")


if hotel:
    convert("Business_Male_05", "marlow-porter")
elif getaway:
    convert("Male_Adult_07","courier")
    convert("Female_Adult_09","lookout")
elif crew:
    for original, actor in [("07", "mira"), ("14", "vega"), ("04", "hana"), ("03", "sable"), ("09", "jules"), ("15", "noor")]:
        convert("Female_Adult_" + original, actor)
elif street:
    for original, actor in [("Chef_Female_01", "vendor"), ("Female_Adult_04", "pedestrian"),
                            ("Male_Adult_08", "commuter"), ("Dog_Beagle_01", "beagle")]:
        convert(original, actor)
else:
    convert("Sports_Female_02", "starter")
    convert("Police_Male_04", "officer")
