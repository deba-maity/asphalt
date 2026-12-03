"""Fit the Mithila ceremonial dress to Rama and Sita's existing performance skeletons."""
import math
from copy import deepcopy

import numpy as np
from PIL import Image
from compile_performance_assets import Builder, ROOT, Source

ACTORS = ROOT / "ramayana/actors"


def weave():
    # Retain the original brocade's real yarn relief in the silk, including the gold border.
    texture = np.asarray(Image.open(ACTORS / "brocade.webp").convert("RGB"), dtype=float)
    luminance = texture @ np.array([.30, .56, .14])
    grain = np.clip((luminance - np.median(luminance)) / 155, -.20, .34)
    y, x = np.indices(grain.shape)
    # Pairs of offset lotus buds repeat on the loom without a visible UV seam.
    u, v = x / grain.shape[1], y / grain.shape[0]
    hx = ((u * 8 + .5 * (np.floor(v * 8) % 2) + .5) % 1 - .5) * 2
    hy = ((v * 8 + .5) % 1 - .5) * 2
    angle = np.arctan2(hy, hx)
    radius = np.hypot(hx, hy)
    motif = np.abs(radius - (.27 + .088 * np.cos(4 * angle))) < .025
    hem = ((v < .031) | (v > .963) | ((v > .056) & (v < .065)))
    for name, base, thread in [
        ("ivory-silk", [222, 204, 166], [170, 121, 47]),
        ("vermilion-silk", [143, 39, 37], [210, 151, 66]),
    ]:
        cloth = np.where((motif | hem)[..., None], thread, base)
        image = np.uint8(np.clip(cloth * (1 + grain[..., None]), 0, 255))
        Image.fromarray(image).save(ACTORS / (name + ".webp"), quality=91)


def front_depth(triangles, x, y):
    # The garland rests on the outside of the blouse and folded shoulder cloth.
    a, b, c = triangles[:, 0], triangles[:, 1], triangles[:, 2]
    ab, ac = b - a, c - a
    denom = ab[:, 0] * ac[:, 1] - ab[:, 1] * ac[:, 0]
    valid = np.abs(denom) > 1.e-9
    d = np.where(valid, denom, 1.)
    u = ((x - a[:, 0]) * ac[:, 1] - (y - a[:, 1]) * ac[:, 0]) / d
    v = (ab[:, 0] * (y - a[:, 1]) - ab[:, 1] * (x - a[:, 0])) / d
    hit = valid & (u >= 0) & (v >= 0) & (u + v <= 1)
    z = a[:, 2] + u * ab[:, 2] + v * ac[:, 2]
    return float(z[hit].max()) if hit.any() else .099


