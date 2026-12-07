"""Join the animated portrait to the moving body at their actual mesh boundaries."""

from functools import lru_cache
import numpy as np
from PIL import Image
from skin import body_paint
from compile_performance_assets import ROOT, Source

ART = ROOT / "ramayana/mithila/space/art"
PIVOT = np.array([0.0, 1.64, -0.01])
TAU = 2.0 * np.pi
ATLAS = 1024
BODY_ROWS = 864


def border(points, triangles, select):
    welded, representatives, groups = np.unique(
        np.round(points, 5), axis=0, return_index=True, return_inverse=True
    )
    faces = groups[triangles]
    directed = np.concatenate((faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]))
    edges, occurrences = np.unique(np.sort(directed, axis=1), axis=0, return_counts=True)
    edges = edges[(occurrences == 1) & select(welded[edges])]
    neighbours = {}
    for a, b in edges:
        neighbours.setdefault(a, []).append(b)
        neighbours.setdefault(b, []).append(a)
    if len(neighbours) < 12 or any(len(v) != 2 for v in neighbours.values()):
        raise ValueError("The neckline must be a closed ring")
    start = max(neighbours, key=lambda i: welded[i, 2] - 0.44 * abs(welded[i, 0]))
    following = max(neighbours[start], key=lambda i: welded[i, 0])
    ids = [start, following]
    while len(ids) < len(neighbours):
        a, b = ids[-2:]
        nxt = next(k for k in neighbours[b] if k != a)
        if nxt == start:
            raise ValueError("Multiple open neck loops")
        ids.append(nxt)
    return representatives[ids]


@lru_cache(maxsize=1)
def head_source():
    src = Source(ROOT / "ramayana/actors/rama-head.glb")
    prim = src.doc["meshes"][0]["primitives"][0]
    attrs = prim["attributes"]
    points = src.array(attrs["POSITION"])
    tri = src.array(prim["indices"]).reshape(-1, 3)
    ids = border(points, tri, lambda edge: edge[:, :, 1].max(1) < -0.025)
    return points, src.array(attrs["NORMAL"]), src.array(attrs["TEXCOORD_0"]), ids


def soften_ring(points, normals, indices, reach):
    """Carry one continuous shading field through the cut edges of the two scans."""
    ring = points[indices]
    center = 0.5 * (ring.max(0) + ring.min(0))

    def azimuth(p):
        return np.arctan2(p[:, 0] - center[0], p[:, 2] - center[2])

    theta = azimuth(ring)
    n = normals[indices]
    # One-sided triangles along a scan boundary can tip an isolated normal far
    # backwards. Estimate the neighbouring inclination and its offset from radial.
    offset = np.angle(np.exp(1j * (np.arctan2(n[:, 0], n[:, 2]) - theta)))
    incline = np.arcsin(np.clip(n[:, 1], -1.0, 1.0))
    distance = np.abs(np.angle(np.exp(1j * (theta[:, None] - theta))))
    near = np.argsort(distance, axis=1)[:, :5]
    deviations = np.median(offset[near], axis=1)
    pitches = np.median(incline[near], axis=1)
    weight = np.exp(-((distance / 0.34) ** 2))
    weight /= weight.sum(1, keepdims=True)
    angles = azimuth(points)
    direction = angles + np.interp(angles, theta, weight @ deviations, period=TAU)
    pitch = np.interp(angles, theta, weight @ pitches, period=TAU)
    target = np.column_stack(
        (np.sin(direction) * np.cos(pitch), np.sin(pitch), np.cos(direction) * np.cos(pitch))
    )
    # Fade into the unaltered anatomy with true distance to the boundary polyline.
    step = np.roll(ring, -1, axis=0) - ring
    relative = points[:, None, :] - ring
    t = np.clip((relative * step).sum(2) / np.maximum(1.0e-10, (step * step).sum(1)), 0.0, 1.0)
    distance = np.linalg.norm(relative - t[:, :, None] * step, axis=2).min(1)
    blend = np.clip(distance / reach, 0.0, 1.0)
    blend = (1.0 - blend * blend * (3.0 - 2.0 * blend))[:, None]
    result = normals + blend * (target - normals)
    return result / np.maximum(np.linalg.norm(result, axis=1, keepdims=True), 1.0e-8)


def polar(points):
    return np.arctan2(points[:, 0], points[:, 2] + 0.007)


def form_throat(points):
    """Raise the scanned cut edge above the clavicles, keeping the chin and mouth mobile."""
    src, _, _, ids = head_source()
    original = src[ids]
    angles = polar(original)
    query = polar(points)
    root = np.column_stack([np.interp(query, angles, column, period=TAU) for column in original.T])
    front = 0.5 + 0.5 * np.cos(query)
    target = np.column_stack(
        (
            0.050 * np.sin(query),
            -0.011 - 0.031 * front,
            -0.004 + (0.053 + 0.005 * front - 0.010 * front**2) * np.cos(query),
        )
    )
    relative = np.clip((points[:, 1] - root[:, 1]) / np.maximum(0.026, 0.013 - root[:, 1]), 0.0, 1.0)
    gain = 1.0 - relative * relative * (3.0 - 2.0 * relative)
    return (target - root) * gain[:, None]


