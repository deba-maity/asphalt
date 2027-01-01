"""Load placements exported by collect.gd into an offline Embree scene."""
import hashlib
import json
import struct
from pathlib import Path

import numpy as np
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh

SOFT = {"Hedge", "Bed", "Thicket", "ArchVine", "Climber", "Kans",
        "FruitCrown","ShyamaCrown","SalCrown","SimsapaCrown","DarkCrown","RidgeSprays","BrokenCrown","FloweringSprig","GardenVine","FernBed"}


def geometry(folder, name, samples, *, interior=False):
    data = (folder/(name + ".json")).read_bytes()
    hashcode = hashlib.sha256(data + str(samples).encode() + Path(__file__).read_bytes())
    runner = 'interiors.py' if interior else 'visibility.py'
    hashcode.update(Path(__file__).with_name(runner).read_bytes())
    vertices, faces, soft = [], [], []
    n = 0
    for key, transforms in json.loads(data):
        raw = (folder / (key + ".tri")).read_bytes()
        hashcode.update(raw)
        cursor = 0
        index = 0
        while cursor < len(raw):
            nv, nf = struct.unpack_from("<II", raw, cursor)
            cursor += 8
            v = np.frombuffer(raw, "<f4", nv*3, cursor).reshape(-1, 3)
            cursor += nv*12
            f = np.frombuffer(raw, "<i4", nf, cursor).reshape(-1, 3)
            cursor += nf*4
            alpha = key in SOFT or key.endswith("Leaves") or (key in ("Fig","Mango") and index == 0)
            index += 1
            # Terrain sources come in at ground level. The writing desk and
            # the fittings on the dais have their own elevated origins.
            if not interior:
                f = f[v[:, 1][f].max(1) > .023]
            if not len(f):
                continue
            for transform in transforms:
                a = np.asarray(transform, "f").reshape(4, 3)
                p = (v @ a[:3])+a[3]
                if p[:, 1].max() < .025:
                    continue
                vertices.append(p)
                faces.append(f+n)
                soft.append(np.full(len(f),alpha, bool))
                n += len(p)
    scene = EmbreeScene()
    mesh = TriangleMesh(scene, np.ascontiguousarray(np.vstack(vertices), "f"),
                        np.ascontiguousarray(np.vstack(faces), "i"))
    return scene, mesh, np.concatenate(soft), hashcode.hexdigest()[:20]
