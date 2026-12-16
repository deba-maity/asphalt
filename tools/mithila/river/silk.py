"""Give the free edges of the uttariya secondary motion about their supporting leg."""

import numpy as np
from portrait import smooth


def add_silk_joints(build, bones):
    add_joints(build,bones,[
        ("RoadSilkThigh", "thigh_r", [-0.11, 0.87, 0.008]),
        ("RoadSilkCalf", "calf_r", [-0.159, 0.56, 0.027]),
    ])


def add_joints(build,bones,items):
    skin = build.doc["skins"][0]
    table = build.doc["accessors"][skin["inverseBindMatrices"]]
    view = build.doc["bufferViews"][table["bufferView"]]
    inverse = list(
        np.frombuffer(
            build.binary, dtype="<f4", count=table["count"] * 16, offset=view.get("byteOffset", 0)
        )
        .reshape(-1, 4, 4)
        .transpose(0, 2, 1)
        .copy()
    )
    nodes = build.doc["nodes"]
    for name, parent, pivot in items:
        joint = bones[parent]
        rest = np.eye(4)
        rest[:3, 3] = pivot
        local = inverse[joint] @ rest
        nodes[skin["joints"][joint]].setdefault("children", []).append(len(nodes))
        bones[name] = len(skin["joints"])
        skin["joints"].append(len(nodes))
        nodes.append({"name": name, "matrix": local.T.ravel().tolist()})
        inverse.append(np.linalg.inv(rest))
    skin["inverseBindMatrices"] = build.array(np.stack(inverse).transpose(0, 2, 1).reshape(-1, 16), "MAT4")


def bind_hem(points, coords, joints, weights, bones):
    # Both helpers have exactly the parent's skinning transform at neutral. Transfer
    # only the free cloth, so the rooted folds and waist retain their original support.
    gain = (1.0 - smooth(points[:, 1], 0.54, 0.956)) * (0.58 + 0.37 * (1.0 - np.asarray(coords)[:, 1]))
    mass = np.zeros((len(points), len(bones)))
    np.add.at(mass, (np.arange(len(points))[:, None], joints), weights)
    for name, parent in [("RoadSilkThigh", "thigh_r"), ("RoadSilkCalf", "calf_r")]:
        extra = gain * mass[:, bones[parent]]
        mass[:, bones[parent]] -= extra
        mass[:, bones[name]] += extra
    rank = np.argsort(-mass, axis=1, kind="stable")[:, :4]
    amount = np.take_along_axis(mass, rank, axis=1)
    return rank, amount / np.maximum(amount.sum(1, keepdims=True), 1e-8)
