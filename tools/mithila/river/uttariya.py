"""Cut Rama's diagonal uttariya and its falling panel against the body they move with."""

import numpy as np
from forge_trial_costumes import Part
from draping import skin_bind
from contact import FittedSurface, settle
from silk import bind_hem
from portrait import smooth
from scipy.spatial import cKDTree


def intersection(origin, direction, triangles, closest=True):
    """Return the intersection and barycentric coordinates on the actual cloth or skin."""
    a = triangles[:, 0]
    e1, e2 = triangles[:, 1] - a, triangles[:, 2] - a
    h = np.cross(direction, e2)
    det = np.sum(e1 * h, axis=1)
    inverse = np.divide(1.0, det, out=np.zeros_like(det), where=abs(det) > 1e-9)
    local = origin - a
    u = np.sum(local * h, axis=1) * inverse
    q = np.cross(local, e1)
    v = (q @ direction) * inverse
    depth = np.sum(e2 * q, axis=1) * inverse
    valid = (u >= -1e-5) & (v >= -1e-5) & (u + v <= 1.00001) & (depth > 0.0001)
    ix = np.flatnonzero(valid)
    if not len(ix):
        return None
    i = ix[np.argmin(depth[ix]) if closest else np.argmax(depth[ix])]
    return i, depth[i], np.array([1.0 - u[i] - v[i], u[i], v[i]])


def cross_body(skin, faces):
    # Cut the loop on the bias. Every warp crosses the chest, crests the shoulder
    # and turns down the back to the same fold at the opposite hip.
    axis = np.array([0.555, 0.832, 0.0])
    axis /= np.linalg.norm(axis)
    across = np.array([axis[1], -axis[0], 0.0])
    depth = np.array([0.0, 0.0, 1.0])
    centre = np.array([-0.013, 1.270, -0.004])
    geometry = skin[faces]
    region = (abs(geometry[:, :, 0]).min(1) < 0.248) & (geometry[:, :, 1].max(1) > 0.885)
    tris = geometry[region]
    theta = np.linspace(0.0, 2.0 * np.pi, 113)
    widths = np.linspace(0.0, 1.0, 19)
    result = []
    for v in widths:
        row = []
        for a in theta:
            ray = axis * np.cos(a) + depth * np.sin(a)
            # The fabric is narrower over the shoulder and flares across the ribs.
            width = 0.116 - 0.022 * max(0.0, np.cos(a)) ** 4
            origin = centre + (v - 0.5) * width * across
            hit = intersection(origin, ray, tris, closest=False)
            # The actual torso is open below its waistband. Let the back of the fold
            # turn under the girdle there, instead of extending it towards the crotch.
            tuck = (1.015 + 0.045 * (v - 0.5) - origin[1]) / ray[1] if ray[1] < -0.25 else np.inf
            if hit is None and not np.isfinite(tuck):
                raise ValueError(f"Open shoulder in road costume at warp {a}, weft {v}")
            if hit is None or tuck < hit[1]:
                radius = tuck
                n = ray
            else:
                i, radius, _ = hit
                n = np.cross(tris[i, 1] - tris[i, 0], tris[i, 2] - tris[i, 0])
                n /= max(np.linalg.norm(n), 1e-8)
                if np.dot(ray, n) < 0.0:
                    n = -n
            p = origin + ray * radius
            folds = (0.0065 + 0.0045 * np.cos(v * 4.5 * np.pi + 0.45 * np.sin(a * 2.0))) * (
                0.78 + 0.22 * np.sin(a) ** 2
            )
            # A slight bias towards the projecting ray avoids creasing where the skin
            # normals change rapidly on the trapezius.
            clearance = 0.003 + folds
            row.append(p + clearance * (0.65 * n + 0.35 * ray))
        result.append(row)
    p = np.asarray(result)
    # Smooth the sampled triangle planes along the warp, retaining the first and last selvages.
    unique = p[:, :-1]
    for _ in range(2):
        unique = 0.54 * unique + 0.23 * (np.roll(unique, 1, axis=1) + np.roll(unique, -1, axis=1))
    p = np.concatenate((unique, unique[:, :1]), axis=1)
    cloth = Part()
    cloth.grid(p, 0, closed=True, outward=(0.555, 0.832, 0.0))
    length = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(p[len(widths) // 2], axis=0), axis=1))]
    cloth.uv = [(u / length[-1] * 4.0, v) for v in widths for u in length]
    return cloth


def falling_panel(pants, faces):
    # The painted front selvage runs from the far side of the folded waist to the
    # outside of Rama's right knee. The rest of the fabric wraps around that thigh.
    triangles = pants[faces]
    heights = np.linspace(0.0, 1.0, 45)
    across = np.linspace(0.0, 1.0, 22)
    rows = []
    for t in heights:
        row = []
        for v in across:
            y = 1.046 - 0.618 * t + 0.107 * v * t**1.8 + 0.022 * np.sin(v * np.pi) * t
            x0 = -0.138 * (1.0 - smooth(y, 0.72, 1.04))
            z0 = -0.005
            a = np.interp(t, [0.0, 0.19, 0.43, 0.70, 1.0], [0.78, 0.39, -0.02, -0.61, -1.27])
            a -= (0.79 + 1.68 * (1.0 - t) ** 0.76) * v
            ray = np.array([np.sin(a), 0.0, np.cos(a)])
            origin = np.array([x0, y, z0])
            mask = (triangles[:, :, 1].min(1) <= y) & (triangles[:, :, 1].max(1) >= y)
            hit = intersection(origin, ray, triangles[mask])
            waist_radius = np.interp(y, [0.925, 1.045], [0.206, 0.169])
            waist_depth = np.interp(y, [0.925, 1.045], [0.156, 0.129])
            abdomen = 1.0 / np.hypot(ray[0] / waist_radius, ray[2] / waist_depth)
            wrap = 1.0 / np.hypot(ray[0] / 0.132, ray[2] / 0.150)
            r = hit[1] if hit else wrap
            waist = smooth(y, 0.886, 1.018)
            r += (abdomen - r) * waist
            folds = (0.006 + 0.011 * (0.5 + 0.5 * np.cos(v * 7.0 * np.pi + t * 3.0)) ** 1.4) * (
                0.50 + 0.50 * np.sin(np.pi * t)
            )
            r += 0.001 + (0.012 + folds) * (1.0 - smooth(y, 0.942, 1.042)) + 0.024 * t**2
            row.append(origin + ray * r)
        rows.append(row)
    grid = np.asarray(rows)
    for _ in range(2):
        grid[1:-1] = 0.66 * grid[1:-1] + 0.17 * (grid[:-2] + grid[2:])
    cloth = Part()
    cloth.grid(grid, 0, outward=(0.0, 0.0, 1.0))
    length = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(grid[:, 0], axis=0), axis=1))]
    # The bright, broad floral border is woven along the free front hem.
    cloth.uv = [(at / 0.43, v) for at in length for v in across]
    return cloth


