"""Fit Rama's road garments directly to the skin and the existing leg rig."""

import math
import numpy as np
from forge_trial_costumes import Part
from portrait import smooth

TAU = math.tau


def fit_clothing(name, points):
    p = points.copy()
    if name == "Saffron":
        u = smooth(p[:, 1], 0.61, 0.97)
        p[:, 0] *= 1.0 - 0.27 * u
        p[:, 2] = -0.01 + (p[:, 2] + 0.01) * (1.0 - 0.14 * u)
    return p


def skin_bind(points, skin, joints, weights, tree):
    dist, ids = tree.query(points, k=7)
    strength = 1.0 / np.maximum(0.002, dist) ** 2
    strength /= strength.sum(1, keepdims=True)
    mass = np.zeros((len(points), int(joints.max()) + 1))
    np.add.at(
        mass, (np.arange(len(points))[:, None, None], joints[ids]), strength[:, :, None] * weights[ids]
    )
    rank = np.argsort(-mass, axis=1, kind="stable")[:, :4]
    value = np.take_along_axis(mass, rank, axis=1)
    return rank, value / np.maximum(value.sum(1, keepdims=True), 1.0e-8)


def append_part(build, pr, part, j, w, source=None):
    arrays = {
        "POSITION": np.asarray(part.verts),
        "NORMAL": np.asarray(part.normals),
        "TEXCOORD_0": np.asarray(part.uv),
        "JOINTS_0": j,
        "WEIGHTS_0": w,
    }
    old = pr["attributes"]

    def read(index):
        if source is not None and index < len(source.doc["accessors"]):
            return source.array(index)
        a = build.doc["accessors"][index]
        v = build.doc["bufferViews"][a["bufferView"]]
        from compile_performance_assets import DTYPES, WIDTHS

        return (
            np.frombuffer(
                build.binary,
                dtype=DTYPES[a["componentType"]],
                count=a["count"] * WIDTHS[a["type"]],
                offset=v.get("byteOffset", 0) + a.get("byteOffset", 0),
            )
            .reshape(a["count"], WIDTHS[a["type"]])
            .copy()
        )

    offset = len(read(old["POSITION"]))
    if "COLOR_0" in old:
        arrays["COLOR_0"] = np.ones((len(j), read(old["COLOR_0"]).shape[1]))
    for name, values in arrays.items():
        merged = np.vstack((read(old[name]), values))
        old[name] = build.array(merged, "VEC4", 5123) if name == "JOINTS_0" else build.array(merged)
    pr["indices"] = build.array(
        np.r_[read(pr["indices"]).ravel(), offset + np.asarray(part.indices)], "SCALAR", 5123
    )


def hit(ray, origin, tri):
    a = tri[:, 0]
    e1 = tri[:, 1] - a
    e2 = tri[:, 2] - a
    h = np.cross(ray, e2)
    det = (e1 * h).sum(1)
    inv = np.divide(1.0, det, out=np.zeros_like(det), where=np.abs(det) > 1.0e-9)
    diff = origin - a
    u = (diff * h).sum(1) * inv
    q = np.cross(diff, e1)
    v = (q @ ray) * inv
    r = (e2 * q).sum(1) * inv
    valid = (u >= -0.00001) & (v >= -0.00001) & (u + v <= 1.00001) & (r > 0.035)
    return max(r[valid]) if valid.any() else None


def narrow_sling(source, pr, shaped, skin, skin_normals, joints, weights, tree, bones):
    from scipy.ndimage import gaussian_filter1d
    from seat_chapter_cloth import Skin

    orig = next(
        p["attributes"] for p in source.doc["meshes"][0]["primitives"] if p["material"] == pr["material"]
    )
    tag = source.array(orig["JOINTS_0"]).astype(int)
    val = source.array(orig["WEIGHTS_0"])
    dominant = tag[np.arange(len(val)), val.argmax(1)]
    kit = [bones["TravelQuiver"]] + [bones["TravelReed" + str(i)] for i in range(4)]
    strap = ~np.isin(dominant, kit)
    uv = source.array(orig["TEXCOORD_0"])
    # Sort in warp order since the importer's vertex indices are not ordered by row.
    ids = np.flatnonzero(strap)
    ids = ids[np.lexsort((uv[ids, 0], uv[ids, 1]))].reshape(-1, 4)
    points = shaped[ids]
    centre = points.mean(axis=1)
    centre = gaussian_filter1d(centre, 0.87, axis=0, mode="nearest")
    sample = centre[:, None, :] + 0.54 * (points - points.mean(axis=1, keepdims=True))
    surface = Skin(source)
    surface.p = skin
    surface.n = skin_normals
    surface.tree = type(tree)(skin[surface.tri].mean(1))
    base, normal, _, _ = surface.nearest(sample.reshape(-1, 3))
    # The leather rests against the shoulder. The edge sits a little lower than
    # the middle, and the lower end clears the girdle where the two meet.
    across = np.tile(np.array([0.0, 1.0, 1.0, 0.0]), len(ids))
    clearance = 0.0031 + 0.0019 * across + 0.013 * (1.0 - smooth(base[:, 1], 1.04, 1.16))
    shaped[ids.ravel()] = base + clearance[:, None] * normal
    js, ws = skin_bind(base, skin, joints, weights, tree)
    tag[ids.ravel()] = js
    val[ids.ravel()] = ws
    return tag, val, ids.ravel(), normal


def pleats(build, source, pr, cloth, faces, joints, weights, tree):
    # A folded apron fans diagonally from the tucked waist over the front of the left thigh.
    surface = cloth[faces]
    center = surface.mean(1)
    surface = surface[(center[:, 2] > -0.035) & (center[:, 0] < 0.105)]
    panel = Part()
    rows = []
    for t in np.linspace(0.0, 1.0, 27):
        ring = []
        for u in np.linspace(0.0, 1.0, 18):
            x = 0.055 - 0.208 * t - 0.101 * u * (0.44 + 0.56 * t) + 0.019 * math.sin(np.pi * t)
            y = 1.006 - 0.459 * t + 0.091 * u * t - 0.020 * u
            mask = (
                (surface[:, :, 0].min(1) <= x)
                & (surface[:, :, 0].max(1) >= x)
                & (surface[:, :, 1].min(1) <= y)
                & (surface[:, :, 1].max(1) >= y)
            )
            z = hit(np.array([0.0, 0.0, 1.0]), np.array([x, y, -0.36]), surface[mask])
            # Above the leg pieces the folded fabric lies against the girdle.
            if z is None:
                depth = -0.01 + 0.142 * math.sqrt(max(0.04, 1.0 - (x / 0.219) ** 2))
            else:
                depth = z - 0.36
            pleat = 0.005 + 0.010 * (0.5 + 0.5 * math.cos(u * 10.0 * np.pi + 0.5 * t)) ** 2 * (
                0.40 + 0.60 * t
            )
            ring.append([x, y, depth + pleat])
        rows.append(ring)
    panel.grid(rows, 0, outward=(0, 0, 1))
    uv = np.asarray(panel.uv)
    panel.uv = list(np.column_stack((0.219 + uv[:, 0] * 0.28, uv[:, 1] * 0.85 + 0.025)))
    ids, w = skin_bind(np.asarray(panel.verts), cloth, joints, weights, tree)
    append_part(build, pr, panel, ids, w, source)
