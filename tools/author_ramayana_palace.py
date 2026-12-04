"""Dress the Ayodhya household and carve the pair of padukas held in the Chitrakuta scene."""
import math
from copy import deepcopy
import numpy as np
from PIL import Image
from compile_performance_assets import Builder, ROOT, Source
from forge_trial_costumes import Part
from ramayana_tailoring import Torso

ACTORS = ROOT / "ramayana/actors"
TAU = math.tau


def fabric():
    image = np.asarray(Image.open(ACTORS / "sari-cotton.webp").convert("RGB"), dtype=float)
    luminance = image @ np.array([.42, .46, .12])
    light = np.clip((luminance / max(1., np.median(luminance))) ** .83, .47, 2.)
    for filename, base in [("queen-silk", [78, 50, 77]), ("regent-cotton", [49, 81, 78]), ("court-indigo", [52, 54, 88])]:
        silk = np.uint8(np.clip(light[:, :, None] * base, 0, 255))
        Image.fromarray(silk).save(ACTORS / (filename + ".webp"), quality=92)


def swept_scalp(contour, base_y):
    angles = np.linspace(0., TAU, 113)
    rows = []
    for t in np.linspace(0., 1., 24):
        ring = []
        for a in angles:
            sine, cosine = math.sin(a), math.cos(a)
            base = base_y + .006 * (1. - cosine)
            brow = contour.wrap(base, a, .002)
            brow_radius = math.hypot(brow[0], brow[2] + .012)
            y = base + (.086 - (base - base_y)) * math.sin(t * math.pi * .5)
            y += (.006 * max(cosine, 0.) ** 2 - .003 * abs(sine)) * (1. - t)
            fallback = brow_radius * math.cos(t * 1.566) - .014 * t * cosine
            start, end = contour.section(y)
            ray = np.array([sine, cosine])
            orthogonal = np.array([-cosine, sine])
            first, last = start @ orthogonal, end @ orthogonal
            crosses = (first * last <= 0) & (abs(first - last) > 1e-6)
            intersection = start + (end - start) * (first / (first - last + 1e-10))[:, None]
            distance = intersection @ ray
            face = distance[crosses & (distance > .008) & (distance < .146)]
            # Follow projecting forehead triangles above the scanned hairline.
            radius = max(fallback, float(face.max()) + .0022 if len(face) else 0.)
            ridge = math.sin(27. * (a + .23 * t) + 1.6 * math.sin(3. * a)) ** 4
            radius += .0018 * ridge * (1. - t) ** .6
            ring.append([radius * sine, y, -.012 + radius * cosine])
        rows.append(ring)
    scalp = Part()
    scalp.grid(rows, 0, closed=True, along=3, across=1.2)
    return scalp


