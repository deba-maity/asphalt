"""Fit the visible shoulder and breast folds to the bent-arm poses used in close dialogue shots."""
import argparse
import json
import os
from pathlib import Path

import numpy as np

from bake_ramayana_draw_form import multiply, quaternion, ramp
from compile_performance_assets import Builder, ROOT, Source


def compact_body(builder):
    # Only vertex data, inverse bind matrices and embedded images reference buffers in these static skinned bodies.
    doc = builder.doc
    if doc.get("animations"):
        raise ValueError("Court body unexpectedly contains embedded animation")
    fields = []
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            fields.append((prim, "indices"))
            for attrs in [prim["attributes"], *prim.get("targets", [])]:
                fields.extend((attrs, k) for k in attrs)
    fields.extend((skin, "inverseBindMatrices") for skin in doc.get("skins", []))
    used = sorted({parent[key] for parent, key in fields})
    remap = {old: i for i, old in enumerate(used)}
    for parent, key in fields:
        parent[key] = remap[parent[key]]
    doc["accessors"] = [doc["accessors"][i] for i in used]
    users = doc["accessors"] + [im for im in doc.get("images", []) if "bufferView" in im]
    used_views = sorted({u["bufferView"] for u in users})
    packed, views, remap = bytearray(), [], {}
    for old in used_views:
        v = doc["bufferViews"][old].copy()
        pos = v.get("byteOffset", 0)
        block = builder.binary[pos:pos + v["byteLength"]]
        packed.extend(bytes(-len(packed) % 4))
        v["byteOffset"] = len(packed)
        packed.extend(block)
        remap[old] = len(views)
        views.append(v)
    for user in users:
        user["bufferView"] = remap[user["bufferView"]]
    doc["bufferViews"], builder.binary = views, packed


def pose_transforms(source, samples):
    names = [source.doc["nodes"][i]["name"] for i in source.doc["skins"][0]["joints"]]
    for name, pose in samples.items():
        matrices = np.asarray([pose[n] for n in names]).transpose(0, 2, 1)
        rotations = np.asarray([quaternion(m[:, :3]) for m in matrices])
        dual = multiply(np.c_[matrices[:, :, 3], np.zeros(len(matrices))], rotations) * .5
        yield matrices, rotations, dual


def fitted_points(points, joints, weights, transforms, importance):
    # Solve once in mesh space across several speaking and listening postures. The exported
    # mesh retains four ordinary linear skin weights, with no per-frame corrective calculation.
    grams = np.zeros((len(points), 3, 3))
    rhs = np.zeros_like(points, dtype=float)
    for matrices, rotations, dual in transforms:
        transform = (matrices[joints] * weights[:, :, None, None]).sum(1)
        basis, offset = transform[:, :, :3], transform[:, :, 3]
        linear = np.einsum("nij,nj->ni", basis, points) + offset
        qr = rotations[joints]
        ref = qr[np.arange(len(qr)), weights.argmax(1)]
        signs = np.where(np.einsum("nji,ni->nj", qr, ref) < 0, -1., 1.)
        signed = (weights * signs)[:, :, None]
        real = (qr * signed).sum(1)
        scale = np.maximum(1e-8, np.linalg.norm(real, axis=1, keepdims=True))
        real /= scale
        qd = (dual[joints] * signed).sum(1) / scale
        qd -= real * (qd * real).sum(1, keepdims=True)
        inverse = real * [-1, -1, -1, 1]
        rigid = multiply(multiply(real, np.c_[points, np.zeros(len(points))]), inverse)[:, :3]
        rigid += 2 * multiply(qd, inverse)[:, :3]
        grams += np.einsum("nij,nik->njk", basis, basis)
        rhs += np.einsum("nij,ni->nj", basis, rigid - linear)
    delta = np.linalg.solve(grams + np.eye(3) * (.07 * len(transforms)), rhs[:, :, None])[:, :, 0]
    delta *= np.minimum(1., .065 / np.maximum(1e-8, np.linalg.norm(delta, axis=1)))[:, None]
    return points + delta * importance[:, None]


def normals_for(original, fitted, triangles, old_normals):
    def summed(p):
        normals = np.zeros_like(p)
        a, b, c = p[triangles].transpose(1, 0, 2)
        cross = np.cross(b - a, c - a)
        for column in triangles.T:
            np.add.at(normals, column, cross)
        return normals / np.maximum(1e-10, np.linalg.norm(normals, axis=1, keepdims=True))
    before, after = summed(original), summed(fitted)
    change = after - before
    # Some garment primitives have intentionally reversed winding for their inner faces.
    change *= np.where(np.sum(before * old_normals, axis=1) < 0, -1., 1.)[:, None]
    result = old_normals + change
    return result / np.maximum(1e-10, np.linalg.norm(result, axis=1, keepdims=True))


