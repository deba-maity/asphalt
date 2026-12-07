"""Small closed solids with smooth poles, shared rings and four-influence skinning."""

import math
import numpy as np


def seed(part, center, radii, sides=8, bands=5, grooves=0.0, phase=0.0):
    center = np.asarray(center, dtype=float)
    radii = np.asarray(radii, dtype=float)
    start = len(part.verts)

    def vertex(direction, factor=1.0):
        normal = direction / radii
        normal /= np.linalg.norm(normal)
        part.verts.append(center + radii * direction * factor)
        part.normals.append(normal)
        part.uv.append((0.5, 0.5))
        part.finish.append((0.0, 1.0, 1.0, 1.0))

    vertex(np.array([0.0, -1.0, 0.0]))
    for row in range(1, bands):
        v = math.pi * (row / bands - 0.5)
        for i in range(sides):
            a = math.tau * i / sides + phase
            d = np.array([math.cos(v) * math.cos(a), math.sin(v), math.cos(v) * math.sin(a)])
            factor = 1.0 + grooves * math.cos(5.0 * a + v) * math.cos(v) ** 2
            vertex(d, factor)
    top = len(part.verts)
    vertex(np.array([0.0, 1.0, 0.0]))
    for i in range(sides):
        a = start + 1 + i
        b = start + 1 + (i + 1) % sides
        part.indices.extend([start, a, b])
        for row in range(bands - 2):
            part.indices.extend([a, a + sides, b, b, a + sides, b + sides])
            a += sides
            b += sides
        part.indices.extend([a, top, b])
