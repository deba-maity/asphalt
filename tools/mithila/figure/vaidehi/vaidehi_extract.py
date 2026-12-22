"""Sample Vaidehi's actual Blender surface on a compact game lattice.

Coordinates are millimetres in the original (x, forward, elevation) frame.
Run in Blender 4.5 background mode with -- source.blend head.npz
"""
from pathlib import Path
import sys

import numpy as np


def read_sculpt(path):
    import bpy
    bpy.ops.wm.open_mainfile(filepath=str(Path(path).resolve()), load_ui=False)
    mesh, = [o.data for o in bpy.context.scene.objects
             if o.type == "MESH" and "face & cranium" in o.name]
    n = len(mesh.vertices)
    p = np.empty((n, 3), dtype=np.float32)
    rgb = np.empty((n, 4), dtype=np.float32)
    rough = np.empty(n, dtype=np.float32)
    normal = np.empty((n, 3), dtype=np.float32)
    mesh.vertices.foreach_get("co", p.ravel())
    mesh.color_attributes["Pigment"].data.foreach_get("color", rgb.ravel())
    mesh.attributes["Skin finish"].data.foreach_get("value", rough)
    mesh.vertices.foreach_get("normal", normal.ravel())
    p[:, 1] *= -1
    normal[:, 1] *= -1
    loops = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", loops)
    return dict(p=p, rgb=rgb[:, :3], rough=rough, normal=normal, quads=loops.reshape(-1, 4))


def grid():
    # Parameter values at the original Blender sculpt's sample sites.
    front = np.r_[np.linspace(0, 16, 45)[:-1], np.linspace(16, 47, 77)[:-1],
                  np.linspace(47, 61, 26)]
    half = np.r_[np.arcsin(front / 69.),
                 np.linspace(np.arcsin(61/69.), np.pi, 107)[1:]]
    theta = np.r_[-half[:0:-1], half[:-1]]
    rows = np.r_[np.linspace(-102.99, -78, 34)[:-1], np.linspace(-78, -61, 48),
                 np.linspace(-61, -15, 126), np.linspace(-15, 0, 45)[1:],
                 np.linspace(0, 16, 51), np.linspace(16, 65, 52)[1:],
                 np.linspace(65, 119, 62)[1:]]
    return theta, rows


def restore_grid(src):
    """Follow the original quads to recover merged vertices at the two seams."""
    theta, rows = grid()
    p, quads = src["p"], src["quads"]
    w = len(theta)
    idx = np.empty((len(rows), w), dtype=np.int32)
    first = np.flatnonzero(np.abs(p[:, 0]) < 1.e-6)
    mouth_z = rows[82] - .098 * (rows[82] + 17)
    middle, = first[np.abs(p[first, 2] - mouth_z) < 1.e-4]
    idx[:80] = np.arange(80 * w).reshape(-1, w)
    idx[82:250] = middle + np.arange(168 * w).reshape(-1, w)
    idx[252:] = len(p) + np.arange((252-len(rows))*w, 0).reshape(-1, w)
    for i in (80, 250):
        for offset, col in ((0, 0), (1, 3)):
            ring = idx[i-1 + offset*3]
            strip = quads[(quads[:, col] >= ring[0]) & (quads[:, col] <= ring[-1])]
            if not np.array_equal(strip[:, col], ring):
                raise ValueError("Unexpected Vaidehi sculpt topology")
            idx[i+offset] = strip[:, 3-col]
    if np.unique(idx).size != len(p):
        raise ValueError("Could not recover entire Vaidehi head")
    return idx


def samples():
    # Keep the exact canthi, commissures, cupid's bow, doubled lip and lid
    # margins and closely spaced rows through the alar notches.
    half = np.r_[0:44:3, 44, 45, 47:83:3, 83, 85, 88:119:3, 119, 120,
                 124:145:4, 145:247:5, 251]
    cols = 251 + np.r_[-half[:0:-1], half[:-1]]
    rows = np.r_[0, 1, 4:33:3, 33:72:3, 72:79:2, 79:84, 84:101:2,
                 101:140:4, 140:164:2, 164:206:5, 206:244:3, 244:249:2,
                 249:254, 254:301:3, 301:348:5, 352:410:5, 411, 413]
    return rows, cols


