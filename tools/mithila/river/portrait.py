"""Transfer the painted Rama's features and build his tied, swept hair as skinned geometry."""

from copy import deepcopy
from functools import lru_cache
from pathlib import Path
import math
import numpy as np
from PIL import Image

from compile_performance_assets import Builder, DTYPES, ROOT, Source
from bake_ramayana_court_fit import compact_body
from neck import form_throat, head_source, soften_ring
from skin import feather_gutters
import eyes as eye_art
import contours

ART = ROOT / "ramayana/mithila/space/art"
TAU = math.tau
PIVOT = np.array([0.0, 1.64, -0.01])


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def face_shape(points):
    """Recede the scanned pompadour and model the bridge, brow, cheek and jaw in profile."""
    p = np.asarray(points, dtype=float).copy()
    x, y, z = p.T.copy()
    front = smooth(z, 0.023, 0.085)
    angle = np.arctan2(x, z + 0.002)
    line = 0.047 + 0.102 * ((1.0 + np.cos(angle)) * 0.5) ** 1.9
    arc = np.abs(angle)
    line += 0.014 * np.exp(-(((arc - 0.45) / 0.30) ** 2))
    hair = smooth(y, line - 0.009, line + 0.035)
    p[:, 0] *= 1.0 - 0.235 * hair
    p[:, 1] -= hair * (0.023 + 0.13 * np.maximum(0.0, y - 0.15))
    p[:, 2] -= hair * (0.023 * np.cos(angle) + 0.012)
    # Preserve the helix when removing the donor hairstyle. The ear and the scalp
    # share a latitude, with only a few millimetres separating their outer edges.
    ear = smooth(abs(x), 0.064, 0.076) * (1.0 - smooth(abs(x), 0.088, 0.096))
    ear *= (1.0 - smooth(abs(z), 0.016, 0.028)) * (1.0 - smooth(y, 0.097, 0.106))
    p += (points - p) * ear[:, None]
    p[:, 0] -= np.sign(x) * ear * 0.0011
    p[:, 1] += ear * (y - 0.053) * 0.13
    p[:, 2] += ear * (0.0045 + 0.04 * (y - 0.075))

    # Pull the donor hair above and behind the pinna. Otherwise a band of
    # the original dark scalp cuts across the concha in side view.
    scalp = smooth(abs(x), 0.088, 0.094) * (1.0 - smooth(abs(z), 0.026, 0.051))
    scalp *= smooth(y, 0.093, 0.105)
    p[:, 0] -= np.sign(x) * scalp * 0.011
    p[:, 1] += scalp * 0.025
    # Offsets along the midline of the scanned head, in millimetres. The widest
    # plane is the forehead. Narrow the bridge independently of the cheek pads.
    mm = 1000.0 * y
    width = np.abs(x)
    plane = np.interp(
        mm,
        [-35, -21, -14, -3, 8, 16, 22, 27, 33, 40, 47, 54, 62, 72, 82, 94, 106, 118, 136, 149, 162, 191],
        [0, -7, -5, -3, -3, -3, -4, -3, -1, -2, 1, 7, 6, 8, 10, 14, 19, 17, 19, 22, 23, 0],
    )
    broad = np.interp(mm, [-30, 0, 30, 56, 77, 95, 110, 150], [52, 48, 45, 19, 18, 28, 58, 67])
    depth = 0.001 * plane * np.exp(-((width * 1000.0 / broad) ** 4))
    p[:, 2] += depth * front

    # Carry both domes and lid margins together. A constant offset across the
    # orbital opening avoids shearing the cornea upward into the upper lid.
    orbit = np.exp(-(((width - 0.031) / 0.023) ** 4) - ((y - 0.091) / 0.015) ** 4) * front
    p[:, 2] += orbit * (0.0145 - depth)
    # The lateral canthus wraps around the globe and recedes towards the temple.
    temple = smooth(width, 0.030, 0.049) * (1.0 - smooth(width, 0.049, 0.066))
    p[:, 2] -= 0.0098 * front * temple * np.exp(-(((y - 0.091) / 0.014) ** 2))
    p[:, 1] += orbit * (0.024 * (y - 0.090) + 0.089 * (width - 0.030))
    p[:, 0] += np.sign(x) * orbit * (width - 0.027) * 0.085
    brow = np.exp(-(((width - 0.020) / 0.018) ** 2) - ((y - 0.110) / 0.011) ** 2)
    p[:, 1] += front * 0.0030 * brow
    cheek = np.exp(-(((width - 0.047) / 0.024) ** 2) - ((y - 0.070) / 0.021) ** 2)
    p[:, 2] += front * 0.005 * cheek

    # Lower the nasal tip and alae towards the upper lip. Preserve the septum and
    # nostril cavities and leave room for the lip roll in the open visemes.
    tip = np.exp(-((width / 0.019) ** 4) - ((y - 0.057) / 0.022) ** 2)
    p[:, 1] -= smooth(z, 0.095, 0.129) * 0.0102 * tip
    p[:, 0] -= x * 0.051 * tip * smooth(z, 0.093, 0.116)
    ala = np.exp(-(((width - 0.013) / 0.0055) ** 2) - ((y - 0.055) / 0.007) ** 2)
    p[:, 2] += 0.0024 * ala * front
    p[:, 1] -= 0.0021 * ala * front
    lip = np.exp(-((width / 0.031) ** 4) - ((y - 0.026) / 0.014) ** 2)
    p[:, 1] += front * lip * (-0.0024 + 0.0042 * smooth(width, 0.007, 0.030))

    # Keep the mandibular symphysis rounded. The throat must rise into the jaw
    # behind the chin, never carry its tip up to the level of the lower lip.
    jaw = np.exp(-(((width - 0.047) / 0.024) ** 2) - ((y - 0.010) / 0.024) ** 2)
    p[:, 0] += np.sign(x) * 0.0030 * jaw
    jaw_corner = np.exp(-(((y + 0.009) / 0.020) ** 2)) * smooth(width, 0.022, 0.060)
    p[:, 1] += 0.006 * jaw_corner * (1.0 - smooth(z, 0.062, 0.105))
    chin = np.exp(-((width / 0.024) ** 4) - ((y + 0.009) / 0.018) ** 2)
    p[:, 0] += 0.10 * x * chin * front
    p[:, 1] += 0.0043 * chin * (1.0 - smooth(y, -0.021, -0.006)) * front
    throat = 1.0 - smooth(z, 0.046, 0.104)
    p += form_throat(points) * throat[:, None]
    return contours.features(p)


