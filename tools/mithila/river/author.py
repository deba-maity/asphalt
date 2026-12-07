"""Fit Rama's Chapter I anatomy, hair and ornaments to the existing animated skeleton."""

from copy import deepcopy
import math
from pathlib import Path
import sys

import numpy as np


TOOLS = Path(__file__).resolve().parents[2]
sys.path.extend([str(TOOLS), str(TOOLS / "mithila"), str(TOOLS / "cache/ch123-numerics")])
from compile_performance_assets import Builder, ROOT, Source
from bake_ramayana_court_fit import compact_body
from forge_trial_costumes import Part
from dress_rama import add_part, hair_chain, ornament
from author_ramayana_wedding import front_depth
from portrait import portrait
from hair import make_hair
from beads import seed
from armlets import armlets
from occlusion import dress_shadows
from ornaments import join_parts
from silk import add_silk_joints
from anatomy import upper_body, smooth_normals, carry_fit
from scipy.spatial import cKDTree
from neck import join_neck
from draping import fit_clothing, pleats, narrow_sling
from waist import wrap, paint_girdle
from wardrobe import textiles, fitted_cords
from uttariya import dress_wrap
from contact import FittedSurface

ART = ROOT / "ramayana/mithila/space/art"
TAU = math.tau


def envelope(x, low, high):
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def sculpt(points):
    """Add shoulder, triceps and calf volume without changing wrist, sole or neck registration."""
    p = np.array(points, float, copy=True)
    x, y, z = p.T.copy()
    a = np.abs(x)
    # Keep the mass of the deltoid on the shoulder as the humerus swings forward.
    shoulder = np.exp(-(((a - 0.237) / 0.061) ** 2)) * envelope(y, 1.402, 1.468)
    p[:, 1] += 0.008 * shoulder
    p[:, 2] += (z + 0.008) * 0.076 * shoulder
    upper = np.exp(-(((a - 0.366) / 0.075) ** 2)) * envelope(y, 1.382, 1.427)
    p[:, 2] += 0.006 * upper * envelope(z, -0.004, 0.062)
    p[:, 1] += (y - 1.447) * upper * 0.042
    # Shape the torso and calf without displacing the neck, hands, or planted foot.
    chest = envelope(y, 1.12, 1.30) * (1.0 - envelope(y, 1.43, 1.55)) * (1.0 - envelope(a, 0.18, 0.27))
    p[:, 2] += 0.009 * chest * envelope(z, 0.027, 0.146)
    # Give the paired pectorals and the scapular ridge their own silhouette in a turn.
    front = envelope(z, 0.031, 0.101)
    pectoral = np.exp(-(((a - 0.089) / 0.072) ** 4) - ((y - 1.385) / 0.065) ** 4)
    p[:, 2] += 0.0090 * pectoral * front
    sternum = np.exp(-((x / 0.017) ** 2) - ((y - 1.385) / 0.096) ** 4)
    p[:, 2] -= 0.0033 * sternum * front
    blades = np.exp(-(((a - 0.109) / 0.061) ** 2) - ((y - 1.392) / 0.082) ** 2)
    p[:, 2] -= 0.0085 * blades * envelope(-z, 0.020, 0.068)
    shoulder_cap = np.exp(-(((a - 0.234) / 0.061) ** 2) - ((y - 1.479) / 0.055) ** 2)
    p[:, 2] += 0.0045 * shoulder_cap * np.tanh((z + 0.014) / 0.029)
    flex = np.exp(-(((a - 0.349) / 0.080) ** 2) - ((y - 1.45) / 0.063) ** 2)
    p[:, 2] += 0.0049 * flex * np.tanh((z + 0.008) / 0.025)
    p[:, 0] += np.sign(x) * 0.009 * chest * envelope(a, 0.062, 0.165)
    calf = np.exp(-(((y - 0.36) / 0.115) ** 2)) * envelope(a, 0.05, 0.14) * (1.0 - envelope(a, 0.27, 0.34))
    p[:, 2] += (z + 0.02) * 0.084 * calf
    return p


def transport(points, normals):
    eps = 0.00015
    derivatives = np.stack(
        [
            (sculpt(points + eps * np.eye(3)[i]) - sculpt(points - eps * np.eye(3)[i])) / (2 * eps)
            for i in range(3)
        ],
        axis=2,
    )
    n = np.linalg.solve(derivatives.transpose(0, 2, 1), normals[:, :, None])[:, :, 0]
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-8)