def dressing(actor, source_name, cloth, source_dir=ACTORS):
    source = Source(source_dir / (source_name + ".glb"))
    build = Builder()
    build.doc = deepcopy(source.doc)
    build.binary = bytearray(source.buffers[0])
    build.doc["asset"]["generator"] = "The Bow and the Bough: Ayodhya court"
    mats = build.doc["materials"]
    for mat in mats:
        pbr = mat["pbrMetallicRoughness"]
        if mat["name"] in ("Drape", "Choli"):
            idx = build.doc["textures"][pbr["baseColorTexture"]["index"]]["source"]
            build.doc["images"][idx]["uri"] = (cloth if mat["name"] == "Drape" else "vermilion-silk") + ".webp"
            pbr["baseColorFactor"] = [1., .98, .91, 1.]
        if mat["name"] == "WovenBorder":
            pbr.update(baseColorFactor=[1, .91, .72, 1], roughnessFactor=.56)
        if mat["name"] == "Skin":
            pbr["baseColorFactor"] = {"bharata": [.45, .275, .162, 1], "kaikeyi": [.53, .30, .177, 1],
                                      "dasharatha": [.53, .299, .177, 1]}[actor]
    names = [build.doc["nodes"][i]["name"] for i in build.doc["skins"][0]["joints"]]
    metal, stone, curls = Part(), Part(), Part()
    portrait = Source(ACTORS / (actor + "-head.glb"))
    hprim = portrait.doc["meshes"][0]["primitives"][0]
    bind = np.linalg.inv(source.array(build.doc["skins"][0]["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1))
    head = portrait.array(hprim["attributes"]["POSITION"]) + bind[names.index("Head"), :3, 3]
    contour = Torso(head, portrait.array(hprim["indices"]).reshape(-1,3), np.ones(len(head), dtype=bool))
    # Low filigree bands follow the brow above the eyes. Preformed ornaments have no runtime simulation.
    qa = np.linspace(0, TAU, 57)
    base_y = 1.766 if actor == "kaikeyi" else 1.77
    def brow(a, dy=0., outset=0.):
        y = base_y + .006 * (1. - math.cos(a)) + dy
        return contour.wrap(y, a, .0017+outset)
    if actor == "dasharatha":
        metal.grid([[brow(a, dy, off) for a in qa] for dy, off in
                    [(-.005, 0.), (.001, .003), (.013, .003), (.017, 0.)]], 0, closed=True)
        # Overlapping palmettes sit low against the king's greying hairline.
        for a in np.linspace(0, TAU, 16, endpoint=False):
            metal.tube([brow(a + t * .13, .014 + .018 * math.sin(math.pi * (t + 1) / 2), .002)
                        for t in np.linspace(-1, 1, 12)], .0018, 0, sides=6)
            stone.stud(brow(a, .008, .005), (.0033, .0044, .0031))
    elif actor == "kaikeyi":
        for j in (-1, 1):
            metal.tube([brow(j * a, .002 + .008 * math.sin(a * 2)) for a in np.linspace(0, 2.55, 28)], .0017, 0, sides=7)
            metal.tube([brow(j * a, -.002 - .018 * math.sin(a * 2)) for a in np.linspace(0, 1.47, 22)], .0012, 0, sides=6)
        metal.tube([brow(0, -.001), brow(0, -.019, .002), brow(0, -.028, .004)], .0018, 0, sides=7)
        metal.stud(brow(0, -.029, .004), (.0078, .011, .0034))
        stone.stud(brow(0, -.030, .007), (.0046, .0075, .003))
    else:
        # A narrow woven band and one repoussé clasp distinguish the traveller from the royal regalia.
        curls = swept_scalp(contour, base_y)
        metal.grid([[brow(a, dy, off) for a in qa] for dy, off in [(-.004, 0.), (.002, .002), (.008, 0.)]], 0, closed=True)
        stone.stud(brow(.64, .002, .003), (.0043, .0047, .0043))
    for part, name, color, metallic in [
        (metal, "GoldFiligree", [.56, .305, .092, 1.], .64),
        (stone, "Garnet", [.19, .022, .016, 1.], .22),
    ]:
        m = len(mats)
        mats.append({"name": name, "pbrMetallicRoughness": {"baseColorFactor": color,
                     "metallicFactor": metallic, "roughnessFactor": .49}})
        count = len(part.verts)
        build.doc["meshes"][0]["primitives"].append({"material": m, "attributes": {
            "POSITION": build.array(part.verts), "NORMAL": build.array(part.normals),
            "JOINTS_0": build.array(np.tile([names.index("Head"), 0, 0, 0], (count, 1)), "VEC4", 5123),
            "WEIGHTS_0": build.array(np.tile([1., 0., 0., 0.], (count, 1)))},
            "indices": build.array(part.indices, "SCALAR", 5123)})
    if curls.verts:
        hairmat=next(i for i,mat in enumerate(mats) if mat["name"]=="Hair")
        count=len(curls.verts)
        build.doc["meshes"][0]["primitives"].append({"material":hairmat,"attributes":{
            "POSITION":build.array(curls.verts),"NORMAL":build.array(curls.normals),"TEXCOORD_0":build.array(curls.uv),
            "JOINTS_0":build.array(np.tile([names.index("Head"),0,0,0],(count,1)),"VEC4",5123),
            "WEIGHTS_0":build.array(np.tile([1.,0.,0.,0.],(count,1)))},
            "indices": build.array(curls.indices,"SCALAR",5123)})
    build.write(ACTORS / (actor + ".glb"))


def padukas():
    b = Builder()
    wood, inlay = Part(), Part()
    # Foot-shaped teak soles have a narrow waist, shallow heel and separate toe posts.
    for s in (-1, 1):
        cx = s * .061
        def edge(a, y, inset=0.):
            t = (math.cos(a) + 1) / 2
            z = (t - .5) * .246
            half = np.interp(t, [0, .16, .45, .67, .85, 1], [.035, .039, .028, .047, .055, .045])
            w = math.sin(a) * (half - inset)
            return [cx + w + s * (.005 * t - .007 * math.sin(t * math.pi)), y, z]
        a = np.linspace(0, TAU, 57)
        wood.grid([[edge(v, y, inset) for v in a] for y, inset in
                   [(-.013, .004), (-.010, 0), (.002, 0), (.006, .003)]], 0, closed=True)
        # A strip across each forefoot produces a smooth, planar top with no centre singularity.
        for y in [-.013, .006]:
            rows = [[(np.array(edge(v, y, .002)) * (1. - u) + np.array(edge(-v, y, .002)) * u)
                     for u in np.linspace(0, 1, 6)] for v in np.linspace(.002, math.pi - .002, 29)]
            wood.grid(rows, 0, outward=[0, 1 if y > 0 else -1, 0])
        inlay.tube([edge(v, .0028, -.0005) for v in a], .0009, 0, sides=6)
        peg = np.array([cx - s * .009, 0., .062])
        # One continuous turned post seats the brass thumbpiece in the wooden sole.
        levels=[(.005,.011),(.009,.012),(.013,.009),(.019,.0074),(.028,.0065),(.034,.0085),(.040,.011)]
        wood.grid([[peg + [radius*math.sin(a),y,radius*math.cos(a)] for a in np.linspace(0,TAU,25)]
                   for y,radius in levels],0,closed=True)
        inlay.stud(peg + [0, .041, 0], [.013, .008, .013])
        for y,radius in [(.012,.0102),(.033,.0087)]:
            inlay.tube([peg+[radius*math.sin(t),y,radius*math.cos(t)] for t in np.linspace(0,TAU,25)],.001,0,sides=5)
        # Two quiet engraved leaf stems and three nail heads accent the worn heel.
        for sign in [-1,1]:
            inlay.tube([[cx+sign*(.011+.009*math.sin(t*math.pi)),.0064,-.102+.063*t]
                        for t in np.linspace(0,1,17)],.00075,0,sides=5)
        for off in [-.015,0.,.015]:inlay.stud([cx+off,.0064,-.087],(.0019,.0008,.0019))
        for offset in (-1, 1):
            inlay.tube([peg + [offset * .011 * math.sin(t * math.pi), .0068, -.02 - t * .059]
                        for t in np.linspace(0, 1, 12)], .00125, 0, sides=6)
    b.doc["materials"] = [{"name": "OiledTeak", "pbrMetallicRoughness": {"baseColorTexture":{"index":0}, "baseColorFactor": [.87, .74, .58, 1],
        "metallicFactor": 0, "roughnessFactor": .70}}, {"name": "BrassWork", "pbrMetallicRoughness": {
        "baseColorFactor": [.53, .32, .099, 1], "metallicFactor": .58, "roughnessFactor": .52}}]
    b.doc["images"]=[{"uri":"regent-timber.webp"}]
    b.doc["textures"]=[{"source":0}]
    primitives = []
    for idx, part in enumerate((wood, inlay)):
        prim = {"material": idx, "attributes": {"POSITION": b.array(part.verts), "NORMAL": b.array(part.normals)},
                "indices": b.array(part.indices, "SCALAR", 5123)}
        if idx == 0:
            p = np.asarray(part.verts)
            # Lay the grain along the foot, continuously across the top and the edge.
            uv=np.c_[p[:,2]*3.4+.53,(p[:,0]+.11)*3.7+p[:,1]*.92]
            prim["attributes"]["TEXCOORD_0"]=b.array(uv,"VEC2")
            grain = .80 + .115 * np.sin(p[:, 0] * 890 + 2 * np.sin(p[:, 2] * 34 + p[:, 0] * 170)) + .055 * np.sin(p[:, 0] * 1713)
            prim["attributes"]["COLOR_0"] = b.array(np.stack([grain, grain * .97, grain * .93], axis=1))
        primitives.append(prim)
    b.doc.update(meshes=[{"name": "CarvedPadukas", "primitives": primitives}], nodes=[{"mesh": 0, "name": "Padukas"}],
                 scenes=[{"nodes": [0]}], scene=0)
    b.write(ACTORS / "sandals.glb")


if __name__ == "__main__":
    fabric()
    for args in [("kaikeyi", "sita", "queen-silk"), ("dasharatha", "vishvamitra", "court-indigo"),
                 ("bharata", "lakshmana", "regent-cotton")]:
        dressing(*args)
    padukas()