def path_length(ring):
    loop = np.vstack((ring, ring[0]))
    d = np.linalg.norm(np.diff(loop[:, [0, 2]], axis=0), axis=1)
    return np.r_[0.0, np.cumsum(d) / d.sum()]


def interp_loop(u, knots, values):
    return np.column_stack([np.interp(u, knots, np.r_[col, col[0]]) for col in values.T])


def image_sample(rgb, uv):
    h, w = rgb.shape[:2]
    x = np.clip(uv[:, 0] * w - 0.5, 0.0, w - 1.0001)
    y = np.clip(uv[:, 1] * h - 0.5, 0.0, h - 1.0001)
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = (x - ix)[:, None], (y - iy)[:, None]
    return (1.0 - fy) * ((1.0 - fx) * rgb[iy, ix] + fx * rgb[iy, ix + 1]) + fy * (
        (1.0 - fx) * rgb[iy + 1, ix] + fx * rgb[iy + 1, ix + 1]
    )


def edge_colors(image, query, knots, ring_ids, points, triangles, texcoords):
    # UV seam copies have the same position but can live in different atlas islands.
    # Interpolate on the particular skin triangle that owns each boundary segment.
    _, weld = np.unique(np.round(points, 5), axis=0, return_inverse=True)
    ring = weld[ring_ids]
    lookup = {tuple(sorted((int(a), int(b)))): i for i, (a, b) in enumerate(zip(ring, np.roll(ring, -1)))}
    left = np.zeros((len(ring), 2))
    right = np.zeros_like(left)
    found = set()
    for tri in triangles:
        q = weld[tri]
        for a, b in ((0, 1), (1, 2), (2, 0)):
            segment = lookup.get(tuple(sorted((int(q[a]), int(q[b])))))
            if segment is None:
                continue
            if ring[segment] != q[a]:
                a, b = b, a
            left[segment] = texcoords[tri[a]]
            right[segment] = texcoords[tri[b]]
            found.add(segment)
    if len(found) != len(ring):
        raise ValueError("Missing UV island along the sewn neckline")
    segment = np.clip(np.searchsorted(knots, query, side="right") - 1, 0, len(ring) - 1)
    t = ((query - knots[segment]) / (knots[segment + 1] - knots[segment]))[:, None]
    return image_sample(image, left[segment] * (1.0 - t) + right[segment] * t)


def body_atlas(lower, upper, lower_ids, upper_ids, points, uv, tri):
    skin = Image.open(ROOT / "ramayana/actors/skin.webp").convert("RGB")
    raw = np.asarray(skin.resize((ATLAS, BODY_ROWS), Image.Resampling.LANCZOS), float)
    # Reduce photographic contrast to match the ochre and umber of the painted portrait.
    rgb = body_paint([153.0, 96.0, 57.0] + (raw - [200, 157, 131]) * [0.76, 0.67, 0.60], points, uv, tri)
    face = np.asarray(Image.open(ART / "road-rama-face.webp").convert("RGB"), float)
    cols = (np.arange(ATLAS) + 0.5) / ATLAS
    lo = edge_colors(rgb, cols, lower, lower_ids, points, tri, uv)
    head = Source(ROOT / "ramayana/actors/rama-head.glb")
    face_tri = head.array(head.doc["meshes"][0]["primitives"][0]["indices"]).reshape(-1, 3)
    hp, _, hu, _ = head_source()
    hi = edge_colors(face, cols, upper, upper_ids, hp, face_tri, hu)
    v = np.linspace(0.0, 1.0, ATLAS - BODY_ROWS - 4)[:, None, None]
    blend = v * v * (3.0 - 2.0 * v)
    pixels = lo[None] * (1.0 - blend) + hi[None] * blend
    # Subtle paired tendons run from the clavicles to behind the ear.
    angle = cols[None, :] * TAU
    d = np.abs(np.sin(angle * 0.5)) - (0.45 + 0.28 * v[:, :, 0])
    lighting = (5.0 * np.exp(-((d / 0.079) ** 2)) - 3.0 * np.exp(-(((d - 0.09) / 0.066) ** 2))) * np.sin(
        np.pi * v[:, :, 0]
    )
    lighting -= 4.8 * (0.5 + 0.5 * np.cos(angle)) * np.sin(np.pi * v[:, :, 0]) ** 2
    pixels += lighting[:, :, None] * [1.0, 0.84, 0.69]
    atlas = Image.new("RGB", (ATLAS, ATLAS))
    panel = Image.fromarray(np.uint8(rgb)).resize((ATLAS, BODY_ROWS), Image.Resampling.LANCZOS)
    atlas.paste(panel, (0, 0))
    atlas.paste(panel.crop((0, BODY_ROWS - 1, ATLAS, BODY_ROWS)).resize((ATLAS, 2)), (0, BODY_ROWS))
    strip = Image.fromarray(np.uint8(np.clip(pixels, 0, 255)))
    atlas.paste(strip, (0, BODY_ROWS + 2))
    atlas.paste(strip.crop((0, strip.height - 1, ATLAS, strip.height)).resize((ATLAS, 2)), (0, ATLAS - 2))
    atlas.save(ART / "road-rama-skin.webp", quality=94, method=4)
    relief = Image.open(ROOT / "ramayana/actors/skin-normal.webp").convert("RGB")
    normals = Image.new("RGB", (ATLAS, ATLAS), (128, 128, 255))
    normals.paste(relief.resize((ATLAS, BODY_ROWS), Image.Resampling.LANCZOS), (0, 0))
    normals.save(ART / "road-rama-skin-normal.webp", quality=91, method=4)