def covered_scalp(points):
    # The scanned donor hairstyle must stay inside the newly swept crown in every
    # expression. The artist's crown is registered against the untrimmed hairline.
    from hair import hairline_height

    out = points.copy()
    angle = np.arctan2(points[:, 0], points[:, 2] + 0.012)
    exposed = points[:, 1] - hairline_height(angle)
    shave = smooth(exposed, -0.0045, 0.010)
    shave = np.maximum(shave, smooth(exposed, -0.006, 0.004) * smooth(np.cos(angle), 0.89, 0.98))
    out[:, 0] *= 1.0 - 0.48 * shave
    out[:, 2] = -0.021 + (out[:, 2] + 0.021) * (1.0 - 0.48 * shave)
    out[:, 1] -= 0.009 * shave
    return out


def update_normals(fn, points, normals):
    eps = 0.00015
    jac = np.stack([(fn(points + eps * ax) - fn(points - eps * ax)) / (2 * eps) for ax in np.eye(3)], axis=2)
    result = np.linalg.solve(jac.transpose(0, 2, 1), normals[:, :, None])[:, :, 0]
    return result / np.maximum(1e-8, np.linalg.norm(result, axis=1, keepdims=True))


@lru_cache(maxsize=1)
def head_normals():
    p, normal, _, _ = head_source()
    src = Source(ROOT / "ramayana/actors/rama-head.glb")
    prim = src.doc["meshes"][0]["primitives"][0]
    tri = src.array(prim["indices"]).reshape(-1, 3)
    shaped = face_shape(p)
    _, group = np.unique(np.round(shaped, 6), axis=0, return_inverse=True)
    a, b, c = shaped[tri].transpose(1, 0, 2)
    area = np.cross(b - a, c - a)
    accum = np.zeros((group.max() + 1, 3))
    for corner in tri.T:
        np.add.at(accum, group[corner], area)
    smooth_n = accum[group]
    smooth_n /= np.maximum(np.linalg.norm(smooth_n, axis=1, keepdims=True), 1.0e-8)
    old = update_normals(face_shape, p, normal)
    if np.median((old * smooth_n).sum(1)) < 0.0:
        smooth_n *= -1.0
    gain = (1.0 - smooth(p[:, 1], -0.016, 0.046)) * 0.94
    form = (
        smooth(p[:, 2], 0.044, 0.078) * smooth(p[:, 1], 0.035, 0.056) * (1.0 - smooth(p[:, 1], 0.144, 0.160))
    )
    lid = np.exp(-(((abs(p[:, 0]) - 0.031) / 0.021) ** 4) - ((p[:, 1] - 0.091) / 0.010) ** 4)
    nose = np.exp(-((p[:, 0] / 0.021) ** 4) - ((p[:, 1] - 0.056) / 0.014) ** 4)
    gain = np.maximum(gain, form * (0.71 - 0.51 * lid - 0.37 * nose))
    ear = smooth(abs(p[:, 0]), 0.067, 0.075) * (1.0 - smooth(abs(p[:, 2]), 0.017, 0.024))
    gain = np.maximum(gain, 0.70 * ear)
    mixed = old * (1.0 - gain[:, None]) + smooth_n * gain[:, None]
    mixed /= np.maximum(np.linalg.norm(mixed, axis=1, keepdims=True), 1.0e-8)
    return soften_ring(shaped, mixed, head_source()[3], 0.032)


