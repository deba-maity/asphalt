"""Bake the soft shadows where Rama's fitted garments meet his moving body."""

import numpy as np
from scipy.spatial import cKDTree

from anatomy import examples
from compile_performance_assets import Source
from fit_chapter_poses import matrix_array


def rest_deformation(pose, nodes, skin):
    palette = [nodes[i]["name"] for i in skin["joints"]]
    parents = {child: parent for parent, node in enumerate(nodes) for child in node.get("children", [])}
    # The new cloth and hair helpers have the same bind deformation as their
    # supporting joint on the sampled reference skeleton.
    mapped = []
    for joint, name in zip(skin["joints"], palette):
        while name not in pose:
            joint = parents[joint]
            name = nodes[joint]["name"]
        mapped.append(name)
    return matrix_array(pose, mapped)


def deform(points, joints, weights, matrices):
    transform = np.einsum("nkij,nk->nij", matrices[joints], weights)
    return np.einsum("nij,nj->ni", transform[:, :, :3], points) + transform[:, :, 3], transform[:, :, :3]


def shadows_at(points, normals, centres, areas, sides, double_sided):
    # Each nearby triangle subtends a small solid angle. The cosine terms reject
    # coplanar faces and favour nearby surfaces facing the receiving skin.
    _, hits = cKDTree(centres).query(points, k=96, distance_upper_bound=0.13)
    valid = hits < len(centres)
    safe = np.minimum(hits, len(centres) - 1)
    delta = centres[safe] - points[:, None]
    squared = np.sum(delta * delta, axis=2)
    directions = delta / np.sqrt(np.maximum(squared, 1.0e-9))[:, :, None]
    incoming = np.clip(np.sum(directions * normals[:, None], axis=2), 0.0, 1.0)
    outgoing = -np.sum(directions * sides[safe], axis=2)
    outgoing = np.where(double_sided[safe], np.abs(outgoing), np.maximum(outgoing, 0.0))
    angle = areas[safe] / (np.pi * squared + areas[safe] + 1.0e-10)
    fade = np.maximum(0.0, 1.0 - squared / 0.13**2) ** 2
    return np.clip(np.sum(angle * incoming * outgoing * fade * valid, axis=1), 0.0, 1.0)


def face_shadows(points, normals, faces, hair_parts):
    """Bake soft contact around the temples, lobes, jaw and brow of the neutral head."""

    # Use the same bind geometry that will be skinned to the head. Evaluate
    # fine accessories separately so their many small triangles do not crowd
    # the larger curls and cheek planes out of the nearest-neighbour search.
    def contact(triangles, both=False):
        a, b, c = triangles.transpose(1, 0, 2)
        areas = np.cross(b - a, c - a)
        twice = np.linalg.norm(areas, axis=1)
        sides = areas / np.maximum(1.0e-10, twice[:, None])
        return shadows_at(points, normals, (a + b + c) / 3.0, twice * 0.5, sides, np.full(len(a), both))

    def surface(part):
        return np.asarray(part.verts)[np.asarray(part.indices).reshape(-1, 3)]

    crown, locks, gold = hair_parts
    sides = contact(np.concatenate((surface(crown), surface(locks))))
    hoops = contact(surface(gold), True)
    # Keep the moving eye and mouth surfaces open. The face atlas already
    # contains the deepest shadows under the eyelids and between the lips.
    recess = contact(points[faces])
    cover = np.minimum(0.68, 0.62 * sides + 0.53 * hoops + 0.20 * recess)
    distance, adjacent = cKDTree(points).query(points, k=18)
    facing = np.maximum(0.0, np.sum(normals[:, None] * normals[adjacent], axis=2))
    weight = np.exp(-((distance / 0.006) ** 2)) * facing**2
    shade = (weight * cover[adjacent]).sum(1) / np.maximum(1.0e-8, weight.sum(1))
    # Fade to the unshadowed collar at the seam with the separate body mesh.
    shade *= np.clip((points[:, 1] - 1.612) / 0.035, 0.0, 1.0)
    colour = 1.0 - shade[:, None] * [0.84, 0.94, 1.0]
    return np.column_stack((colour, np.ones(len(points))))


