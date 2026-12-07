"""Surface contacts and skin-weight interpolation for Rama's close-fitting garments."""

import numpy as np
from scipy.spatial import cKDTree
from seat_chapter_cloth import Skin


class FittedSurface:
    nearest = Skin.nearest

    def __init__(self, points, normals, triangles):
        self.p = points
        self.n = normals
        self.tri = triangles
        self.tree = cKDTree(points[triangles].mean(1))


def barycentric_binding(joints, weights, triangles, ratios):
    mass = np.zeros((len(ratios), int(joints.max()) + 1))
    np.add.at(
        mass,
        (np.arange(len(ratios))[:, None, None], joints[triangles]),
        ratios[:, :, None] * weights[triangles],
    )
    best = np.argsort(-mass, axis=1, kind="stable")[:, :4]
    chosen = np.take_along_axis(mass, best, axis=1)
    return best, chosen / np.maximum(chosen.sum(axis=1, keepdims=True), 1e-8)


def settle(points, surface, joints, weights, clearance):
    support, normal, tri, bary = surface.nearest(points)
    separation = ((points - support) * normal).sum(1)
    corrected = points + normal * np.maximum(0.0, clearance - separation)[:, None]
    bindings, amount = barycentric_binding(joints, weights, tri, bary)
    return corrected, bindings, amount
