"""Check Bharata's two hands against the actual sole surfaces at five points in his offering."""
import json
import os
from pathlib import Path

import numpy as np

from compile_performance_assets import ROOT, Source


def sole_surface(source):
    primitive = source.doc["meshes"][0]["primitives"][0]
    positions = source.array(primitive["attributes"]["POSITION"])
    triangles = positions[source.array(primitive["indices"]).reshape(-1, 3)]
    y = triangles[:, :, 1]
    flat = np.ptp(y, axis=1) < .00001
    levels, counts = np.unique(np.round(y[flat, 0], 5), return_counts=True)
    lower, upper = sorted(levels[np.argsort(counts)[-2:]])
    projected = triangles[flat & (abs(y[:, 0] - upper) < .00001)][:, :, [0, 2]]
    return projected, float(lower), float(upper)


def over_sole(points, triangles):
    hit = np.zeros(len(points), dtype=bool)
    for a, b, c in triangles:
        ab, ac = b - a, c - a
        determinant = ab[0] * ac[1] - ab[1] * ac[0]
        if abs(determinant) < 1e-10:
            continue
        offset = points - a
        u = (offset[:, 0] * ac[1] - offset[:, 1] * ac[0]) / determinant
        v = (ab[0] * offset[:, 1] - ab[1] * offset[:, 0]) / determinant
        hit |= (u >= 0) & (v >= 0) & (u + v <= 1)
    return hit


def main():
    actors = ROOT / "ramayana/actors"
    user_data = Path(os.environ["APPDATA"]) / "RamayanaBowAndBough"
    bones = json.loads((user_data / "court-deformation.json").read_text())
    props = json.loads((user_data / "court-padukas.json").read_text())
    body = Source(actors / "bharata.glb")
    soles, lower, upper = sole_surface(Source(actors / "sandals.glb"))
    names = [body.doc["nodes"][i]["name"] for i in body.doc["skins"][0]["joints"]]
    surface = next(p for p in body.doc["meshes"][0]["primitives"] if body.doc["materials"][p["material"]]["name"] == "Skin")
    attr = surface["attributes"]
    rest, joints, weights = (body.array(attr[k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
    hands = {}
    for side in ("l", "r"):
        indices = [i for i, n in enumerate(names) if n.endswith("_" + side)
                   and n.split("_")[0] in ("hand", "index", "middle", "thumb", "ring", "pinky")]
        hands[side] = (weights * np.isin(joints, indices)).sum(1) > .60
    results = []
    for name, prop in props.items():
        m = np.asarray([bones[name][n] for n in names]).transpose(0, 2, 1)
        transform = (m[joints] * weights[:, :, None, None]).sum(1)
        posed = np.einsum("nij,nj->ni", transform[:, :, :3], rest) + transform[:, :, 3]
        basis = np.asarray(prop[:3]).T
        local = (posed - prop[3]) @ basis
        for side, mask in hands.items():
            hand = local[mask]
            height = hand[over_sole(hand[:, [0, 2]], soles), 1]
            projection = max(0., float(height.max() - upper)) * 1000.
            contact = float(np.min(abs(height - lower))) * 1000.
            results.append({"pose": name, "hand": side, "samples_over_soles": len(height),
                            "above_wood_mm": round(projection, 3), "closest_to_underside_mm": round(contact, 3)})
            if projection > 1. or contact > 2.:
                raise RuntimeError(f"{name} {side} lost contact with the sandals")
    path = ROOT / "source_assets/ramayana-paduka-contact.json"
    path.write_text(json.dumps({"unit": "millimetres", "samples": results}, indent=2) + "\n", encoding="utf-8")
    print(f"{len(results)} palm and sole checks passed")


if __name__ == "__main__":
    main()