@lru_cache(maxsize=1)
def profile_paint():
    image = Image.open(Path(__file__).resolve().parent.parent / "reference" / "rama-profile.webp").convert(
        "RGBA"
    )
    return np.asarray(image.resize((365, 459), Image.Resampling.LANCZOS), float)


def sample_paint(picture, x, y):
    x = np.clip(x, 0, picture.shape[1] - 1.01)
    y = np.clip(y, 0, picture.shape[0] - 1.01)
    left, top = x.astype(int), y.astype(int)
    fx, fy = (x - left)[:, None], (y - top)[:, None]
    return (1.0 - fy) * ((1.0 - fx) * picture[top, left] + fx * picture[top, left + 1]) + fy * (
        (1.0 - fx) * picture[top + 1, left] + fx * picture[top + 1, left + 1]
    )


def painted_face(source, primitive):
    """Bake a landmark-aligned frontal painting into the existing expression rig's UVs."""
    attr = primitive["attributes"]
    positions = source.array(attr["POSITION"])
    normal = source.array(attr["NORMAL"])
    uv = source.array(attr["TEXCOORD_0"])
    albedo = np.array(Image.open(ROOT / "ramayana/actors/portrait-skin.webp").convert("RGB"), float)
    sprite = np.array(
        Image.open(ROOT / "ramayana/mithila/art/travel/walk-rama-body.webp").convert("RGB"), float
    )
    original_texture = albedo.copy()
    painted = np.zeros(albedo.shape[:2], bool)
    height, width = albedo.shape[:2]
    triangles = source.array(primitive["indices"]).reshape(-1, 3)
    domes = eye_art.groups(positions, triangles)
    ocular = domes[0] | domes[1]
    from hair import hairline_height

    cranial = face_shape(positions)
    # Reconstruct clean forehead pigment under the frontal painting's vertical mark.
    # The approved profile supplies the three powder strokes across the curved forehead.
    from scipy.ndimage import gaussian_filter

    detail = original_texture - gaussian_filter(original_texture, (1.8, 1.8, 0))
    yy, xx = np.mgrid[76:118, 96:133]
    left = np.interp(yy, [82, 101, 104, 106, 108], [110.0, 110.0, 110.8, 112.1, 114.6])
    right = np.interp(yy, [82, 101, 104, 106, 108], [119.4, 119.4, 119.0, 117.7, 114.8])
    mask = (yy >= 82) & (yy <= 108) & ((abs(xx - left) < 1.65) | (abs(xx - right) < 1.65))
    mask |= (yy >= 104) & (yy <= 108) & (xx >= left - 0.8) & (xx <= right + 0.8)
    patch = sprite[15 + 76 : 15 + 118, 1290 + 96 : 1290 + 133]
    valid = (~mask).astype(float)
    denominator = np.maximum(gaussian_filter(valid, 2.0), 1.0e-6)
    for chan in range(3):
        layer = patch[:, :, chan]
        average = gaussian_filter(layer * valid, 2.0) / denominator
        layer[mask] = average[mask]
    # Keep the source sculpt's eyelid edges and moving mouth interior through blinks and speech.
    for ids in triangles:
        if ocular[ids[0]]:
            continue
        mouth_uv = uv[ids].mean(0)
        if mouth_uv[0] < 0.222 and mouth_uv[1] > 0.58 and abs(positions[ids, 1].mean() - 0.029) < 0.033:
            # The oral cavity has a separate tongue, palate and teeth island on the
            # original atlas. These surfaces become visible only in the open visemes.
            continue
        corners = uv[ids] * [width, height] - 0.5
        xmin, ymin = np.maximum([0, 0], np.floor(corners.min(0)).astype(int))
        xmax, ymax = np.minimum([width, height], np.ceil(corners.max(0)).astype(int) + 1)
        if xmax <= xmin or ymax <= ymin:
            continue
        matrix = (corners[1:] - corners[0]).T
        if abs(np.linalg.det(matrix)) < 1e-7:
            continue
        yy, xx = np.mgrid[ymin:ymax, xmin:xmax]
        weights = (np.stack([xx, yy], axis=-1) - corners[0]) @ np.linalg.inv(matrix).T
        inside = (weights.min(-1) >= -0.002) & (weights.sum(-1) <= 1.002)
        if not inside.any():
            continue
        painted[yy[inside], xx[inside]] = True
        x, y, z = (positions[ids[0]] + weights[inside] @ (positions[ids[1:]] - positions[ids[0]])).T
        # Physical coordinates of the jaw, lip closure, nostrils, eyes, brows and hairline in neutral.
        sy = np.interp(
            y,
            [-0.080, -0.019, 0.0, 0.026, 0.052, 0.091, 0.107, 0.154, 0.194],
            [225, 179, 171, 155, 142, 117, 106, 81, 56],
        )
        sx = 114.4 + x * 643.0
        sx, sy = sx + 1290, sy + 15
        ix, iy = sx.astype(int), sy.astype(int)
        fx, fy = (sx - ix)[:, None], (sy - iy)[:, None]
        paint = (1 - fy) * ((1 - fx) * sprite[iy, ix] + fx * sprite[iy, ix + 1]) + fy * (
            (1 - fx) * sprite[iy + 1, ix] + fx * sprite[iy + 1, ix + 1]
        )
        coverage = (
            smooth(z, 0.040, 0.078)
            * (1.0 - smooth(abs(x), 0.055, 0.090))
            * smooth(y, -0.055, -0.014)
            * (1.0 - smooth(y, 0.145, 0.162))
        )
        eyes = np.exp(-(((abs(x) - 0.031) / 0.020) ** 4) - ((y - 0.091) / 0.0072) ** 4)
        mouth = np.exp(-((x / 0.029) ** 4) - ((y - 0.026) / 0.0045) ** 4)
        # The skin includes the eyelids and lips. The moving eye domes are painted separately.
        opacity = (0.73 * coverage)[:, None]
        old = original_texture[yy[inside], xx[inside]]
        # The neck and ears retain the photographic detail but share the painting's ochre skin.
        old = old * [0.982, 0.971, 0.918] + [10.0, 7.0, 4.0]
        # Retain fine pore and crease detail from the original portrait. Keep
        # the larger value changes, including the clean shaven jaw, from the art.
        relief = detail[yy[inside], xx[inside]]
        paint = paint * [0.955, 0.975, 1.015] + [1.0, 1.0, 0.0]
        color = old * (1.0 - opacity) + paint * opacity
        # On the sides, register the artist's cheekbone and temples to the same neutral sculpt.
        py = np.interp(
            y,
            [-0.090, -0.044, -0.019, 0.0, 0.026, 0.052, 0.091, 0.107, 0.148, 0.172],
            [409, 365, 337, 324, 296, 278, 227, 207, 150, 130],
        )
        px = 201.0 + 1040.0 * z
        side = sample_paint(profile_paint(), px, py)
        skin = (side[:, 0] > side[:, 2] * 1.52) & (side[:, 1] > side[:, 2] * 1.16)
        blend = (
            0.79
            * smooth(abs(x), 0.025, 0.067)
            * smooth(z, 0.010, 0.049)
            * smooth(y, -0.08, -0.025)
            * (1.0 - smooth(y, 0.142, 0.160))
        )
        normals = normal[ids[0]] + weights[inside] @ (normal[ids[1:]] - normal[ids[0]])
        projection = smooth(abs(normals[:, 0]), 0.42, 0.86)
        side_lip = smooth(px, 284.0, 308.0) * smooth(py, 279.0, 288.0) * (1.0 - smooth(py, 316.0, 333.0))
        blend *= skin * (side[:, 3] / 255.0) * projection * (1.0 - side_lip) * (1.0 - eyes) * (1.0 - mouth)
        color += blend[:, None] * (side[:, :3] - color)
        # Remove the scanned stubble and mottling beneath the jaw. Keep quieter variations
        # in pigment here so the jaw's own geometry supplies the shadow as he turns.
        throat = (1.0 - smooth(y, -0.009, 0.025)) * (1.0 - 0.70 * smooth(z, 0.075, 0.112))
        light = np.clip((old.mean(1) - 108.0) * 0.31, -22.0, 19.0)
        neck_tone = [174.0, 116.0, 76.0] + light[:, None] * [1.0, 0.79, 0.65]
        color += 0.85 * throat[:, None] * (neck_tone - color)
        cheek = (
            smooth(abs(x), 0.037, 0.057)
            * smooth(z, 0.043, 0.077)
            * (1.0 - smooth(y, 0.090, 0.119))
            * smooth(y, -0.005, 0.032)
        )
        color += 0.14 * cheek[:, None] * ([179.0, 118.0, 76.0] - color)
        corner = smooth(abs(x), 0.021, 0.032) * (1.0 - smooth(abs(x), 0.046, 0.060)) * smooth(z, 0.070, 0.090)
        corner *= np.exp(-(((y - 0.026) / 0.012) ** 2))
        color += 0.67 * corner[:, None] * ([174.0, 113.0, 73.0] - color)
        texture = smooth(y, -0.026, 0.009) * smooth(z, 0.020, 0.062)
        texture *= 1.0 - smooth(y, 0.105, 0.137)
        color += (0.68 * texture)[:, None] * np.clip(relief, -13.0, 11.0)
        # Reproject the helix, antihelix and bowl from the painted ear separately.
        # Its long axis tilts back, while the moving jaw has its own projection.
        ear_y = np.interp(
            y, [0.043, 0.049, 0.065, 0.083, 0.102, 0.109], [260.0, 250.0, 232.0, 208.0, 187.0, 178.0]
        )
        ear_x = 203.0 + (z - 0.003) * 1020.0 + (y - 0.076) * 170.0
        ear = sample_paint(profile_paint(), ear_x, ear_y)
        ear_mask = 1.0 - smooth(np.hypot((ear_x - 204.0) / 21.0, (ear_y - 218.0) / 37.0), 0.77, 1.11)
        ear_mask *= smooth(abs(x), 0.065, 0.080) * smooth(y, 0.043, 0.053) * (1.0 - smooth(y, 0.099, 0.111))
        color += 0.39 * ear_mask[:, None] * (ear[:, :3] - color)
        # The painting uses a strong, tapered brow. Register its two ends to the
        # moving supraorbital ridge, including the thin return toward the temple.
        brow_x = abs(x)
        arc = np.interp(
            brow_x,
            [0.007, 0.015, 0.027, 0.041, 0.047, 0.056, 0.066],
            [0.1044, 0.1064, 0.1082, 0.1114, 0.1112, 0.1095, 0.1054],
        )
        arc += 0.00065 * np.sin(x * 84.0 + 0.4)
        heft = np.interp(
            brow_x,
            [0.008, 0.014, 0.029, 0.043, 0.058, 0.071],
            [0.0008, 0.0032, 0.0040, 0.0042, 0.0017, 0.0003],
        )
        runs = smooth(brow_x, 0.0070, 0.012) * (1.0 - smooth(brow_x, 0.051, 0.064)) * smooth(z, 0.040, 0.074)
        ground = (1.0 - smooth(abs(y - arc), 0.005, 0.0125)) * smooth(z, 0.044, 0.078)
        warm_skin = np.stack(
            (
                170.0 + np.clip((y - arc) * 640.0, -8.0, 6.0),
                111.0 + (y - arc) * 410.0,
                69.0 + (y - arc) * 234.0,
            ),
            axis=1,
        )
        color += 0.81 * ground[:, None] * (warm_skin - color)
        # Anchor the lash line to the moving lid in neutral, so the painted
        # margin rolls down over the cornea in the Blink shape.
        lids = np.exp(-(((brow_x - 0.031) / 0.023) ** 4) - ((y - 0.090) / 0.011) ** 4)
        lids *= smooth(z, 0.072, 0.091)
        lid_color = [169.0, 111.0, 72.0] + (old - [144.0, 90.0, 60.0]) * [0.91, 0.87, 0.81]
        color += 0.95 * lids[:, None] * (lid_color - color)
        color = eye_art.margins(color, brow_x, y, z)
        flow = (y - arc) / heft
        brow, brow_umber = contours.brow_colour(x, y, arc, flow, runs)
        color += 0.97 * brow[:, None] * (brow_umber - color)
        # Paint the three horizontal forehead strokes over the frontal atlas's vertical mark.
        ink = smooth(z, 0.070, 0.093) * (1.0 - smooth(abs(x), 0.027, 0.035))
        bridge = (1.0 - smooth(abs(x), 0.002, 0.012)) * smooth(y, 0.098, 0.112)
        color += (0.85 * ink * bridge)[:, None] * ([183.0, 117.0, 72.0] - color)
        stripes = np.zeros_like(x)
        for n, level in enumerate([0.121, 0.130, 0.139]):
            run = 1.0 - smooth(abs(x), 0.029 + n * 0.001, 0.033 + n * 0.001)
            centre = (
                level
                + 0.0014 * np.cos(np.clip(x / 0.035, -1.0, 1.0) * np.pi)
                + 0.0004 * np.sin(x * 145.0 + n)
            )
            dust = .00016 * np.sin(x*953. + n*3.) + .000085 * np.cos(x*3749. + y*611.)
            line = (1.0 - smooth(abs(y - centre + dust), 0.00112, 0.0021)) * run
            stripes = np.maximum(stripes, line)
        color += (stripes * ink * (.85+.075*np.cos(1620.*y+1137.*x)))[:, None] * ([251.0, 239.0, 217.0] - color)
        # Preserve the exact UV registration of the lips, including their contact
        # line and corners. The painted cheek and the mouth move independently in speech.
        lips = (
            (1.0 - smooth(abs(x), 0.023, 0.039))
            * (1.0 - smooth(abs(y - 0.027), 0.0085, 0.016))
            * smooth(z, 0.092, 0.113)
        )
        natural = [176.0, 108.0, 65.0] + (old - [137.0, 84.0, 55.0]) * [0.75, 0.72, 0.71]
        color += 0.94 * lips[:, None] * (natural - color)
        # Define the nostril apertures and leave a warm reflected edge on the wings.
        alar = np.exp(-(((abs(x) - 0.010) / 0.008) ** 4) - ((y - 0.053) / 0.0065) ** 4)
        alar *= smooth(z, 0.098, 0.117)
        color += (alar * 0.79)[:, None] * (old + [14.0, 6.0, 0.0] - color)
        contact = np.interp(abs(x), [0.0, 0.014, 0.023, 0.029], [0.027, 0.0268, 0.0256, 0.0251])
        crease = np.exp(-(((y - contact) / 0.00125) ** 2)) * smooth(z, 0.093, 0.107)
        crease *= 1.0 - smooth(abs(x), 0.024, 0.030)
        color += 0.71 * crease[:, None] * ([66.0, 29.0, 21.0] - color)
        # The finest roots lie against the skin just below the sculpted swept mass.
        # Register them in head space so the temple graduates into the forehead in a turn.
        site = cranial[ids[0]] + weights[inside] @ (cranial[ids[1:]] - cranial[ids[0]])
        angle = np.arctan2(site[:, 0], site[:, 2] + 0.012)
        root_height = site[:, 1] - hairline_height(angle)
        # Clear the small curl from the frontal illustration behind the actual,
        # moving temple lock. Leave the helix and the tail of each eyebrow intact.
        arc = abs(angle)
        temple = smooth(arc, 0.39, 0.69) * (1.0 - smooth(arc, 1.12, 1.28))
        temple *= smooth(y, 0.044, 0.066) * smooth(abs(x), 0.040, 0.058)
        temple *= np.maximum(smooth(y, 0.109, 0.114), smooth(arc, 0.65, 0.83))
        # Above the brow, the scanned hair extends forward to the forehead.
        # Keep a clean border around the three strokes.
        high = smooth(abs(x), 0.031, 0.038) * smooth(y, 0.112, 0.120)
        temple = np.maximum(temple, high * (1.0 - smooth(arc, 0.73, 0.91)))
        texture = np.clip(relief, -11.0, 11.0)
        local_skin = np.array([177.0, 112.0, 69.0]) + 0.69 * texture
        shade = 1.0 - 0.15 * smooth(arc, 0.78, 1.15) - 0.11 * smooth(root_height, -0.023, -0.002)
        color += 0.98 * temple[:, None] * (local_skin * shade[:, None] - color)
        # Fine, uneven roots brush upwards into the longer swept clumps.
        wick = angle - 5.4 * root_height * np.sin(angle + 0.23) + 3.8 * root_height
        wick += .003*np.sin(angle*31. + root_height*236.)
        fibre = 0.5 + 0.5 * np.cos(372.0 * wick + 2.2 * np.sin(23.0 * wick) + 1.3 * np.sin(51.0 * wick))
        grouping = 0.5 + 0.5 * np.cos(17.0 * angle + 1.3 * np.sin(5.0 * angle))
        length = .53+.14*np.sin(72.*wick)+.19*np.cos(29.*wick+.43)+.11*np.cos(11.*wick)
        margin = -0.0019 - 0.0016 * grouping - 0.0024 * fibre**3 * length
        root = smooth(root_height, margin - 0.0038, margin + 0.0029)
        root *= smooth(np.cos(angle), -0.56, -0.19)
        pigment = np.array([40.0, 28.0, 23.0]) + (5.0 * fibre + 3.1 * grouping)[:, None]
        color += (root * (0.70 + 0.30 * root))[:, None] * (pigment - color)
        color = contours.detail(site, color, relief)
        albedo[yy[inside], xx[inside]] = color * [0.91, 0.93, 0.985] + [1.0, 1.0, 1.0]
    feather_gutters(albedo, painted, 9)
    eye_art.iris(albedo, uv, domes)
    Image.fromarray(np.uint8(np.clip(albedo, 0, 255))).save(ART / "road-rama-face.webp", quality=94, method=5)


