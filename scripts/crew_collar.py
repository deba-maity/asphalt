"""Match a dressed character's neck to the individual face above the garment."""
import cv2
import numpy as np
from PIL import Image


def _pixel(image, uv):
    h, w = image.shape[:2]
    x, y = np.clip(uv * [w, h] - .5, [0, 0], [w - 1, h - 1])
    i, j = int(x), int(y)
    k, l = min(w - 1, i + 1), min(h - 1, j + 1)
    fx, fy = x - i, y - j
    return (1 - fy) * ((1 - fx) * image[j, i] + fx * image[j, k]) + fy * ((1 - fx) * image[l, i] + fx * image[l, k])


def match_collar(body, face, garment, portrait):
    """Fit the lower ring to the photographed head and feather skin colour down the neck."""
    level = face[:, :, 2].min()
    edges = []
    for triangle in face:
        seam = triangle[np.abs(triangle[:, 2] - level) < .004]
        if len(seam) == 2 and np.linalg.norm(seam[1, :3] - seam[0, :3]) > .002:
            edges.append(seam)
    if not edges:
        return garment
    edges = np.asarray(edges)
    a, b = edges[:, 0], edges[:, 1]
    edge = b[:, :3] - a[:, :3]
    lengths = (edge * edge).sum(axis=1)
    colour = np.asarray(garment.convert("RGB"), dtype=float)
    head = np.asarray(portrait.convert("RGB"), dtype=float)
    rows = body.reshape(-1, body.shape[-1])
    ring = rows[np.abs(rows[:, 2] - level) < .004]
    ring = ring[np.unique(ring[:, :8].round(3), axis=0, return_index=True)[1]]
    origin = .5 * (ring[:, :2].max(axis=0) + ring[:, :2].min(axis=0))
    ring_angles = np.arctan2(ring[:, 1] - origin[1], ring[:, 0] - origin[0])
    changes = []
    for row in ring:
        t = np.clip(np.sum((row[:3] - a[:, :3]) * edge, axis=1) / lengths, 0, 1)
        candidate = a + (b - a) * t[:, None]
        distance = np.sum((candidate[:, :3] - row[:3]) ** 2, axis=1)
        # Strands behind the ear can cross the cutting plane, facing inward.
        cost = distance + 7 * np.maximum(0, .88 - candidate[:, 3:6] @ row[3:6])
        for idx in np.argsort(cost)[:6]:
            sample = _pixel(head, candidate[idx, 6:8])
            if sample[0] > 88 and sample[0] > sample[1] * 1.035:
                break
        target = candidate[idx]
        tint = np.clip(sample - _pixel(colour, row[6:8]), -54, 54)
        changes.append(np.r_[target[:6] - row[:6], tint, target[8:] - row[8:]])
    changes = np.asarray(changes)
    # Position, normals and all four skinning influences must agree in motion.
    selected = (rows[:, 2] <= level + .004) & (rows[:, 2] > level - 6.8) & (np.abs(rows[:, 0] - origin[0]) < 9)
    strip = rows[selected].copy()
    angles = np.arctan2(strip[:, 1] - origin[1], strip[:, 0] - origin[0])
    angular = np.abs(np.arctan2(np.sin(angles[:, None] - ring_angles), np.cos(angles[:, None] - ring_angles)))
    weights = np.exp(-.5 * (angular / .17) ** 2)
    weights /= np.maximum(weights.sum(axis=1, keepdims=True), 1e-10)
    delta = weights @ changes
    taper = np.clip(1 - (level - strip[:, 2]) / 6.8, 0, 1)
    taper = (taper * taper * (3 - 2 * taper))[:, None]
    # Pin each seam vertex to its exact match. Only the approach below it spreads.
    seam = np.abs(strip[:, 2] - level) < .004
    for i in np.flatnonzero(seam):
        nearest = np.argmin(np.sum((ring[:, :3] - strip[i, :3]) ** 2, axis=1))
        delta[i, :6] = changes[nearest, :6]
        delta[i, 9:] = changes[nearest, 9:]
    strip[:, :6] += delta[:, :6] * taper
    strip[:, 8:] = np.maximum(0, strip[:, 8:] + delta[:, 9:] * taper)
    rows[selected] = strip
    # Rasterize a continuous colour correction in the garment UVs. Feather its
    # border into the unused atlas gutter so mipmaps pick up the same colour.
    correction = np.zeros((len(rows), 3), np.float32)
    correction[selected] = delta[:, 6:9] * taper
    correction = correction.reshape(len(body), 3, 3)
    field = np.zeros_like(colour, dtype=np.float32)
    valid = np.zeros(colour.shape[:2], np.uint8)
    area = np.array([colour.shape[1], colour.shape[0]])
    for tri, values in zip(body, correction):
        if not np.any(values):
            continue
        uv = tri[:, 6:8] * area - .5
        lo = np.maximum([0, 0], np.floor(uv.min(axis=0)).astype(int))
        hi = np.minimum(area - 1, np.ceil(uv.max(axis=0)).astype(int))
        matrix = np.column_stack((uv[1] - uv[0], uv[2] - uv[0]))
        if np.abs(np.linalg.det(matrix)) < 1e-6 or np.any(lo > hi):
            continue
        xx, yy = np.meshgrid(np.arange(lo[0], hi[0]+1), np.arange(lo[1], hi[1]+1))
        v, w = np.linalg.inv(matrix) @ (np.stack((xx.ravel(), yy.ravel())) - uv[0, :, None])
        u = 1-v-w
        inside = np.minimum(np.minimum(u, v), w) >= -.015
        x, y = xx.ravel()[inside], yy.ravel()[inside]
        field[y, x] = np.column_stack((u[inside], v[inside], w[inside])) @ values
        valid[y, x] = 1
    if valid.any():
        _, labels = cv2.distanceTransformWithLabels(1-valid, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
        distances = cv2.distanceTransform(1-valid, cv2.DIST_L2, 5)
        field = field[valid.astype(bool)][labels-1] * np.clip(1-distances/4,0,1)[:,:,None]
    return Image.fromarray(np.clip(colour+field, 0, 255).astype(np.uint8))
