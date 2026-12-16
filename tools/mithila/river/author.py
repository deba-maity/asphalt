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
from cast.mala import normal_page, strand, warm_occlusion
from armlets import armlets
from occlusion import dress_shadows, hair_shadows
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
    # Carry the slope of the trapezius into the back of the neck. Apply the
    # same deformation to the wrap and strap before solving their contacts.
    rise = envelope(y, 1.462, 1.538) * (1.0 - envelope(y, 1.554, 1.602))
    collar = rise * (1.0 - envelope(a, 0.064, 0.19)) * (1.0 - envelope(abs(z), 0.063, 0.113))
    p[:, 1] += collar * (0.004 + 0.007 * envelope(-z, -0.01, 0.047))
    p[:, 0] += collar * 0.068 * x
    p[:, 2] += collar * (0.089 * z - 0.0045)
    tendon = np.exp(-(((a - 0.016 - 0.40 * (y - 1.484)) / 0.015) ** 2))
    p[:, 2] += 0.0041 * tendon * collar * envelope(z, -0.01, 0.031)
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


def dress(hair_parts):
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
    from cast.deformation import apply_fit
    apply_fit(skin_points,binding_j,binding_w,'rama')
    surface_normals = smooth_normals(skin_points, triangle, source.array(base["NORMAL"]), active)
    apply_fit(skin_points,binding_j,binding_w,'rama','local')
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
    hair, locks, gold = hair_parts
    inner,outer,cuffs = Part(),Part(),Part()
    spacers = [Part(),Part()]
    cords = [Part(),Part()]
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
    hair_shadows(b, mesh["primitives"][-1], hair, locks)
    metal = ornament(b, materials, "KnotBinding", [0.67, 0.401, 0.129], 0.34)
    from silk import add_joints
    from cast.gold import gold_contacts
    add_joints(b,bones,[(name,"Head",pivot) for name,pivot in gold.pivots.items()])
    def piercings(p):
        if p[1]>1.74:
            return head(p)
        return [(bones["KundalaR" if p[0]<0 else "KundalaL"],1.)]
    add_joints(b,bones,[("MalaInner","spine_03",[0.,1.442,.13]),
                        ("MalaOuter","spine_03",[0.,1.322,.14])])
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
    # Follow the top of the shoulder where a forward ray through the chest
    # would lose contact. The heavier outer strand sits lower across the back.
    from scipy.ndimage import gaussian_filter1d

    shoulder_cover = cover[:, :, [0, 2, 1]]
    back_cover = cover * [1.0, 1.0, -1.0]
    for radius, drop, size in [(0.079, 0.097, 0.0049), (0.106, 0.221, 0.0064)]:
        path = []
        for angle in np.linspace(0.0, TAU, 117):
            front = math.cos(angle)
            x = radius * math.sin(angle)
            y = 1.536 - drop * max(front, 0.0) ** 1.45
            z = -0.010 + (0.15 if front > 0.0 else 0.078 + (radius - 0.079) * 0.34) * front
            gain = float(envelope(front, 0.04, 0.47))
            if gain > 0.0:
                z += gain * (front_depth(cover, x, y) + size + 0.0013 - z)
            rear = float(envelope(-front, 0.38, 0.79))
            if gain < 1.0 and rear < 1.0:
                top = front_depth(shoulder_cover, x, z)
                if top > 1.48:
                    y += (1.0 - gain) * (top + size + 0.001 - y)
            if rear > 0.0:
                # A downward ray can miss the nape entirely. Trace outwards
                # from the spine across the back instead.
                back_y = 1.553 - (radius - 0.079) * 0.69
                back_z = -front_depth(back_cover, x, back_y) - size - 0.0015
                y += rear * (back_y - y)
                z += rear * (back_z - z)
            path.append([x, y, z])
        path = np.asarray(path)
        path[:-1] = gaussian_filter1d(path[:-1], 0.83, axis=0, mode="wrap")
        path[-1] = path[0]
        path[:,2]+=.0013*envelope(path[:,2],.027,.103)
        band=int(drop>.14)
        strand((inner,outer)[band],spacers[band],cords[band],path,size,drop)

    def torso(point):
        d, idx = surface_index.query(point, k=4)
        gain = 1.0 / np.maximum(0.003, d) ** 2
        gain /= gain.sum()
        mass = np.zeros(len(bones))
        np.add.at(mass, binding_j[idx], binding_w[idx] * gain[:, None])
        rank = np.argsort(-mass)[:4]
        return list(zip(rank, mass[rank] / mass[rank].sum()))

    def necklace(label):
        def follow(point):
            binding=torso(point)
            mass=dict(binding)
            weight=mass.get(bones['spine_03'],0.)
            gain=envelope(point[2],.022,.104)*envelope(1.54-point[1],.004,.073)
            if gain*weight>.000001:
                mass[bones['spine_03']]-=gain*weight
                mass[bones[label]]=gain*weight
            amount=sorted(mass.items(),key=lambda pair:-pair[1])[:4]
            total=sum(x[1] for x in amount)
            return [(idx,v/total) for idx,v in amount]
        return follow
    high,low=necklace('MalaInner'),necklace('MalaOuter')
    thread=ornament(b,materials,"MalaThread",[0.062,0.024,0.013])
    join_parts(b,mesh,thread,[(cords[0],high),(cords[1],low)])
    armlets(cuffs,skin_points,surface_normals,triangle)
    join_parts(b,mesh,metal,[(gold,piercings),(clasp,lambda point:belt_binding),
                            (spacers[0],high),(spacers[1],low)])
    gold_pr=mesh["primitives"][-1]
    wood = ornament(b, materials, "Rudraksha", [0.225, 0.103, 0.047], 0.055)
    join_parts(b,mesh,wood,[(inner,high),(outer,low),(cuffs,torso)])
    wood_pr=mesh["primitives"][-1]
    warm_occlusion(b,wood_pr)
    gold_contacts(b,gold_pr)
    from cast.collar import tailor
    tailor(b)
    from cast.rounding import round_body
    round_body(b,body)
    dress_shadows(b, mesh, body)
    b.doc["asset"]["generator"] = "Mithila character workshop"
    for m in materials:
        if m["name"] in ("Saffron", "Indigo", "JourneyBrocade"):
            m["name"] = "Road" + m["name"]
    compact_body(b)
    b.write(ART / "road-rama-body.glb")


if __name__ == "__main__":
    hair_parts = make_hair()
    portrait(hair_parts)
    textiles()
    normal_page()
    paint_girdle()
    from cast.loom import silk
    silk()
    dress(hair_parts)