def hair_shadows(build, primitive, crown, locks):
    """Bake the darkness between overlapping locks into the moving surface."""
    reader = object.__new__(Source)
    reader.doc, reader.buffers = build.doc, [build.binary]
    attrs = primitive["attributes"]
    points = reader.array(attrs["POSITION"])
    normals = reader.array(attrs["NORMAL"])
    a, b, c = points[reader.array(primitive["indices"]).reshape(-1, 3)].transpose(1, 0, 2)
    areas = np.cross(b - a, c - a)
    twice = np.linalg.norm(areas, axis=1)
    sides = areas / np.maximum(1.0e-10, twice[:, None])
    centres = (a + b + c) / 3.0
    # Bound the temporary arrays when evaluating the dense curl strips.
    double_sided = np.zeros(len(centres), bool)
    blocks = []
    for start in range(0, len(points), 4096):
        span = slice(start, start + 4096)
        blocks.append(shadows_at(points[span], normals[span], centres, twice * 0.5, sides, double_sided))
    shade = 1.0 - 0.58 * np.concatenate(blocks)
    motion = np.hstack((crown.flutter, locks.flutter))
    attrs["TEXCOORD_1"] = build.array(np.vstack((crown.fibre_uv, locks.fibre_uv)))
    # The unshaded hair material uses alpha only as a strand motion mask.
    attrs["COLOR_0"] = build.array(np.column_stack((shade, shade, shade, 1.-motion)))


def dress_shadows(build, mesh, skin_primitive):
    reader = object.__new__(Source)
    reader.doc, reader.buffers = build.doc, [build.binary]
    sets = []
    receiver = None
    for primitive in mesh["primitives"]:
        material = build.doc["materials"][primitive["material"]]["name"]
        if material not in {
            "Skin",
            "Indigo",
            "JourneyBrocade",
            "Saffron",
            "Leather",
            "BraidedBindings",
            "Rudraksha",
        }:
            continue
        attr = primitive["attributes"]
        points, joints, weights = (reader.array(attr[k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0"))
        faces = reader.array(primitive["indices"]).reshape(-1, 3)
        is_skin = primitive is skin_primitive
        if is_skin:
            receiver = (points, reader.array(attr["NORMAL"]), joints, weights)
        sets.append((points, joints, weights, faces, not is_skin))
    points, skin_normals, joints, weights = receiver
    active = (points[:, 1] > 0.83) & (points[:, 1] < 1.59)
    poses = examples()[1]
    values = []
    for index in (0, 2, 3, 4, 6, 7, 9):
        transforms = rest_deformation(poses[index], build.doc["nodes"], build.doc["skins"][0])
        position, basis = deform(points[active], joints[active], weights[active], transforms)
        normal = np.einsum("nij,nj->ni", basis, skin_normals[active])
        normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1.0e-8)
        centres, areas, sides, two_sided = [], [], [], []
        for p, j, w, f, double in sets:
            moved, _ = deform(p, j, w, transforms)
            a, b, c = moved[f].transpose(1, 0, 2)
            face_area = np.cross(b - a, c - a)
            twice = np.linalg.norm(face_area, axis=1)
            keep = (twice > 1.0e-9) & (np.maximum.reduce([a[:, 1], b[:, 1], c[:, 1]]) > 0.66)
            centres.append(((a + b + c) / 3.0)[keep])
            areas.append(twice[keep] * 0.5)
            sides.append(face_area[keep] / twice[keep, None])
            two_sided.append(np.full(keep.sum(), double))
        values.append(
            shadows_at(
                position,
                normal,
                np.concatenate(centres),
                np.concatenate(areas),
                np.concatenate(sides),
                np.concatenate(two_sided),
            )
        )
    # Keep contacts that persist in the relaxed stance, walk and speaking pose.
    # The lighting across the moving jaw and the uncovered lower legs stays continuous.
    occlusion = np.quantile(values, 0.24, axis=0)
    # Filter in anatomical space (including across texture seams) to keep soft
    # contacts smooth over the coarser chest and shoulder triangles.
    distance, neighbour = cKDTree(points[active]).query(points[active], k=24)
    facing = np.maximum(0.0, np.sum(skin_normals[active, None] * skin_normals[active][neighbour], axis=2))
    kernel = np.exp(-((distance / 0.023) ** 2)) * facing**3
    kernel /= np.maximum(1.0e-8, kernel.sum(1, keepdims=True))
    occlusion = (kernel * occlusion[neighbour]).sum(1)
    y = points[active, 1]

    def taper(x):
        t = np.clip(x, 0.0, 1.0)
        return t * t * (3.0 - 2.0 * t)

    occlusion *= taper((y - 0.83) / 0.12) * taper((1.59 - y) / 0.046)
    colours = reader.array(skin_primitive["attributes"]["COLOR_0"])
    colours[active, :3] *= 1.0 - occlusion[:, None] * [0.40, 0.46, 0.49]
    skin_primitive["attributes"]["COLOR_0"] = build.array(colours)
