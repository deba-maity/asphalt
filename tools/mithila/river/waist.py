"""Seat the wrapped waist and its chased sun clasp between both garment panels."""

import math
import numpy as np
from PIL import Image, ImageDraw
from forge_trial_costumes import Part
from neck import ART
from uttariya import intersection
from draping import skin_bind
from scipy.spatial import cKDTree


def paint_girdle():
    w, h = 896, 224
    y, x = np.mgrid[:h, :w]
    theta = x / w * math.tau
    roll = np.cos(y / h * math.pi * 6.0 + 0.84 * np.sin(theta * 1.9))
    thread = 1.4 * np.sin(2.3 * x) + 1.2 * np.cos(1.8 * y)
    rgb = [29.0, 91.0, 82.0] + (7.8 * roll + thread)[:, :, None] * [0.72, 1.0, 0.76]
    image = Image.fromarray(np.uint8(np.clip(rgb, 0, 255)))
    ink = ImageDraw.Draw(image)
    # The continuous lower band has a hammered edge and alternating engraved leaves.
    ink.rectangle((0, 14, w, 93), fill=(164, 100, 37))
    for y0, width, color in [
        (16, 5, (239, 184, 82)),
        (24, 3, (125, 73, 31)),
        (30, 3, (222, 154, 54)),
        (78, 3, (223, 158, 56)),
        (83, 2, (123, 73, 29)),
        (91, 6, (237, 178, 71)),
    ]:
        ink.line((0, y0, w, y0), fill=color, width=width)
    for x0 in range(-28, w + 29, 28):
        ink.polygon(
            [(x0, 53), (x0 + 11, 36), (x0 + 22, 53), (x0 + 11, 72)],
            fill=(191, 124, 43),
            outline=(235, 176, 71),
            width=2,
        )
        ink.arc((x0 + 4, 42, x0 + 16, 62), 205, 100, fill=(119, 75, 32), width=3)
        ink.arc((x0 + 8, 44, x0 + 18, 65), 28, 229, fill=(236, 176, 72), width=2)
    for y0 in (149, 156, 202, 208):
        ink.line((0, y0, w, y0), fill=(163, 128, 56), width=2)
    image.save(ART / "road-rama-girdle.webp", quality=95, method=4)


def wrap(build, primitive, skin, skin_faces, joints, weights, pants, pant_faces, wrap_triangles):
    angles = np.linspace(0.0, math.tau, 81)
    heights = np.linspace(0.927, 1.112, 31)
    surface = np.concatenate((skin[skin_faces], pants[pant_faces], wrap_triangles))
    belt = surface[(surface[:, :, 1].max(1) > 0.921) & (surface[:, :, 1].min(1) < 1.12)]
    sections = np.full((len(heights), len(angles)), np.nan)
    for i, y in enumerate(heights):
        origin = np.array([0.0, y, -0.008])
        band = belt[(belt[:, :, 1].min(1) <= y) & (belt[:, :, 1].max(1) >= y)]
        for k, a in enumerate(angles):
            ray = np.array([math.sin(a), 0.0, math.cos(a)])
            hit = intersection(origin, ray, band, closest=False)
            if hit and 0.065 < hit[1] < 0.273:
                sections[i, k] = hit[1]
    for k, a in enumerate(angles):
        valid = np.isfinite(sections[:, k])
        if valid.sum() < 2:
            raise ValueError(f"Unmeasurable garment section at {a}")
        sections[:, k] = np.interp(heights, heights[valid], sections[valid, k])
    # Smooth only the angular contour to bridge the deep creases between individual trouser pleats.
    from scipy.ndimage import gaussian_filter1d

    ring = gaussian_filter1d(sections[:, :-1], 1.15, axis=1, mode="wrap")
    sections = np.column_stack((ring, ring[:, 0]))
    rows = []
    levels = np.linspace(0.0, 1.0, 19)
    for t in levels:
        points = []
        for k, a in enumerate(angles):
            y = 1.016 + 0.008 * np.sin(a - 0.13) + 0.004 * np.sin(2.0 * a) + 0.099 * (t - 0.50)
            r = np.interp(y, heights, sections[:, k])
            r += (
                0.0075
                + 0.0037 * np.cos(t * math.tau * 2.5 + 0.81 * np.sin(2.0 * a))
                + 0.0028 * np.sin(np.pi * t)
            )
            points.append([r * np.sin(a), y, -0.008 + r * np.cos(a)])
        rows.append(points)
    cloth = Part()
    cloth.grid(rows, 0, closed=True)
    p = np.array(cloth.verts)
    valid = (skin[:, 1] > 0.95) & (skin[:, 1] < 1.16) & (abs(skin[:, 0]) < 0.25)
    bone, amount = skin_bind(p, skin[valid], joints[valid], weights[valid], cKDTree(skin[valid]))
    primitive["attributes"] = {
        "POSITION": build.array(p),
        "NORMAL": build.array(cloth.normals),
        "TEXCOORD_0": build.array(cloth.uv),
        "JOINTS_0": build.array(bone, "VEC4", 5123),
        "WEIGHTS_0": build.array(amount),
    }
    primitive["indices"] = build.array(cloth.indices, "SCALAR", 5123)
    # Seat the medallion just right of the centre line so the diagonal sash meets its upper rim.
    a = 0.115
    y = 1.016 + 0.008 * np.sin(a - 0.13) + 0.004 * np.sin(2.0 * a) - 0.027
    front = intersection(
        np.array([0.0, y, -0.008]),
        np.array([np.sin(a), 0.0, np.cos(a)]),
        p[np.array(cloth.indices).reshape(-1, 3)],
        closest=False,
    )
    center = np.array([0.0, y, -0.008]) + np.array([np.sin(a), 0.0, np.cos(a)]) * (front[1] + 0.005)
    b, w = skin_bind(center[None], skin[valid], joints[valid], weights[valid], cKDTree(skin[valid]))
    return medallion(center, a), list(zip(b[0], w[0]))


def medallion(center, azimuth):
    part = Part()
    right = np.array([np.cos(azimuth), 0.0, -np.sin(azimuth)])
    up = np.array([0.0, 1.0, 0.0])
    front = np.array([np.sin(azimuth), 0.0, np.cos(azimuth)])
    # The concentric bevels and alternating boss form one closed embossed surface.
    rows = []
    steps = np.linspace(0.0, math.tau, 65)
    profile = [
        (0.001, 0.0),
        (0.023, 0.0),
        (0.027, 0.002),
        (0.027, 0.004),
        (0.025, 0.007),
        (0.022, 0.005),
        (0.019, 0.006),
        (0.016, 0.005),
        (0.011, 0.007),
        (0.007, 0.008),
        (0.006, 0.010),
        (0.0007, 0.012),
    ]
    for i, (r, z) in enumerate(profile):
        petal = np.ones_like(steps) + (0.14 * np.cos(8.0 * steps) if 6 <= i <= 8 else 0.0)
        relief = z + (0.0019 * np.cos(8.0 * steps) if 6 <= i <= 8 else 0.0)
        rows.append(
            center
            + r * petal[:, None] * (np.cos(steps)[:, None] * right + np.sin(steps)[:, None] * up)
            + np.asarray(relief)[..., None] * front
        )
    part.grid(rows, 0, closed=True, outward=-front)
    return part