def flowers(build, surface, names, seed):
    material = len(build.doc["materials"])
    build.doc["materials"].append({"name": "TiedFlowers", "doubleSided": True,
        "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .91}})
    points, normals, colors, indices = [], [], [], []
    rng = np.random.default_rng(seed)

    def patch(coords, shades):
        start = len(points)
        p = np.asarray(coords)
        n = np.zeros_like(p)
        for a, b, c in [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1)]:
            cross = np.cross(p[b] - p[a], p[c] - p[a])
            n[[a, b, c]] += cross
            indices.extend((start + a, start + b, start + c))
        n /= np.maximum(1.e-10, np.linalg.norm(n, axis=1))[:, None]
        points.extend(p)
        normals.extend(n)
        colors.extend(shades)

    # Resample by length so the weight of the flower strand reads consistently even at its low point.
    path = []
    for t in np.linspace(-1., 1., 121):
        x = .137 * math.sin(t * math.pi * .63)
        y = 1.245 + .313 * abs(t) ** 1.62
        path.append([x, y, front_depth(surface, x, y) + .017])
    path = np.array(path)
    for _ in range(3):
        path[1:-1, 2] = .55 * path[1:-1, 2] + .225 * (path[:-2, 2] + path[2:, 2])
    lengths = np.r_[0., np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    centers = np.stack([np.interp(np.linspace(0, lengths[-1], 49), lengths, path[:, i]) for i in range(3)], axis=1)
    for i, center in enumerate(centers):
        turn = i * 2.39996
        axis = np.array([.46 * math.sin(turn), .32 * math.sin(.7 * turn), 1.])
        axis /= np.linalg.norm(axis)
        u = np.cross([0., 1., 0.], axis); u /= np.linalg.norm(u)
        v = np.cross(axis, u)
        marigold = i % 12 in (5, 6, 7) or 22 <= i <= 26
        palette = np.array([.84, .29, .036]) if marigold else np.array([.93, .815, .575])
        for tier, count in [(0, 6), (1, 5)]:
            for petal in range(count):
                a = math.tau * petal / count + turn + .43 * tier
                radial = u * math.cos(a) + v * math.sin(a)
                side = -u * math.sin(a) + v * math.cos(a)
                length = (.019 if tier == 0 else .012) * rng.uniform(.91, 1.1)
                origin = center + axis * (.002 + .003 * tier)
                mid = origin + radial * (.55 * length) + axis * .008
                root = origin + radial * (.12 * length)
                left = origin + radial * (.70 * length) - side * (.33 * length) + axis * .003
                tip = origin + radial * length + axis * .002
                right = left + side * (.66 * length)
                patch([mid, root, left, tip, right], [palette * factor for factor in [.96, .50, .80, 1., .85]])
        if i % 3 == 0:
            # A green calyx peeks out between the white clusters.
            side = u * (1 if i % 2 else -1)
            leaf = center - axis * .003
            green = np.array([.12, .235, .065])
            patch([leaf + side * .016, leaf, leaf + side * .013 - v * .006,
                   leaf + side * .030 + v * .003, leaf + side * .013 + v * .006],
                  [green * f for f in [1., .5, .75, 1.3, .86]])
    points = np.array(points)
    w = np.clip((points[:, 1] - 1.27) / .20, .12, 1.)
    joints = np.tile([names.index("spine_03"), names.index("spine_02"), 0, 0], (len(w), 1))
    weights = np.stack([w, 1. - w, w * 0, w * 0], axis=1)
    return {"material": material, "indices": build.array(indices, "SCALAR", 5123),
            "attributes": {"POSITION": build.array(points), "NORMAL": build.array(normals),
                           "COLOR_0": build.array(colors), "JOINTS_0": build.array(joints, "VEC4", 5123),
                           "WEIGHTS_0": build.array(weights)}}


def dress(actor):
    source = Source(ACTORS / (actor + ".glb"))
    build = Builder()
    build.doc = deepcopy(source.doc)
    build.binary = bytearray(source.buffers[0])
    build.doc["asset"]["generator"] = "The Bow and the Bough: Mithila ceremonial dress"
    mesh = build.doc["meshes"][0]
    primitives = mesh["primitives"]
    materials = build.doc["materials"]
    names = [build.doc["nodes"][i]["name"] for i in build.doc["skins"][0]["joints"]]
    surface = []
    for primitive in primitives[:]:
        material = materials[primitive["material"]]
        name = material["name"]
        attr = primitive["attributes"]
        p = source.array(attr["POSITION"])
        tri = source.array(primitive["indices"]).reshape(-1, 3)
        if name in ("Skin", "Indigo", "Saffron", "Drape", "Choli"):
            faces = p[tri]
            subset = (faces[:, :, 1].max(1) > 1.20) & (faces[:, :, 1].min(1) < 1.60)
            subset &= (abs(faces[:, :, 0].mean(1)) < .21)
            surface.extend(faces[subset])
        if name in ("Leather", "Fletching"):
            primitives.remove(primitive)
        if name == "WovenGold":
            # Remove exactly the four bronze rings belonging to the slung hunting quiver.
            a = np.array([.166, 1.003, -.152]); axis = np.array([-.364, .537, -.008])
            delta = p[tri].mean(1) - a
            t = delta @ axis / (axis @ axis)
            r = np.linalg.norm(delta - t[:, None] * axis, axis=1)
            rings = np.zeros(len(tri), dtype=bool)
            for start, radius in [(.07, .057), (.18, .064), (.88, .078), (.969, .080)]:
                rings |= (abs(t - start - .0065) < .007) & (abs(r - radius) < .004)
            fixed = np.sum(source.array(attr["WEIGHTS_0"]) * (source.array(attr["JOINTS_0"]) == names.index("spine_03")), axis=1)
            rings &= (fixed[tri] > .999).all(axis=1)
            if int(rings.sum()) != 256:
                raise ValueError(f"Expected four quiver hoops, found {rings.sum()} triangles")
            primitive["indices"] = build.array(tri[~rings].ravel(), "SCALAR", 5123)
        if name in ("Indigo", "Saffron", "Drape"):
            pbr = material["pbrMetallicRoughness"]
            idx = build.doc["textures"][pbr["baseColorTexture"]["index"]]["source"]
            build.doc["images"][idx]["uri"] = ("ivory-silk" if actor == "rama" else "vermilion-silk") + ".webp"
            pbr.update(baseColorFactor=[1., .97, .87, 1.], roughnessFactor=.65)
    # The combat shoulder corrective is only used during a woodland bow draw.
    for primitive in primitives:
        primitive.pop("targets", None)
    mesh.pop("weights", None)
    mesh.get("extras", {}).pop("targetNames", None)
    for node in build.doc["nodes"]:
        node.pop("weights", None)
    primitives.append(flowers(build, np.asarray(surface), names, 29 if actor == "sita" else 37))
    build.write(ACTORS / (actor + "-wedding.glb"))


if __name__ == "__main__":
    weave()
    for actor in ("rama", "sita"):
        dress(actor)