def close_pole(out, end, side, up):
    """Replace the collapsed final strip by a ring and centre fan.

    The authored crown terminates on a line and the chin on a pinhole.
    Reuse each terminal row's point budget and keep source indices stable
    for facial animation. Interpolate its radial profile and surface finish
    from the first intact ring, tapering the height quadratically.
    """
    centre, inner, outer = end[0], end[1:], side[1:]
    p = out["p"]
    p[centre] = .5 * (p[end].min(axis=0) + p[end].max(axis=0))
    p[inner] = p[centre] + np.array([.42, .42, .42**2]) * (p[outer] - p[centre])
    for key in ("rgb", "rough", "normal"):
        data = out[key]
        data[centre] = data[end].mean(axis=0)
        data[inner] = .58 * data[centre] + .42 * data[outer]
    n = out["normal"]
    n[end] /= np.linalg.norm(n[end], axis=1)[:, None]
    fan = np.column_stack([np.full_like(inner, centre), inner, np.roll(inner,-1)])
    ring = np.vstack([
        np.column_stack([inner[:-1], outer[:-1], outer[1:]]),
        np.column_stack([inner[:-1], outer[1:], inner[1:]]),
        [inner[-1], outer[-1], side[0]],
        [inner[-1], side[0], inner[0]],
        [inner[0], side[0], outer[0]],
    ])
    cap = np.vstack([fan, ring])
    return cap if up else cap[:, ::-1]


def check_head(head):
    """Verify surface orientation and leave only eye and mouth apertures."""
    p, f = head["p"][:, [0, 2, 1]], head["f"]
    normals = head["normal"][:, [0, 2, 1]]
    a, b, c = p[f].transpose(1, 0, 2)
    area = np.cross(b - a, c - a)
    if not (np.sum(area * normals[f].mean(axis=1), axis=1) > 0.).all():
        raise ValueError("Folded or zero-area triangle in Vaidehi head")
    edges = np.stack([f, np.roll(f, -1, axis=1)], axis=2).reshape(-1, 2)
    unique, counts = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True)
    boundary = unique[counts == 1]
    if (len(np.unique(edges, axis=0)) != len(edges) or counts.max() > 2
            or len(p) - len(unique) + len(f) != -1
            or not np.isin(head["q"][boundary], [-61., 0.]).all()):
        raise ValueError("Unexpected seam or non-manifold edge")


def game_head(src):
    theta, rows = grid()
    ir, ic = samples()
    index = restore_grid(src)[np.ix_(ir, ic)]
    th, q = np.meshgrid(theta[ic], rows[ir])
    front = np.cos(th) > .45
    x = np.abs(np.sin(th))
    parted = front & (((q == -61) & (53.24762718038892*x < 25.))
                      | ((q == 0) & (69*x > 16.001) & (69*x < 46.999)))
    upper = parted & (q == np.roll(q, 1, axis=0))
    # The static sculpt's weld tolerance joined the outer lip seam. Duplicate
    # those exact points for speech while welding both corners of each opening.
    lut = np.arange(th.size).reshape(th.shape)
    for i in np.flatnonzero(np.diff(q[:, 0]) == 0):
        lut[i+1, ~parted[i]] = lut[i, ~parted[i]]
    keep, rev = np.unique(lut, return_inverse=True)
    lut = rev.reshape(th.shape)
    source = index.flat[keep]
    out = {key: src[key][source] for key in ('p', 'normal', 'rgb', 'rough')}
    out.update(q=q.flat[keep], theta=th.flat[keep], upper=upper.flat[keep],
               source=source)
    # Follow the source winding in (x, elevation, forward) space. Split each
    # quad on its shorter diagonal, omitting bands across the apertures.
    regular = np.diff(q[1:-1, 0]) > 0
    left = lut[1:-2][regular]
    up = lut[2:-1][regular]
    a = left.ravel()
    b = np.roll(left, -1, axis=1).ravel()
    c = np.roll(up, -1, axis=1).ravel()
    d = up.ravel()
    p = out['p']
    choose = np.sum((p[a]-p[c])**2, axis=1) < np.sum((p[b]-p[d])**2, axis=1)
    faces = np.stack((a, b, c, a, c, d), axis=1)
    faces[~choose] = np.stack((a, b, d, b, c, d), axis=1)[~choose]
    chin = close_pole(out, lut[0], lut[1], False)
    crown = close_pole(out, lut[-1], lut[-2], True)
    out['f'] = np.vstack([chin, faces.reshape(-1, 3), crown]).astype(np.int32)
    check_head(out)
    return out


if __name__ == "__main__":
    head = game_head(read_sculpt(sys.argv[-2]))
    np.savez_compressed(sys.argv[-1], **head)
    print(len(head["p"]), "vertices,", len(head["f"]), "triangles")