def close_neck(build, source, prim, positions, normals, tri):
    attr = prim["attributes"]
    _, mapping = np.unique(np.round(positions, 6), axis=0, return_inverse=True)
    edges = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    _, first, counts = np.unique(np.sort(mapping[edges], axis=1), axis=0, return_index=True, return_counts=True)
    edge_ids = first[counts == 1]
    boundary = edges[edge_ids]
    names = [source.doc["nodes"][i]["name"] for i in source.doc["skins"][0]["joints"]]
    head, neck = names.index("Head"), names.index("neck_01")
    joints, weights = (source.array(attr[k]) for k in ("JOINTS_0", "WEIGHTS_0"))
    forehead = (weights * (joints == head)).sum(1)
    throat = ((positions[boundary, 1].min(1) > 1.49) & (abs(positions[boundary, 0]).max(1) < .12)
              & (forehead[boundary].mean(1) > .135))
    support = tri[edge_ids[throat] % len(tri)]
    boundary = boundary[throat]
    if len(boundary) < 24:
        return
    # Extend the actual cut edge underneath the moving jaw. A separate portrait can rotate
    # on the head joint without exposing a sawtooth strip of empty space above the collar.
    ids, local = np.unique(boundary, return_inverse=True)
    local = local.reshape(-1, 2)
    p = positions[ids]
    angle = np.arctan2(p[:, 0], p[:, 2] + .013)
    radius_x = .048 if p[:, 2].max() > .04 else .044
    final = np.stack([radius_x * np.sin(angle), np.full(len(p), 1.636), -.013 + .051 * np.cos(angle)], axis=1)
    target_n = np.stack([p[:, 0], np.full(len(p), .003), p[:, 2] + .01], axis=1)
    target_n /= np.maximum(1e-8, np.linalg.norm(target_n, axis=1, keepdims=True))
    uvs = source.array(attr["TEXCOORD_0"])
    # Continue the UV gradients of the adjoining chest triangles. Equal UVs at both ends
    # of a strip would make the tangent basis singular under the skin normal map.
    edges_xyz = positions[support[:, 1:]] - positions[support[:, :1]]
    edges_uv = uvs[support[:, 1:]] - uvs[support[:, :1]]
    gradients = np.linalg.pinv(edges_xyz) @ edges_uv
    tangent_uv = np.zeros((len(ids), 3, 2))
    visits = np.zeros(len(ids))
    for vertex in local.T:
        np.add.at(tangent_uv, vertex, gradients)
        np.add.at(visits, vertex, 1.)
    tangent_uv /= np.maximum(1., visits[:, None, None])
    continuation = np.einsum("ni,nij->nj", final - p, tangent_uv)
    continuation *= np.minimum(1., .038 / np.maximum(1e-7, np.linalg.norm(continuation, axis=1)))[:, None]
    positions_all, normals_all, uv_all, joint_all, weight_all = [positions], [normals], [uvs], [joints], [weights]
    color_all = [source.array(attr["COLOR_0"])] if "COLOR_0" in attr else []
    faces = [tri]
    previous = ids[local]
    mass0 = np.zeros((len(ids), len(names)))
    np.add.at(mass0, (np.arange(len(ids))[:, None], joints[ids]), weights[ids])
    mass1 = np.zeros_like(mass0)
    mass1[:, head], mass1[:, neck] = .81, .19
    for ring, t in enumerate((.30, .66, 1.)):
        positions_all.append(p * (1 - t) + final * t)
        n = normals[ids] * (1 - t) + target_n * t
        normals_all.append(n / np.maximum(1e-8, np.linalg.norm(n, axis=1, keepdims=True)))
        uv_all.append(uvs[ids] + t * continuation)
        weight = mass0 * (1 - t) + mass1 * t
        largest = np.argsort(-weight, axis=1)[:, :4]
        kept = np.take_along_axis(weight, largest, axis=1)
        joint_all.append(largest)
        weight_all.append(kept / kept.sum(1, keepdims=True))
        if color_all:
            color_all.append(color_all[0][ids])
        current = len(positions) + ring * len(ids) + local
        a, b = previous.T
        c, d = current.T
        faces.extend([np.stack([b, a, c], 1), np.stack([b, c, d], 1)])
        previous = current
    for field, arrays, kind, code in [("POSITION", positions_all, "VEC3", 5126), ("NORMAL", normals_all, "VEC3", 5126),
                                      ("TEXCOORD_0", uv_all, "VEC2", 5126), ("JOINTS_0", joint_all, "VEC4", 5123),
                                      ("WEIGHTS_0", weight_all, "VEC4", 5126)]:
        attr[field] = build.array(np.concatenate(arrays), kind, code)
    if color_all:
        attr["COLOR_0"] = build.array(np.concatenate(color_all), "VEC" + str(color_all[0].shape[1]), 5126)
    prim["indices"] = build.array(np.concatenate(faces).ravel(), "SCALAR", 5123)


