"""Run in background Blender to bake close-range occlusion from the posed costume, head and chin."""
import json
import math
import os
import sys
from pathlib import Path

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from compile_performance_assets import Builder, Source
from bake_ramayana_court_fit import compact_body

ACTORS = ROOT / "ramayana/actors"


def normalize(x):
    return x / np.maximum(1e-8, np.linalg.norm(x, axis=-1, keepdims=True))


def bake(name, pose):
    path = ACTORS / (name + ".glb")
    body = Source(path)
    if body.doc["asset"].get("extras", {}).get("courtOcclusion"):
        return
    mesh = body.doc["meshes"][0]
    skin = body.doc["skins"][0]
    joints = [body.doc["nodes"][j]["name"] for j in skin["joints"]]
    transforms = np.asarray([pose[n] for n in joints]).transpose(0, 2, 1)
    rest = np.linalg.inv(body.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1))
    points, triangles, surfaces = [], [], []
    count = 0
    for prim in mesh["primitives"]:
        attr = prim["attributes"]
        p = body.array(attr["POSITION"])
        j, w = body.array(attr["JOINTS_0"]), body.array(attr["WEIGHTS_0"])
        m = (transforms[j] * w[:, :, None, None]).sum(1)
        xyz = np.einsum("nij,nj->ni", m[:, :, :3], p) + m[:, :, 3]
        normal = normalize(np.einsum("nji,nj->ni", np.linalg.pinv(m[:, :, :3]), body.array(attr["NORMAL"])))
        tri = body.array(prim["indices"]).reshape(-1, 3)
        points.append(xyz)
        triangles.append(tri.astype(int) + count)
        count += len(p)
        surfaces.append((prim, xyz, normal))
    portrait = Source(ACTORS / (name.split("-")[0] + "-head.glb"))
    head = joints.index("Head")
    for section in portrait.doc["meshes"][0]["primitives"]:
        p = portrait.array(section["attributes"]["POSITION"]) + rest[head, :3, 3]
        points.append(p @ transforms[head, :, :3].T + transforms[head, :, 3])
        triangles.append(portrait.array(section["indices"]).reshape(-1, 3).astype(int) + count)
        count += len(p)
    tree = BVHTree.FromPolygons(np.concatenate(points).tolist(), np.concatenate(triangles).tolist(), all_triangles=True)
    rays = []
    for i in range(15):
        r = math.sqrt((i + .5) / 15)
        phi = i * math.pi * (3 - math.sqrt(5))
        rays.append((r * math.cos(phi), r * math.sin(phi), math.sqrt(1 - r * r)))
    b = Builder()
    b.doc = body.doc
    b.binary = bytearray(body.buffers[0])
    for prim, xyz, normals in surfaces:
        attr = prim["attributes"]
        material = body.doc["materials"][prim["material"]]["name"]
        if material not in ("Skin", "Choli", "Drape", "WovenBorder", "Indigo", "Saffron"):
            continue
        prior = body.array(attr["COLOR_0"])[:, :3] if "COLOR_0" in attr else None
        if prior is not None and material != "Skin":
            continue
        shades = np.ones(len(xyz))
        previous = {}
        for index in np.flatnonzero(xyz[:, 1] > 1.01):
            point, normal = xyz[index], normals[index]
            key = (*np.round(point, 5), *np.round(normal, 3))
            if key in previous:
                shades[index] = previous[key]
                continue
            n = Vector(normal).normalized()
            x = n.cross(Vector((0., 1., 0.)))
            if x.length < .03:
                x = n.cross(Vector((1., 0., 0.)))
            x.normalize()
            y = n.cross(x).normalized()
            origin = Vector(point) + n * .0025
            shadow = 0.
            for u, v, h in rays:
                hit, _, _, distance = tree.ray_cast(origin, x * u + y * v + n * h, .17)
                if hit is not None:
                    shadow += (1 - distance / .17) ** 1.45
            shade = max(.48, 1 - .77 * shadow / len(rays))
            previous[key] = shades[index] = shade
        if material == "Skin":
            rest_points = body.array(attr["POSITION"])
            x, y, z = rest_points.T
            throat = np.clip((y - 1.525) / .057, 0., 1.) * np.clip((.096 - abs(x)) / .035, 0., 1.)
            ambient = .95 - .095 * np.clip((y - 1.545) / .080, 0., 1.)
            shades = shades * (1 - throat) + ambient * throat
        rgb = np.repeat(shades[:, None], 3, axis=1)
        if prior is not None:
            rgb = np.minimum(prior, rgb)
        attr["COLOR_0"] = b.array(rgb, "VEC3", 5126)
    b.doc["asset"].setdefault("extras", {})["courtOcclusion"] = True
    compact_body(b)
    b.write(path)


if __name__ == "__main__":
    samples = json.loads((Path(os.environ["APPDATA"]) / "RamayanaBowAndBough/court-deformation.json").read_text())
    for identity, take in [("bharata", "BearSandals"), ("kaikeyi", "RecallPromise"), ("dasharatha", "AskMercy"),
                           ("sita", "Breathe"), ("sita-wedding", "Speak"), ("rama-court", "Breathe"),
                           ("rama-wedding", "OfferPalm"), ("lakshmana", "KeepWatch"), ("vishvamitra", "Breathe")]:
        bake(identity, samples[take + "_1.36"])