def expression_delta(source, index):
    accessor = source.doc["accessors"][index]
    result = source.array(index) if "bufferView" in accessor else np.zeros((accessor["count"], 3), np.float32)
    if "sparse" in accessor:
        sparse = accessor["sparse"]

        def read(field, dtype, width):
            block = sparse[field]
            view = source.doc["bufferViews"][block["bufferView"]]
            offset = view.get("byteOffset", 0) + block.get("byteOffset", 0)
            return np.frombuffer(
                source.buffers[view["buffer"]], dtype, count=sparse["count"] * width, offset=offset
            )

        indices = read("indices", DTYPES[sparse["indices"]["componentType"]], 1)
        result[indices] = read("values", "<f4", 3).reshape(-1, 3)
    return result


def resting_lips(p):
    # At rest the original lower lip stops a fraction of a millimetre short of
    # the upper vermilion. Give the two lips a gentle contact without moving the teeth.
    x, y, z = p.T
    edge = np.interp(
        abs(x), [0.0, 0.008, 0.016, 0.021, 0.028, 0.036], [0.02693, 0.02697, 0.0268, 0.0259, 0.0251, 0.0255]
    )
    rim = (
        np.exp(-(((y - edge) / 0.0052) ** 2)) * (1.0 - smooth(abs(x), 0.022, 0.033)) * smooth(z, 0.098, 0.115)
    )
    signed = np.where(y < edge, 0.00115, -0.00037)
    shift = np.zeros_like(p)
    shift[:, 1] = rim * signed
    return shift