def travel_leather(build, source, bones):
    """Map the existing chapter leather atlas onto the moving travel gear."""
    primitives = {
        build.doc["materials"][p["material"]]["name"]: p for p in build.doc["meshes"][0]["primitives"]
    }
    leather = primitives["Leather"]
    attrs = leather["attributes"]
    joints = source.array(attrs["JOINTS_0"]).astype(int)
    weights = source.array(attrs["WEIGHTS_0"])
    dominant = joints[np.arange(len(joints)), weights.argmax(axis=1)]
    positions = source.array(attrs["POSITION"])
    uv = source.array(attrs["TEXCOORD_0"]).copy()
    case = dominant == bones["TravelQuiver"]
    # Keep two texels of padding at the duplicated circumferential seam.
    uv[:, 0] = 0.002 + 0.496 * uv[:, 0]
    uv[case, 0] += 0.5
    base = np.array([0.166, 1.003, -0.152])
    axis = np.array([-0.198, 1.54, -0.160]) - base
    uv[case, 1] = np.clip((positions[case] - base) @ axis / np.dot(axis, axis), 0.004, 0.996)
    attrs["TEXCOORD_0"] = build.array(uv, "VEC2")
    dye = build.doc["materials"][leather["material"]]["pbrMetallicRoughness"]
    dye["baseColorFactor"] = [1, 1, 1, 1]
    tex = build.doc["textures"][dye["baseColorTexture"]["index"]]
    build.doc["images"][tex["source"]]["uri"] = "archer-leather.webp"

    plume = primitives["Fletching"]["attributes"]
    vane = source.array(plume["POSITION"]).copy()
    vane_joints = source.array(plume["JOINTS_0"]).astype(int)
    plume_bones = vane_joints[np.arange(len(vane)), source.array(plume["WEIGHTS_0"]).argmax(axis=1)]
    for i in range(4):
        bone = bones["TravelReed" + str(i)]
        shaft = positions[dominant == bone]
        centre = shaft.mean(axis=0)
        direction = np.linalg.svd(shaft - centre, full_matrices=False)[2][0]
        rows = plume_bones == bone
        offset = vane[rows] - centre
        vane[rows] -= 0.23 * (offset - np.outer(offset @ direction, direction))
    radial = axis / np.linalg.norm(axis)
    d = vane - base
    vane -= 0.21 * (d - (d @ radial)[:, None] * radial)
    plume["POSITION"] = build.array(vane, "VEC3")


