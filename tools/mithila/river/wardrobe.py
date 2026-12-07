"""Chapter I cloth patterns and wrist bindings fitted to the moving body's surface."""

import math
import numpy as np
from PIL import Image, ImageDraw
from portrait import ART


def textiles():
    n = 640
    y, x = np.mgrid[:n, :n]
    rng = np.random.default_rng(157)
    weave = (
        1.7 * np.sin(2 * math.pi * x / 3.1)
        + 1.5 * np.sin(2 * math.pi * y / 4.1)
        + rng.normal(0, 1.3, (n, n))
    )

    def cloth(rgb, shade):
        return Image.fromarray(np.uint8(np.clip(rgb + (weave + shade)[:, :, None], 0, 255)))

    from brocade import brocade

    brocade()
    ochre = cloth([216, 149, 53], 5.0 * np.cos(2 * math.pi * (x / n * 3.0 + 0.28 * np.sin(y / n * 4.0))))
    ink = ImageDraw.Draw(ochre)
    for distance, width, color in [
        (10, 8, (159, 73, 39)),
        (20, 3, (231, 174, 87)),
        (25, 2, (151, 80, 43)),
        (44, 2, (176, 96, 46)),
    ]:
        ink.line([(0, distance), (n, distance)], fill=color, width=width)
    for xx in range(-15, n, 22):
        ink.line(
            [(xx, 35), (xx + 6, 30), (xx + 12, 35), (xx + 6, 40), (xx, 35)], fill=(189, 104, 48), width=2
        )
    ink.rectangle((0, 9, n, 45), fill=(168, 83, 42))
    for yy, w, line in [
        (11, 3, (232, 162, 74)),
        (16, 2, (128, 68, 39)),
        (38, 2, (221, 153, 69)),
        (44, 3, (247, 183, 85)),
    ]:
        ink.line([(0, yy), (n, yy)], fill=line, width=w)
    for xx in range(-12, n + 13, 20):
        ink.polygon([(xx, 27), (xx + 8, 19), (xx + 16, 27), (xx + 8, 35)], outline=(236, 165, 76), width=2)
        ink.line((xx + 5, 27, xx + 8, 24, xx + 11, 27, xx + 8, 30), fill=(198, 121, 55), width=2)
    # The front pleats carry a narrow rust-and-gold selvedge down each leg.
    for xx in (int(n * 0.235), int(n * 0.755)):
        ink.rectangle((xx - 10, 0, xx + 10, n), fill=(175, 90, 44))
        for off in (-8, 8):
            ink.line([(xx + off, 0), (xx + off, n)], fill=(249, 196, 105), width=2)
        for yy in range(-8, n, 19):
            ink.polygon([(xx, yy - 5), (xx + 4, yy), (xx, yy + 5), (xx - 4, yy)], fill=(234, 166, 73))
    ochre.save(ART / "road-rama-dhoti.webp", quality=93, method=5)


def fitted_cords(builder, mesh, points, normals, tri, joints, weights, material):
    """Clip narrow strips directly from the arm surface and interpolate the same skin weights."""
    levels = abs(points[:, 0]) + 0.16 * (points[:, 1] - 1.445)
    records = []
    indices = []
    for low, high in ((0.350, 0.359), (0.3605, 0.3695), (0.663, 0.6705), (0.672, 0.680)):
        masks = (levels[tri].min(1) < high) & (levels[tri].max(1) > low) & (points[tri, 1].mean(1) > 1.24)
        for ids in tri[masks]:
            values = levels[ids]
            polygon = list(np.eye(3))
            for bound, side in [(low, 1), (high, -1)]:
                out = []
                for prev, cur in zip(polygon[-1:] + polygon[:-1], polygon):
                    a, b = prev @ values, cur @ values
                    if (a - bound) * side < 0 <= (b - bound) * side or (b - bound) * side < 0 <= (
                        a - bound
                    ) * side:
                        out.append(prev + (cur - prev) * ((bound - a) / (b - a)))
                    if (b - bound) * side >= 0:
                        out.append(cur)
                polygon = out
            if len(polygon) < 3:
                continue
            start = len(records)
            for coord in polygon:
                norm = coord @ normals[ids]
                norm /= max(np.linalg.norm(norm), 1e-8)
                p = coord @ points[ids] + 0.0014 * norm
                mix = np.bincount(
                    joints[ids].ravel(), weights=(coord[:, None] * weights[ids]).ravel(), minlength=1
                )
                take = np.argsort(-mix)[:4]
                amount = mix[take]
                amount /= amount.sum()
                padding = 4 - len(take)
                take = np.pad(take, (0, padding))
                amount = np.pad(amount, (0, padding))
                records.append((p, norm, take, amount))
            for k in range(1, len(polygon) - 1):
                indices.extend([start, start + k, start + k + 1])
    p, n, j, w = map(np.asarray, zip(*records))
    # Adjacent clipped triangles share the same interpolation along their common edge.
    key = np.round(np.column_stack((p, n, j, w)), 6)
    _, unique, remap = np.unique(key, axis=0, return_index=True, return_inverse=True)
    p, n, j, w = (field[unique] for field in (p, n, j, w))
    indices = remap[indices]
    attr = {
        "POSITION": builder.array(p),
        "NORMAL": builder.array(n),
        "TEXCOORD_0": builder.array(np.zeros((len(p), 2)), "VEC2"),
        "JOINTS_0": builder.array(j, "VEC4", 5123),
        "WEIGHTS_0": builder.array(w, "VEC4"),
    }
    mesh["primitives"].append(
        {"attributes": attr, "indices": builder.array(indices, "SCALAR", 5123), "material": material}
    )
