"""Lay the larger anatomical planes into the skin texture once, in rest-mesh coordinates."""

import numpy as np
from scipy.ndimage import distance_transform_edt
from torso_paint import project


def feather_gutters(image, filled, radius):
    distance, nearest = distance_transform_edt(~filled, return_indices=True)
    rim = (~filled) & (distance <= radius)
    image[rim] = image[nearest[0, rim], nearest[1, rim]]


def tone(p):
    x, y, z = p.T
    width = np.abs(x)
    # Corrective colour follows bone landmarks rather than a pre-lit front photograph.
    front = np.clip((z + 0.007) / 0.093, 0.0, 1.0)
    back = np.clip((-z + 0.006) / 0.080, 0.0, 1.0)
    collar = 1.484 - 0.036 * np.cos(np.minimum(width / 0.164, 1.0) * np.pi * 0.82)
    collar_mask = np.exp(-(((width - 0.080) / 0.084) ** 4))
    clavicle = collar_mask * (
        5.6 * np.exp(-(((y - collar) / 0.010) ** 2)) - 6.8 * np.exp(-(((y - collar + 0.016) / 0.015) ** 2))
    )
    # The paired ridges turn out towards the ear as they leave the collar.
    height = np.clip((y - 1.461) / 0.105, 0.0, 1.0)
    track = width - (0.011 + 0.031 * height)
    ridge = 11.5 * np.exp(-((track / 0.012) ** 2)) - 8.7 * np.exp(-(((track - 0.017) / 0.010) ** 2))
    clavicle += np.sin(height * np.pi) * (ridge - 7.0 * np.exp(-((x / 0.018) ** 2)))
    pec = 1.310 + 0.018 * np.cos((width - 0.072) * 19.0)
    breast = np.exp(-(((width - 0.088) / 0.076) ** 4)) * (
        7.0 * np.exp(-(((y - pec - 0.051) / 0.053) ** 2)) - 6.6 * np.exp(-(((y - pec) / 0.019) ** 2))
    )
    sternum = -3.8 * np.exp(-((x / 0.016) ** 2) - ((y - 1.372) / 0.089) ** 4)
    oblique = width - (0.117 - (y - 1.17) * 0.32)
    abdomen = np.exp(-(((y - 1.18) / 0.111) ** 4)) * (
        -4.1 * np.exp(-((oblique / 0.015) ** 2)) + 2.8 * np.exp(-(((oblique + 0.027) / 0.022) ** 2))
    )
    scapula = width - (0.099 + 0.31 * (y - 1.365))
    shoulder_blade = np.exp(-(((y - 1.386) / 0.106) ** 4)) * (
        5.2 * np.exp(-(((scapula - 0.009) / 0.041) ** 2)) - 5.7 * np.exp(-(((scapula + 0.043) / 0.020) ** 2))
    )
    spine = -4.9 * np.exp(-((x / 0.019) ** 2) - ((y - 1.33) / 0.154) ** 4)
    deltoid_edge = 1.459 - 0.35 * (width - 0.212)
    shoulder = np.exp(-(((width - 0.241) / 0.090) ** 4)) * (
        6.2 * np.exp(-(((y - deltoid_edge - 0.041) / 0.034) ** 2))
        - 4.5 * np.exp(-(((y - deltoid_edge + 0.009) / 0.013) ** 2))
    )
    biceps = 4.9 * np.exp(-(((width - 0.362) / 0.072) ** 2) - ((y - 1.458) / 0.054) ** 2)
    triceps = 4.2 * np.exp(-(((width - 0.368) / 0.095) ** 2) - ((y - 1.439) / 0.057) ** 2)
    return (
        front * (clavicle + breast + sternum + abdomen + biceps)
        + back * (shoulder_blade + spine + triceps)
        + shoulder
    )


def body_paint(rgb, points, uv, triangles):
    h, w = rgb.shape[:2]
    correction = np.zeros_like(rgb)
    mask = np.zeros((h, w), bool)
    for ids in triangles:
        v = points[ids]
        if v[:, 1].max() < 1.04 or v[:, 1].min() > 1.565 or np.abs(v[:, 0]).min() > 0.57:
            continue
        c = uv[ids] * [w, h] - 0.5
        a, b = np.maximum(np.floor(c.min(0)).astype(int), 0)
        e, f = np.minimum(np.ceil(c.max(0)).astype(int) + 1, [w, h])
        if e <= a or f <= b:
            continue
        m = (c[1:] - c[0]).T
        if abs(np.linalg.det(m)) < 1.0e-7:
            continue
        yy, xx = np.mgrid[b:f, a:e]
        at = (np.stack((xx, yy), axis=-1) - c[0]) @ np.linalg.inv(m).T
        valid = (at.min(2) >= -0.0003) & (at.sum(2) <= 1.0003)
        pos = v[0] + at[valid] @ (v[1:] - v[0])
        ys, xs = yy[valid], xx[valid]
        target, weight = project(pos)
        planes = tone(pos)[:, None] * [1.0, 0.82, 0.65]
        correction[ys, xs] = target * weight[:, None] + (1.89 - 0.24 * weight[:, None]) * planes
        mask[yy[valid], xx[valid]] = True
    feather_gutters(correction, mask, 5)
    return np.clip(rgb + correction, 0, 255)