def dress():
    source = Source(ROOT / "ramayana/actors/rama.glb")
    b = Builder()
    b.doc = deepcopy(source.doc)
    b.binary = bytearray(source.buffers[0])
    for im in b.doc["images"]:
        if "uri" in im:
            im["uri"] = "../../../actors/" + im["uri"]
    skin = b.doc["skins"][0]
    bones = {b.doc["nodes"][n]["name"]: i for i, n in enumerate(skin["joints"])}
    hair_chain(b, source, bones)
    add_silk_joints(b, bones)
    travel_leather(b, source, bones)
    mesh = b.doc["meshes"][0]
    materials = b.doc["materials"]
    # The golden-deer field draw is outside this chapter. Its unused morph makes the Web renderer
    # skin the entire walking body as a blend-shape mesh, including the braid and clothing.
    if mesh.get("extras", {}).get("targetNames") == ["DrawForm"]:
        mesh.pop("weights", None)
        mesh.pop("extras", None)
        for prim in mesh["primitives"]:
            prim.pop("targets", None)
        for node in b.doc["nodes"]:
            if "mesh" in node:
                node.pop("weights", None)
    body = next(pr for pr in mesh["primitives"] if materials[pr["material"]]["name"] == "Skin")
    base = body["attributes"]
    original = source.array(base["POSITION"])
    fitted, binding_j, binding_w, active = upper_body(source, body)
    index = cKDTree(original)
    triangle = source.array(body["indices"]).reshape(-1, 3)
    skin_points = sculpt(fitted)
    surface_normals = smooth_normals(skin_points, triangle, source.array(base["NORMAL"]), active)
    fabric = {}
    pieces = {}
    surface_index = cKDTree(skin_points)
    # Keep the same bind correction on cloth that lies directly against the body.
    for pr in list(mesh["primitives"]):
        mat = materials[pr["material"]]
        label = mat["name"]
        a = pr["attributes"]
        if label in ("Hair", "WovenGold"):
            mesh["primitives"].remove(pr)
            continue
        if label == "Fletching":
            continue
        p = source.array(a["POSITION"])
        if pr is body:
            # Remove the dark recesses baked under the superseded cuffs and shoulder fit.
            colors = source.array(a["COLOR_0"])
            colors[:, :3] = 0.83 + 0.17 * colors[:, :3]
            join_neck(b, pr, source, skin_points, surface_normals, colors, binding_j, binding_w, bones)
            dye = mat["pbrMetallicRoughness"]
            dye["baseColorFactor"] = [1.0, 1.0, 1.0, 1.0]
            for field, uri in (
                (dye["baseColorTexture"], "road-rama-skin.webp"),
                (mat["normalTexture"], "road-rama-skin-normal.webp"),
            ):
                image_id = b.doc["textures"][field["index"]]["source"]
                b.doc["images"][image_id]["uri"] = uri
        else:
            moved = carry_fit(p, original, fitted, index) if label in ("Indigo", "Leather") else p
            shaped = fit_clothing(label, sculpt(moved))
            if label == "Leather":
                oldj = source.array(a["JOINTS_0"]).astype(int)
                oldw = source.array(a["WEIGHTS_0"])
                tag = oldj[np.arange(len(oldj)), oldw.argmax(1)]
                kit = np.isin(tag, [bones["TravelQuiver"]] + [bones["TravelReed" + str(i)] for i in range(4)])
                origin = np.array([0.166, 1.003, -0.152])
                axis = np.array([-0.364, 0.537, -0.008])
                axis /= np.linalg.norm(axis)
                d = shaped[kit] - origin
                shaped[kit] -= 0.21 * (d - (d @ axis)[:, None] * axis)
                js, ws, sling_ids, sling_normals = narrow_sling(
                    source,
                    pr,
                    shaped,
                    skin_points,
                    surface_normals,
                    binding_j,
                    binding_w,
                    surface_index,
                    bones,
                )
                a["JOINTS_0"] = b.array(js, "VEC4", 5123)
                a["WEIGHTS_0"] = b.array(ws, "VEC4")
            a["POSITION"] = b.array(shaped)
            normals = transport(p, source.array(a["NORMAL"]))
            if label == "Leather":
                normals[sling_ids] = sling_normals
                leather_faces = source.array(pr["indices"]).reshape(-1, 3)
                sling_faces = leather_faces[np.isin(leather_faces, sling_ids).all(1)]
                supporting_strap = FittedSurface(shaped, normals, sling_faces)
            a["NORMAL"] = b.array(normals)
            pieces[label] = pr
            if label in ("Indigo", "Saffron", "JourneyBrocade"):
                tri = source.array(pr["indices"]).reshape(-1, 3)
                fabric[label] = (shaped, tri)
        if label in ("Indigo", "Saffron", "JourneyBrocade"):
            settings = mat["pbrMetallicRoughness"]
            tex = b.doc["textures"][settings["baseColorTexture"]["index"]]
            b.doc["images"][tex["source"]]["uri"] = {
                "Saffron": "road-rama-dhoti.webp",
                "JourneyBrocade": "road-rama-girdle.webp",
                "Indigo": "road-rama-wrap.webp",
            }[label]
            settings["baseColorFactor"] = [1.0, 1.0, 1.0, 1.0]
            settings["metallicFactor"] = 0.0
            settings["roughnessFactor"] = 0.90
    pp, pt = fabric["Saffron"]
    pants = pieces["Saffron"]
    srcpants = next(k for k in source.doc["meshes"][0]["primitives"] if k["material"] == pants["material"])[
        "attributes"
    ]
    pant_joints = source.array(srcpants["JOINTS_0"]).astype(int)
    pant_weights = source.array(srcpants["WEIGHTS_0"])
    sp, st = dress_wrap(
        b,
        pieces["Indigo"],
        skin_points,
        triangle,
        surface_normals,
        binding_j,
        binding_w,
        pp,
        pt,
        pant_joints,
        pant_weights,
        bones,
        supporting_strap,
    )
    pleats(b, source, pants, pp, pt, pant_joints, pant_weights, cKDTree(pp))
    clasp, belt_binding = wrap(
        b, pieces["JourneyBrocade"], skin_points, triangle, binding_j, binding_w, pp, pt, sp[st]
    )
    hair, locks, gold = make_hair()
    amber = Part()
    cord = Part()
    head = lambda pos: [(bones["Head"], 1.0)]

    def draped(pos):
        y = pos[1]
        for high, low, upper, lower in [
            (1.79, 1.695, "Head", "BraidNape"),
            (1.695, 1.605, "BraidNape", "BraidMiddle"),
            (1.605, 1.505, "BraidMiddle", "BraidEnd"),
        ]:
            if y >= low:
                w = float(envelope(y, low, high))
                return [(bones[upper], w), (bones[lower], 1.0 - w)]
        return [(bones["BraidEnd"], 1.0)]

    hair_material = ornament(b, materials, "SweptHair", [1.0, 1.0, 1.0])
    image_id = len(b.doc["images"])
    b.doc["images"].append({"uri": "road-rama-hair.webp"})
    tex_id = len(b.doc["textures"])
    b.doc["textures"].append({"source": image_id})
    materials[hair_material]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": tex_id}
    join_parts(b, mesh, hair_material, [(hair, head), (locks, draped)])
    mesh["primitives"][-1]["attributes"]["TANGENT"] = b.array(
        np.vstack((hair.tangents, locks.tangents)), "VEC4"
    )
    metal = ornament(b, materials, "KnotBinding", [0.67, 0.401, 0.129], 0.34)
    join_parts(b, mesh, metal, [(gold, head), (clasp, lambda point: belt_binding)])
    fitted_cords(
        b,
        mesh,
        skin_points,
        surface_normals,
        triangle,
        binding_j,
        binding_w,
        ornament(b, materials, "BraidedBindings", [0.14, 0.063, 0.028]),
    )
    # Two separate bead necklaces, each measured along its own length so the beads do not
    # double up at the centre of the chest or disappear through the shoulder folds.
    cover = np.concatenate((skin_points[triangle], sp[st]))
    center = cover.mean(1)
    cover = cover[(center[:, 1] > 1.235) & (center[:, 1] < 1.60) & (abs(center[:, 0]) < 0.20)]
    for radius, drop, size in [(0.079, 0.097, 0.0049), (0.106, 0.221, 0.0064)]:
        path = []
        for angle in np.linspace(0.0, TAU, 117):
            front = max(0.0, math.cos(angle))
            x = radius * math.sin(angle)
            y = 1.536 - drop * front**1.45
            z = -0.010 + (0.136 if front else 0.071) * math.cos(angle)
            if front > 0.02:
                gain = float(envelope(front, 0.02, 0.36))
                z += (front_depth(cover, x, y) + 0.006 - z) * gain
            path.append([x, y, z])
        path = np.asarray(path)
        cord.tube(path, 0.0018, 0, sides=4)
        lengths = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
        for at in np.arange(0.002, lengths[-1] - 0.002, size * 2.25):
            point = np.array([np.interp(at, lengths, v) for v in path.T])
            # Low-sided seeds have flat facets and slightly irregular outlines.
            seed(amber, point, (size, size * 1.08, size), sides=9, bands=5, grooves=0.075, phase=at * 16.0)

    def torso(point):
        d, idx = surface_index.query(point, k=4)
        gain = 1.0 / np.maximum(0.003, d) ** 2
        gain /= gain.sum()
        mass = np.zeros(len(bones))
        np.add.at(mass, binding_j[idx], binding_w[idx] * gain[:, None])
        rank = np.argsort(-mass)[:4]
        return list(zip(rank, mass[rank] / mass[rank].sum()))

    add_part(b, mesh, cord, ornament(b, materials, "MalaThread", [0.062, 0.024, 0.013]), torso)
    armlets(amber, skin_points, surface_normals, triangle)
    wood = ornament(b, materials, "Rudraksha", [0.225, 0.103, 0.047], 0.055)
    join_parts(b, mesh, wood, [(amber, torso)], wood=True)
    dress_shadows(b, mesh, body)
    b.doc["asset"]["generator"] = "Mithila character workshop"
    for m in materials:
        if m["name"] in ("Saffron", "Indigo", "JourneyBrocade"):
            m["name"] = "Road" + m["name"]
    compact_body(b)
    b.write(ART / "road-rama-body.glb")


if __name__ == "__main__":
    portrait()
    textiles()
    paint_girdle()
    dress()