def portrait(hair_parts):
    from occlusion import face_shadows

    source = Source(ROOT / "ramayana/actors/rama-head.glb")
    b = Builder()
    b.doc = deepcopy(source.doc)
    b.binary = bytearray(source.buffers[0])
    pr = b.doc["meshes"][0]["primitives"][0]
    a = pr["attributes"]
    p = source.array(a["POSITION"])
    fitted = covered_scalp(face_shape(p))
    seal = resting_lips(p)
    neutral = fitted + seal
    from sculpt import refine, extend_expression

    triangles = source.array(pr["indices"]).reshape(-1, 3)
    ocular = eye_art.groups(p, triangles)
    angle = np.arctan2(p[:, 0], p[:, 2] + 0.002)
    line = 0.055 + 0.108 * ((1.0 + np.cos(angle)) * 0.5) ** 1.9
    buried = p[:, 1] > line + 0.031
    shell = triangles[~buried[triangles].all(1)]
    points, normal, tex, faces, edges = refine(
        neutral, head_normals(), source.array(a["TEXCOORD_0"]), shell, ocular[0] | ocular[1]
    )
    # The hair covers the donor scalp. Drop those unreferenced vertices from every
    # expression as well as the neutral mesh so the GPU never has to blend them.
    used, compact_faces = np.unique(faces.ravel(), return_inverse=True)
    a["POSITION"] = b.array(points[used])
    a["NORMAL"] = b.array(normal[used])
    a["TEXCOORD_0"] = b.array(tex[used])
    contact = face_shadows(points[used] + PIVOT, normal[used], compact_faces.reshape(-1, 3), hair_parts)
    a["COLOR_0"] = b.array(contact, "VEC4")
    pr["indices"] = b.array(compact_faces, "SCALAR", 5123)
    for name, target in zip(b.doc["meshes"][0]["extras"]["targetNames"], pr["targets"]):
        delta = eye_art.gaze(name, p, expression_delta(source, target["POSITION"]), ocular)
        motion = covered_scalp(face_shape(p + delta)) - fitted
        if name.startswith("Mouth"):
            activity = smooth(np.linalg.norm(delta, axis=1), 0.001, 0.009)
            motion -= activity[:, None] * seal
        elif name == "Breath":
            oral = (
                smooth(p[:, 2], 0.068, 0.103)
                * (1.0 - smooth(abs(p[:, 0]), 0.027, 0.049))
                * (1.0 - smooth(abs(p[:, 1] - 0.028), 0.015, 0.035))
            )
            motion *= 1.0 - 0.79 * oral[:, None]
        # The neckline is joined to rigid Head weights on the body; expression poses
        # can move the lips and mandible above it while the sewn edge stays identical.
        motion = contours.expression(name, neutral, motion)
        motion *= smooth(p[:, 1], -0.033, -0.004)[:, None]
        target["POSITION"] = b.array(extend_expression(motion, edges)[used])
    from lids import apply as upper_and_lower_lids
    upper_and_lower_lids(b, pr, b.doc["meshes"][0]["extras"]["targetNames"])
    from cast.speech_surface import apply as jaw
    jaw(b, pr, b.doc["meshes"][0]["extras"]["targetNames"])
    compact_body(b)
    b.write(ART / "road-rama-head.glb")
    painted_face(source, source.doc["meshes"][0]["primitives"][0])


