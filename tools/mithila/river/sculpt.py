"""Refine long edges along the facial silhouette while keeping all expression channels."""

import numpy as np


def refine(points, normals, uv, faces, eye_mask):
    edges = np.sort(np.concatenate((faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]])), axis=1)
    edges = np.unique(edges, axis=0)
    a, b = edges.T
    centre = 0.5 * (points[a] + points[b])
    length = np.linalg.norm(points[b] - points[a], axis=1)
    facial = (
        ((centre[:, 2] > 0.015) | (abs(centre[:, 0]) > 0.062))
        & (centre[:, 1] > -0.017)
        & (centre[:, 1] < 0.164)
    )
    # Resolve the chin, nasal tip and helix more finely than broad planes.
    # The original lid and lip contact edges stay intact in every shape.
    x, y, z = centre.T
    outline = (abs(x) < 0.033) & (z > 0.088) & ((y < 0.014) | ((y > 0.042) & (y < 0.087)))
    outline |= (abs(x) > 0.066) & (abs(z) < 0.025) & (y > 0.043)
    keep = (facial | outline) & ~eye_mask[a] & ~eye_mask[b] & (length > np.where(outline, 0.0044, 0.0092))
    chosen = edges[keep]
    a, b = chosen.T
    # Weld the normal at texture seams for the curved midpoint calculation.
    _, geometric = np.unique(np.round(points, 6), axis=0, return_inverse=True)
    shared = np.zeros((geometric.max() + 1, 3))
    np.add.at(shared, geometric, normals)
    shared /= np.maximum(np.linalg.norm(shared, axis=1, keepdims=True), 1e-8)
    mid = (points[a] + points[b]) * 0.5
    support_a = shared[geometric[a]]
    support_b = shared[geometric[b]]
    bend = -0.30 * (
        support_a * ((mid - points[a]) * support_a).sum(1)[:, None]
        + support_b * ((mid - points[b]) * support_b).sum(1)[:, None]
    )
    limit = np.minimum(0.0022, 0.14 * length[keep])
    bend *= np.minimum(1.0, limit / np.maximum(np.linalg.norm(bend, axis=1), 1e-8))[:, None]
    final_p = np.vstack((points, mid + bend))
    normal = normals[a] + normals[b]
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-8)
    final_n = np.vstack((normals, normal))
    final_uv = np.vstack((uv, (uv[a] + uv[b]) * 0.5))
    new = {tuple(edge): len(points) + i for i, edge in enumerate(chosen)}
    triangles = []
    for face in faces:
        verts = list(map(int, face))
        m = [new.get(tuple(sorted((verts[i], verts[(i + 1) % 3])))) for i in range(3)]
        count = sum(k is not None for k in m)
        if count == 0:
            triangles.append(verts)
            continue
        if count == 3:
            x, y, z = verts
            xy, yz, zx = m
            triangles.extend(((x, xy, zx), (xy, y, yz), (zx, yz, z), (xy, yz, zx)))
            continue
        # Rotate the triangle so its split edges begin at index zero.
        start = next(i for i in range(3) if m[i] is not None and (count == 1 or m[(i + 1) % 3] is not None))
        x, y, z = verts[start:] + verts[:start]
        xy, yz, _ = m[start:] + m[:start]
        if count == 1:
            triangles.extend(((x, xy, z), (xy, y, z)))
        else:
            triangles.extend(((x, xy, z), (xy, yz, z), (xy, y, yz)))
    return final_p, final_n, final_uv, np.asarray(triangles), chosen


def extend_expression(delta, edges):
    a, b = edges.T
    return np.vstack((delta, 0.5 * (delta[a] + delta[b])))
