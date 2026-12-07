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
    r = np.hypot(u, v - 0.010)
    theta = np.arctan2(v - 0.010, u)
    shade = np.clip(0.68 + 0.30 * (1.0 - np.minimum(np.hypot(u, v), 1.0)) + 0.07 * v, 0.0, 1.0)
    sclera = shade[:, :, None] * [199.0, 183.0, 161.0]
    rim = np.clip((0.374 - r) * 36.0, 0.0, 1.0)
    light = 7.0 * np.sin(theta * 29.0 + 0.4 * np.sin(theta * 7.0)) + 3.0 * np.cos(theta * 51.0)
    gold = np.clip((v + 0.27) * 1.7, 0.0, 1.0)
    pigment = np.array([77.0, 52.0, 32.0]) + ((0.57 * light + 13.0 * gold) * np.clip(r / 0.36, 0.0, 1.0))[
        :, :, None
    ] * [1.0, 0.76, 0.47]
    limbal = np.clip((r - 0.273) / 0.076, 0.0, 1.0)[:, :, None]
    pigment = pigment * (1.0 - 0.64 * limbal) + (0.64 * limbal) * [30.0, 23.0, 20.0]
    pupil = np.clip((0.159 - r) * 40.0, 0.0, 1.0)[:, :, None]
    pigment = pigment * (1.0 - pupil) + [25.0, 20.0, 17.0] * pupil
    rgb = sclera * (1.0 - rim[:, :, None]) + pigment * rim[:, :, None]
    # The upper lid shades the iris. Keep the corneal reflection inside the
    # visible opening even when he glances up towards Vishvamitra.
    glint = np.exp(-(((u + 0.085) / 0.075) ** 2) - ((v + 0.023) / 0.052) ** 2)
    glint = glint**0.83
    rgb += glint[:, :, None] * [178.0, 169.0, 148.0]
    albedo[y, x] = rgb