def fit(input_path, output_path, samples):
    source = Source(input_path)
    if source.doc["asset"].get("extras", {}).get("courtShoulderFit"):
        return
    build = Builder()
    build.doc = source.doc
    build.binary = bytearray(source.buffers[0])
    featured = {"bharata": ["BearSandals", "BearSandals", "AskMercy"], "kaikeyi": ["RecallPromise"],
                "dasharatha": ["AskMercy"], "lakshmana": ["WayAhead", "KeepWatch"], "vishvamitra": ["WayAhead"],
                "sita": ["GoldInLeaves", "OfferPalm"], "rama-wedding": ["OfferPalm"]}
    primary = featured.get(input_path.stem, [])
    active = [(name, p) for name, p in samples.items() if name.split("_")[0] in
              set(primary + ["Breathe", "Speak", "OfferPalm", "KeepWatch"])]
    for take in primary:
        active.extend([(name, p) for name, p in samples.items() if name.startswith(take)])
    transforms = list(pose_transforms(source, dict((str(i), p) for i, (_, p) in enumerate(active))))
    mesh = build.doc["meshes"][0]
    stats = {}
    for prim in mesh["primitives"]:
        mat = build.doc["materials"][prim["material"]]["name"]
        if mat not in ("Skin", "Choli", "Drape", "WovenBorder", "Indigo", "WovenGold", "TiedFlowers", "Jewellery", "Beads"):
            continue
        attr = prim["attributes"]
        p = source.array(attr["POSITION"]).astype(float)
        x, y, z = p.T
        mask = ramp(abs(x), .061, .154) * (1 - ramp(abs(x), .41, .55)) * ramp(y, 1.17, 1.33) * (1 - ramp(y, 1.57, 1.63))
        region = mask > .001
        if not region.any():
            continue
        joints = source.array(attr["JOINTS_0"])[region]
        weights = source.array(attr["WEIGHTS_0"])[region]
        fitted = p.copy()
        fitted[region] = fitted_points(p[region], joints, weights, transforms, mask[region])
        if mat in ("Drape", "WovenBorder", "Indigo"):
            # Give the fold over the left deltoid clearance as that arm moves in front of the chest.
            lifted = ramp(x, .075, .16) * ramp(y, 1.325, 1.445) * (1 - ramp(y, 1.54, 1.61))
            outward = np.stack([.52 * x, .50 * np.maximum(0., y - 1.31), z + .01], axis=1)
            outward /= np.maximum(1e-8, np.linalg.norm(outward, axis=1, keepdims=True))
            fitted += outward * (.017 * lifted[:, None])
        if np.allclose(p, fitted):
            continue
        tri = source.array(prim["indices"]).reshape(-1, 3)
        attr["POSITION"] = build.array(fitted)
        smoothed = normals_for(p, fitted, tri, source.array(attr["NORMAL"]))
        attr["NORMAL"] = build.array(smoothed)
        if mat == "Skin":
            close_neck(build, source, prim, fitted, smoothed, tri)
        stats[mat] = round(float(np.linalg.norm(fitted - p, axis=1).max() * 1000.), 2)
    if input_path != output_path and input_path.stem == "rama":
        for prim in mesh["primitives"]:
            prim.pop("targets", None)
        mesh.pop("weights", None)
        mesh.get("extras", {}).pop("targetNames", None)
        for node in build.doc["nodes"]:
            node.pop("weights", None)
    build.doc["asset"].setdefault("extras", {})["courtShoulderFit"] = True
    compact_body(build)
    build.write(output_path)
    print(output_path.name, stats, flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    samples = json.loads((Path(os.environ["APPDATA"]) / "RamayanaBowAndBough/court-deformation.json").read_text())
    if args.input and args.output:
        fit(args.input, args.output, samples)
        return
    folder = ROOT / "ramayana/actors"
    for name in ["rama", "rama-wedding", "sita", "sita-wedding", "lakshmana", "vishvamitra", "kaikeyi", "dasharatha", "bharata"]:
        fit(folder / (name + ".glb"), folder / (("rama-court" if name == "rama" else name) + ".glb"), samples)


if __name__ == "__main__":
    main()