def join_neck(b, body, src, points, normals, colors, joints, weights, bones):
    from portrait import face_shape, head_normals

    a = body["attributes"]
    tri = src.array(body["indices"]).reshape(-1, 3)
    uv = src.array(a["TEXCOORD_0"])
    lower = border(points, tri, lambda e: (e[:, :, 1].min(1) > 1.53) & (abs(e[:, :, 0]).max(1) < 0.16))
    normals = soften_ring(points, normals, lower, 0.034)
    lp = points[lower]
    ln = normals[lower]
    hp, hn, hu, upper = head_source()
    up = face_shape(hp[upper]) + PIVOT
    un = head_normals()[upper]
    lt, ut = path_length(lp), path_length(up)
    body_atlas(lt, ut, lower, upper, points, uv, tri)
    arrays = {
        "POSITION": [points],
        "NORMAL": [normals],
        "COLOR_0": [colors],
        "JOINTS_0": [joints],
        "WEIGHTS_0": [weights],
        "TEXCOORD_0": [uv * [1.0, (BODY_ROWS - 1) / ATLAS] + [0.0, 0.5 / ATLAS]],
    }
    faces = [tri]
    lo_mass = np.zeros((len(lower), len(bones)))
    np.add.at(lo_mass, (np.arange(len(lower))[:, None], joints[lower]), weights[lower])
    position = len(points)
    prior_ids = prior_u = None
    for row in range(9):
        t = row / 8.0
        # The two boundary rings have different topology. The zipper preserves every original edge.
        u = ut[:-1] if row == 8 else lt[:-1]
        left = interp_loop(u, lt, lp)
        right = interp_loop(u, ut, up)
        p = left + (right - left) * t
        outward = np.column_stack((np.sin(u * TAU), np.zeros(len(u)), np.cos(u * TAU)))
        p += 0.0018 * np.sin(np.pi * t) * outward
        n = (1.0 - t) * interp_loop(u, lt, ln) + t * interp_loop(u, ut, un)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-8)
        mix = interp_loop(u, lt, lo_mass) * (1.0 - t)
        mix[:, bones["neck_01"]] += t * (1.0 - t)
        mix[:, bones["Head"]] += t * t
        js = np.argsort(-mix, axis=1, kind="stable")[:, :4]
        ws = np.take_along_axis(mix, js, 1)
        ws /= np.maximum(ws.sum(1, keepdims=True), 1e-8)
        color = interp_loop(u, lt, colors[lower]) * (1.0 - t) + t
        uvrow = np.column_stack(
            (np.r_[u, 1.0], np.full(len(u) + 1, (BODY_ROWS + 2.5 + (ATLAS - BODY_ROWS - 5) * t) / ATLAS))
        )
        for key, field in [
            ("POSITION", p),
            ("NORMAL", n),
            ("COLOR_0", color),
            ("JOINTS_0", js),
            ("WEIGHTS_0", ws),
        ]:
            arrays[key].append(np.vstack((field, field[0])))
        arrays["TEXCOORD_0"].append(uvrow)
        current = np.arange(position, position + len(u) + 1)
        position += len(u) + 1
        here = np.r_[u, 1.0]
        if row:
            i = j = 0
            strip = []
            while i < len(prior_ids) - 1 or j < len(current) - 1:
                if j == len(current) - 1 or (i < len(prior_ids) - 1 and prior_u[i + 1] <= here[j + 1]):
                    strip.append([prior_ids[i], prior_ids[i + 1], current[j]])
                    i += 1
                else:
                    strip.append([prior_ids[i], current[j + 1], current[j]])
                    j += 1
            faces.append(np.asarray(strip))
        prior_ids, prior_u = current, here
    for key, rows in arrays.items():
        data = np.concatenate(rows)
        a[key] = b.array(data, "VEC4", 5123) if key == "JOINTS_0" else b.array(data)
    body["indices"] = b.array(np.concatenate(faces).ravel(), "SCALAR", 5123)
