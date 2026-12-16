"""Store matching ornaments in one skinned surface, with each section's own bindings."""

import numpy as np


def join_parts(build, mesh, material, sections, wood=False):
    positions = []
    normals = []
    coords = []
    triangles = []
    joints = []
    weights = []
    tones = []
    offset = 0
    for part, bind in sections:
        p = np.asarray(part.verts)
        bindings = np.zeros((len(p), 4), dtype=np.uint16)
        influence = np.zeros((len(p), 4))
        anchors=getattr(part,"attachments",p)
        if len(anchors)!=len(p):raise ValueError('No joint anchor for a jewel')
        for i, point in enumerate(anchors):
            for k, (joint, amount) in enumerate(bind(point)):
                bindings[i, k] = joint
                influence[i, k] = amount
        positions.append(p)
        normals.append(np.asarray(part.normals))
        coords.append(np.asarray(part.uv))
        joints.append(bindings)
        weights.append(influence)
        triangles.append(np.asarray(part.indices) + offset)
        offset += len(p)
        if wood:
            n = normals[-1]
            cut = np.cos(5.0 * np.arctan2(n[:, 2], n[:, 0]) + 0.85 * n[:, 1])
            grain = 0.78 + 0.13 * cut + 0.07 * np.sin(p[:, 1] * 259.0 + p[:, 0] * 114.0)
            tones.append(np.column_stack((grain, grain * 0.96, grain * 0.93, np.ones(len(p)))))
    attrs = {
        "POSITION": build.array(np.vstack(positions)),
        "NORMAL": build.array(np.vstack(normals)),
        "TEXCOORD_0": build.array(np.vstack(coords)),
        "JOINTS_0": build.array(np.vstack(joints), "VEC4", 5123),
        "WEIGHTS_0": build.array(np.vstack(weights)),
    }
    if wood:
        attrs["COLOR_0"] = build.array(np.vstack(tones))
    mesh["primitives"].append(
        {
            "attributes": attrs,
            "indices": build.array(np.concatenate(triangles), "SCALAR", 5123),
            "material": material,
        }
    )
