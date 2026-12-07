"""Place the arm and wrist seeds along true sections of the posed skin mesh."""

import numpy as np
from beads import seed


def section(points, normals, faces, sign, level):
    scalar = sign * points[:, 0] + 0.16 * (points[:, 1] - 1.445)
    regions = (
        (scalar[faces].min(1) < level) & (scalar[faces].max(1) >= level) & (points[faces, 1].mean(1) > 1.24)
    )
    triangle = faces[regions]
    positions = []
    directions = []
    for a, b in ((0, 1), (1, 2), (2, 0)):
        i, j = triangle[:, a], triangle[:, b]
        cuts = (scalar[i] - level) * (scalar[j] - level) < 0.0
        i, j = i[cuts], j[cuts]
        t = ((level - scalar[i]) / (scalar[j] - scalar[i]))[:, None]
        positions.append(points[i] + (points[j] - points[i]) * t)
        directions.append(normals[i] + (normals[j] - normals[i]) * t)
    p = np.concatenate(positions)
    n = np.concatenate(directions)
    _, keep = np.unique(np.round(p, 6), axis=0, return_index=True)
    p, n = p[keep], n[keep]
    center = (p.min(0) + p.max(0)) * 0.5
    order = np.argsort(np.arctan2(p[:, 2] - center[2], p[:, 1] - center[1]))
    return p[order], n[order]


def armlets(part, points, normals, faces):
    for sign in (-1.0, 1.0):
        for level, radius in ((0.3545, 0.0045), (0.6670, 0.0039)):
            p, n = section(points, normals, faces, sign, level)
            p = np.vstack((p, p[0]))
            n = np.vstack((n, n[0]))
            steps = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
            count = int(round(steps[-1] / (2.12 * radius)))
            for i in range(count):
                at = (i + 0.33) * steps[-1] / count
                center = np.array([np.interp(at, steps, col) for col in p.T])
                normal = np.array([np.interp(at, steps, col) for col in n.T])
                normal /= max(1.0e-8, np.linalg.norm(normal))
                center += normal * 0.0029
                seed(
                    part,
                    center,
                    (radius * 0.95, radius, radius),
                    sides=7,
                    bands=4,
                    grooves=0.065,
                    phase=i * 2.4,
                )
