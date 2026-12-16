"""Neutral painted eyes and coordinated gaze for the two separately modelled eye domes."""

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components


def groups(points, faces):
    welded, group = np.unique(np.round(points, 6), axis=0, return_inverse=True)
    t = group[faces]
    graph = coo_matrix(
        (np.ones(t.size), (t.ravel(), t[:, [1, 2, 0]].ravel())), shape=(len(welded), len(welded))
    )
    _, labels = connected_components(graph, directed=False)
    sides = []
    for which in (-1, 1):
        candidates = np.flatnonzero(
            (welded[:, 1] > 0.080)
            & (welded[:, 1] < 0.101)
            & (which * welded[:, 0] > 0.019)
            & (which * welded[:, 0] < 0.043)
        )
        roots = labels[candidates]
        # The compact dome is separate from the face and centred on the eye opening.
        choices = [i for i in np.unique(roots) if 20 <= np.count_nonzero(labels == i) < 140]
        if len(choices) != 1:
            raise ValueError("Expected one eye dome on each side")
        sides.append(labels[group] == choices[0])
    return sides


def gaze(name, points, delta, eyes):
    turn = {
        "LookLeft": (0.33, 0.0),
        "LookRight": (-0.33, 0.0),
        "LookUp": (0.0, -0.22),
        "LookDown": (0.0, 0.23),
    }
    if name not in turn:
        return delta
    yaw, pitch = turn[name]
    cy, sy, cx, sx = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch)
    rotation = np.array([[cy, sy * sx, sy * cx], [0.0, cx, -sx], [-sy, cy * sx, cy * cx]])
    for mask in eyes:
        p = points[mask].astype(float)
        # Fitting the spherical cap keeps its centre stationary through a change of gaze.
        fit = np.linalg.lstsq(np.column_stack((2 * p, np.ones(len(p)))), (p * p).sum(1), rcond=None)[0]
        delta[mask] = (p - fit[:3]) @ (rotation - np.eye(3)).T
    return delta


def margins(color, x, y, z):
    """Place lashes, lid fold, waterline and inner corner on the deforming skin."""
    t = x * 1000.0
    mm = y * 1000.0
    upper = np.interp(t, [16, 20, 25, 31, 35, 39, 43, 49], [90, 91.4, 94.4, 95.3, 95.1, 94, 91.5, 92.3])
    lower = np.interp(t, [16, 21, 24, 27, 32, 36, 40, 43], [90, 88.6, 86.8, 85.5, 85.3, 85.6, 87.3, 89.8])
    falloff = np.clip((z - 0.079) / 0.010, 0.0, 1.0)
    span = np.clip((t - 15.0) / 6.0, 0.0, 1.0) * np.clip((49.0 - t) / 6.0, 0.0, 1.0) * falloff
    lash = np.exp(-(((mm - upper) / 1.15) ** 2))
    fold = np.exp(-(((mm - upper - 3.4) / 0.90) ** 2))
    edge = np.exp(-(((mm - lower) / 0.86) ** 2))
    tear = np.exp(-(((mm - lower + 0.97) / 0.59) ** 2))
    line = span * (0.93 * lash + 0.45 * fold + 0.62 * edge)
    color += np.minimum(line, 0.94)[:, None] * ([31, 16, 12] - color)
    color += (span * tear)[:, None] * [23.0, 15.0, 10.0]
    return color


def iris(albedo, uv, eyes):
    h, w = albedo.shape[:2]
    coords = uv[eyes[0]]
    lo = coords.min(0)
    hi = coords.max(0)
    centre = 0.5 * (lo + hi)
    spread = (hi - lo) * 0.5
    # Both domes share this small atlas island and use their own gaze rotations.
    y, x = np.mgrid[int(lo[1] * h) - 2 : int(hi[1] * h) + 3, int(lo[0] * w) - 2 : int(hi[0] * w) + 3]
    u = ((x + 0.5) / w - centre[0]) / spread[0]
    v = ((y + 0.5) / h - centre[1]) / spread[1]
    r = np.hypot(u, v - 0.022)
    theta = np.arctan2(v - 0.022, u)
    shade = np.clip(0.68 + 0.30 * (1.0 - np.minimum(np.hypot(u, v), 1.0)) + 0.07 * v, 0.0, 1.0)
    sclera = shade[:, :, None] * [206.0, 191.0, 172.0]
    rim = np.clip((0.380 - r) * 38.0, 0.0, 1.0)
    light = 7.0 * np.sin(theta * 29.0 + 0.4 * np.sin(theta * 7.0)) + 3.0 * np.cos(theta * 51.0)
    gold = np.clip((v + 0.27) * 1.7, 0.0, 1.0)
    pigment = np.array([49.0, 28.0, 16.0]) + ((0.93 * light + 22.0 * gold) * np.clip(r / 0.36, 0.0, 1.0))[
        :, :, None
    ] * [1.0, 0.76, 0.47]
    limbal = np.clip((r - 0.273) / 0.076, 0.0, 1.0)[:, :, None]
    pigment = pigment * (1.0 - 0.64 * limbal) + (0.64 * limbal) * [13.0, 9.0, 8.0]
    pupil = np.clip((0.188 - r) * 40.0, 0.0, 1.0)[:, :, None]
    pigment = pigment * (1.0 - pupil) + [11.0, 7.0, 6.0] * pupil
    rgb = sclera * (1.0 - rim[:, :, None]) + pigment * rim[:, :, None]
    # The upper lid shades the iris. Keep the corneal reflection inside the
    # visible opening even when he glances up towards Vishvamitra.
    lid = 1.0 - 0.39 * np.clip((0.068 - v) / 0.34, 0.0, 1.0)
    rgb *= lid[:, :, None]
    glint = np.exp(-(((u + 0.118) / 0.056) ** 2) - ((v + 0.024) / 0.046) ** 2)
    glint += 0.56 * np.exp(-(((u + 0.007) / 0.030) ** 2) - ((v + 0.051) / 0.031) ** 2)
    rgb += glint[:, :, None] * [269.0, 262.0, 242.0]
    albedo[y, x] = rgb