@lru_cache(maxsize=1)
def head_triangles():
    s = Source(ROOT / "ramayana/actors/rama-head.glb")
    prim = s.doc["meshes"][0]["primitives"][0]
    return face_shape(s.array(prim["attributes"]["POSITION"]))[s.array(prim["indices"]).reshape(-1, 3)]


def scalp_surface(angles, heights):
    """Intersect horizontal rays with the real head so that the swept hairline meets the temples."""
    tris = head_triangles()
    a = tris[:, 0]
    e1 = tris[:, 1] - a
    e2 = tris[:, 2] - a
    points = []
    for angle, h in zip(angles, heights):
        origin = np.array([0.0, h, -0.012])
        direction = np.array([math.sin(angle), 0.0, math.cos(angle)])
        cross = np.cross(direction, e2)
        det = np.einsum("ij,ij->i", e1, cross)
        inv = np.divide(1.0, det, out=np.zeros_like(det), where=abs(det) > 1e-9)
        eye = origin - a
        u = np.einsum("ij,ij->i", eye, cross) * inv
        q = np.cross(eye, e1)
        v = (q @ direction) * inv
        t = np.einsum("ij,ij->i", q, e2) * inv
        hits = t[(u >= -0.0001) & (v >= -0.0001) & (u + v <= 1.0001) & (t > 0.0)]
        # Above the scanned crown the sculpt closes to the base of the knot.
        radius = hits.max() if len(hits) else 0.012
        points.append(PIVOT + origin + direction * (radius + 0.0026))
    return np.asarray(points)