def dress_wrap(
    build,
    primitive,
    skin,
    skin_faces,
    skin_normals,
    body_joints,
    body_weights,
    pants,
    pants_faces,
    pant_joints,
    pant_weights,
    bones,
    supporting_strap,
):
    sash = cross_body(skin, skin_faces)
    panel = falling_panel(pants, pants_faces)
    sash_positions = np.asarray(sash.verts)
    panel_positions = np.asarray(panel.verts)
    center = skin[skin_faces].mean(1)
    trunk = (abs(center[:, 0]) < 0.27) & (center[:, 1] > 0.94) & (center[:, 1] < 1.565)
    shell = FittedSurface(skin, skin_normals, skin_faces[trunk])
    # A radial cut may graze the underside of the deltoid. Seat each warp on the
    # outer surface and carry that triangle's weights into the moving cloth.
    rise = smooth(sash_positions[:, 1], 1.055, 1.17)
    offset = (0.0045 + 0.0035 * smooth(sash_positions[:, 1], 1.34, 1.48)) * rise
    blade = smooth(-sash_positions[:, 2], 0.018, 0.069) * smooth(sash_positions[:, 1], 1.32, 1.457)
    offset += 0.012 * blade
    sash_positions, a, b = settle(sash_positions, shell, body_joints, body_weights, offset)
    # Where the leather and silk cross, the wider garment lies on the strap.
    # Carry that contact through the same spine weights as the underlying cloth.
    support, normal, _, _ = supporting_strap.nearest(sash_positions)
    difference = support - sash_positions
    distance = np.linalg.norm(difference, axis=1)
    near = 1.0 - smooth(distance, 0.012, 0.044)
    lift = np.clip(np.sum(difference * normal, axis=1) + 0.009, 0.0, 0.016)
    sash_positions += normal * (near * lift)[:, None]
    sash_points = sash_positions.reshape(19, 113, 3)
    normals = Part()
    normals.grid(sash_points, 0, closed=True, outward=(0.555, 0.832, 0.0))
    sash.normals = normals.normals
    # Keep the falling hem on the near leg as the other knee passes behind it.
    near = pants[:, 0] < 0.018
    c, d = skin_bind(
        panel_positions, pants[near], pant_joints[near], pant_weights[near], cKDTree(pants[near])
    )
    c, d = bind_hem(panel_positions, panel.uv, c, d, bones)
    p = np.vstack((sash_positions, panel_positions))
    normal = np.vstack((sash.normals, panel.normals))
    uv = np.vstack((sash.uv, panel.uv))
    triangles = np.r_[np.asarray(sash.indices), np.asarray(panel.indices) + len(sash_positions)].reshape(
        -1, 3
    )
    primitive["attributes"] = {
        "POSITION": build.array(p),
        "NORMAL": build.array(normal),
        "TEXCOORD_0": build.array(uv),
        "JOINTS_0": build.array(np.vstack((a, c)), "VEC4", 5123),
        "WEIGHTS_0": build.array(np.vstack((b, d))),
    }
    primitive["indices"] = build.array(triangles.ravel(), "SCALAR", 5123)
    return p, triangles