def coil_uv(part, start):
    """Read the bun's directional colour from the bun in the profile painting."""
    u, v = np.asarray(part.uv[start:]).T
    latitude = -1.49 + 2.98 * v
    x = 155.0 + 61.0 * np.cos(TAU * u + latitude * 0.7) * np.cos(latitude) + 4.0 * np.sin(latitude)
    y = 57.0 - 40.0 * np.sin(latitude) - 0.30 * (x - 155.0)
    part.uv[start:] = list(np.column_stack((x, y)) / [365.0, 459.0] * [0.625, 1.0])


def hair_pigment():
    from scipy.ndimage import distance_transform_edt, gaussian_filter

    ref = Image.open(Path(__file__).resolve().parent.parent / "reference" / "rama-profile.webp").convert(
        "RGBA"
    )
    raw = np.asarray(ref.resize((640, 512), Image.Resampling.LANCZOS), float)
    base = raw[:, :, :3]
    # Extend pigment beyond the painted silhouette. Alpha and ochre skin must not leak
    # onto a three-dimensional curl where the two silhouettes differ by a few texels.
    yy, xx = np.mgrid[:512, :640]
    x = xx / 640.0 * 365.0
    y = yy / 512.0 * 459.0
    red, green, blue = base.transpose(2, 0, 1)
    dark = (raw[:, :, 3] > 170) & (red < 123.0) & (red - green < 40.0) & (red - blue < 54.0)
    domain = (y < 388.0) & (
        x
        < np.interp(
            y,
            [0, 60, 100, 160, 185, 225, 248, 270, 300, 341, 388],
            [242, 257, 349, 350, 290, 184, 174, 155, 130, 87, 55],
        )
    )
    dark &= domain
    distance, near = distance_transform_edt(~dark, return_indices=True)
    keep = (raw[:, :, 3] > 120) & ((distance < 5.0) | dark)
    _, near = distance_transform_edt(~keep, return_indices=True)
    paint = base[near[0], near[1]]
    luma = paint @ [0.25, 0.56, 0.19]
    detail = luma - gaussian_filter(luma, 1.2)
    luma = np.clip(13.0 + (luma - 13.0) * 0.96 + 0.40 * detail, 11.0, 112.0)
    rgb = np.stack((luma * 1.13 + 3.0, luma * 0.88 + 1.0, luma * 0.78 + 2.0), axis=-1)
    # Retain the copper and umber brush variation in the clean midtones. Fine
    # directional strokes survive diffuse lighting in profile as the curl turns.
    chroma = paint - (paint @ [0.25, 0.56, 0.19])[:, :, None]
    rgb += 0.24 * np.clip(chroma, -19.0, 31.0)
    page = Image.new("RGB", (1024, 1024))
    page.paste(Image.fromarray(np.uint8(np.clip(rgb, 0, 255))), (0, 0))
    y, x = np.mgrid[0:512, 0:384]
    u = x / 384.0
    v = y / 512.0
    drift = 0.053 * np.sin(v * TAU * 1.29 + 2.6 * u) + 0.016 * np.cos(v * TAU * 0.75 - 9.0 * u)
    along = u + drift
    rng = np.random.default_rng(203)

    def along_fibres(count):
        knots = rng.normal(0.0, 1.0, count)
        return np.interp(np.mod(along, 1.0), np.arange(count + 1) / count, np.r_[knots, knots[0]])

    broad = along_fibres(14)
    strands = along_fibres(143)
    sheen = np.exp(-(((v - 0.39 - 0.11 * np.sin(7.0 * u)) / 0.18) ** 2)) + 0.73 * np.exp(
        -(((v - 0.76 + 0.08 * np.cos(8.0 * u)) / 0.11) ** 2)
    )
    # The ribbons and the nape share a continuous fibre tile. Group fine
    # strands under broader waves, with broken glints at the turning points.
    bunch = along_fibres(31)
    sparkle = np.clip(0.77 * strands + 0.52 * bunch - 0.27, 0.0, 1.0)
    sparkle *= np.clip(0.53 + 0.42 * np.sin(29.0 * v + 74.0 * u) + 0.37 * sheen, 0.0, 1.0)
    shade = 24.5 + 5.2 * broad + 5.5 * bunch + 6.1 * strands + 6.8 * along_fibres(343)
    shade += 10.4 * sheen + (8.0 + 20.0 * sheen) * sparkle
    # A curl catches light for only part of its length. Vary that interval
    # between adjacent fibres and keep the tips dark against the shoulders.
    scratch = along_fibres(231)
    patch = 0.5 + 0.5 * np.sin(23.0 * v + 41.0 * along + 1.9 * scratch)
    shade += (3.0 + 9.0 * patch) * scratch + 5.7 * np.sin(31.0 * v + 38.0 * along)
    shade *= 0.72 + 0.28 * np.sin(v * np.pi) ** 0.52
    shade = np.clip(shade, 8.0, 113.0)
    panel = np.stack((shade * 1.12 + 2.0 + 8.0 * sparkle, shade * 0.89 + 1.0, shade * 0.84 + 3.0), axis=-1)
    page.paste(Image.fromarray(np.uint8(np.clip(panel, 0.0, 255.0))), (640, 0))
    from hair_paint import crown_panel

    crown = crown_panel(luma, dark)
    page.paste(crown, (0, 519))
    page.paste(crown.crop((0, 0, 1024, 1)).resize((1024, 7)), (0, 512))
    page.paste(crown.crop((0, 495, 1024, 496)).resize((1024, 9)), (0, 1015))
    return page
