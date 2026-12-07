"""Swept crown, bound coil and overlapping ringlets traced in profile from the road painting."""

import math
import numpy as np
from forge_trial_costumes import Part
from beads import seed
from hair_paint import grain_angle, curl_panel

TAU = math.tau


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-8)


def curve(controls, count):
    """Cubic Hermite interpolation with tangents measured per unit of path length."""
    p = np.asarray(controls, float)
    knots = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    span = np.linspace(0.0, knots[-1], count)
    section = np.clip(np.searchsorted(knots, span, side="right") - 1, 0, len(p) - 2)
    length = np.diff(knots)[section]
    t = ((span - knots[section]) / length)[:, None]
    tangent = np.gradient(p, knots, axis=0) * 0.91
    return (
        (2 * t**3 - 3 * t**2 + 1) * p[section]
        + (t**3 - 2 * t**2 + t) * length[:, None] * tangent[section]
        + (-2 * t**3 + 3 * t**2) * p[section + 1]
        + (t**3 - t**2) * length[:, None] * tangent[section + 1]
    )


class HairSurface(Part):
    def __init__(self):
        super().__init__()
        self.tangents = []

    def fibre_grid(self, rows, sweep=0.0):
        # The painted sides use a planar UV projection. Its texture axes change
        # direction at the back of each curl, even though the real fibres do not.
        # Carry actual root-to-tip flow in the skin's tangent frame for lighting.
        rows = np.asarray(rows)
        start = len(self.normals)
        self.grid(rows, 0, closed=True)
        height, width = rows.shape[:2]
        ring = rows[:, :-1]
        around = (np.roll(ring, -1, axis=1) - np.roll(ring, 1, axis=1)) * ((width - 1) / (2.0 * TAU))
        around = np.concatenate((around, around[:, :1]), axis=1)
        flow = np.gradient(rows, axis=0) * (height - 1) + around * np.asarray(sweep)[..., None]
        normals = np.asarray(self.normals[start:])
        tangent = unit(np.cross(flow.reshape(-1, 3), normals))
        if np.min(np.linalg.norm(tangent, axis=1)) < 0.95:
            raise ValueError("Collapsed hair tangent at the end of a curl")
        self.tangents.extend(np.column_stack((tangent, np.ones(len(tangent)))))


def transport_frames(tangents, outer):
    # Use parallel transport through the tight turns. Projecting a fixed vector at
    # each ring can spin its cross-section sideways at the apex of a ringlet.
    desired = unit(outer - tangents * np.sum(tangents * outer, axis=1, keepdims=True))
    radial = [desired[0]]
    for previous, current, target in zip(tangents[:-1], tangents[1:], desired[1:]):
        axis = np.cross(previous, current)
        dot = np.clip(np.dot(previous, current), -1.0, 1.0)
        carried = radial[-1] + np.cross(axis, radial[-1])
        carried += np.cross(axis, np.cross(axis, radial[-1])) / max(1.0e-7, 1.0 + dot)
        # Settle gently back towards the outside. A flat lock has the same
        # cross-section after a half turn, so keep the nearer orientation.
        if np.dot(target, carried) < 0.0:
            target = -target
        radial.append(unit(carried * 0.89 + target * 0.11))
    return np.asarray(radial)


def lock(part, controls, width, index, outer, tiny=False, profile_ink=None):
    points = curve(controls, 29 if tiny else 45)
    t = np.linspace(0.0, 1.0, len(points))
    tangent = unit(np.gradient(points, axis=0))
    radial = transport_frames(tangent, np.asarray(outer, float))
    width_axis = unit(np.cross(tangent, radial))
    a = np.linspace(0.0, TAU, 9 if tiny else 13)
    # A pair of low ridges breaks the highlight across each irregular, flattened lock.
    phase = index * 1.79 + t[:, None] * 2.4
    profile = 1.0 + 0.080 * np.cos(3.0 * a + phase) + 0.054 * np.sin(5.0 * a - 0.7 * phase)
    radius = width * (0.68 + 0.32 * np.sin(np.pi * t * 0.84)) * (1.0 - 0.978 * t**3.2)
    # Sink the tapered root into its parent lock to keep rectangular cut ends off the crown.
    root = np.clip(t / 0.14, 0.0, 1.0)
    radius *= 0.14 + 0.86 * root * root * (3.0 - 2.0 * root)
    rows = points[:, None] + radius[:, None, None] * profile[:, :, None] * (
        width_axis[:, None] * np.cos(a)[None, :, None] + 0.62 * radial[:, None] * np.sin(a)[None, :, None]
    )
    start = len(part.uv)
    part.fibre_grid(rows)
    uv = np.array(part.uv[start:])
    u, v = uv.T
    if profile_ink is not None:
        page, pigment, slot = profile_ink
        projected = profile_coordinates(rows.reshape(-1, 3)).reshape((*rows.shape[:2], 2))
        normals = np.asarray(part.normals[start:]).reshape(rows.shape)
        part.uv[start:] = list(curl_panel(page, pigment, slot, projected, normals, uv))
        return
    offset = 0.055 * math.sin(index * 2.4)
    part.uv[start:] = list(
        np.column_stack(
            (0.653 + 0.32 * (0.12 + 0.72 * u + offset + 0.018 * np.sin(v * 9.0 + index)), 0.016 + 0.965 * v)
        )
    )


# Registration of the artist's profile against the road rig in its bind pose.
PAINT_Y = [0, 54, 97, 145, 168, 206, 228, 251, 277, 296, 324, 340, 379, 410]
SCULPT_Y = [1.930, 1.882, 1.849, 1.811, 1.783, 1.747, 1.732, 1.702, 1.692, 1.666, 1.64, 1.625, 1.592, 1.565]


def profile_coordinates(points):
    x = (points[:, 2] + 0.006) * 1100.0 + 204.0
    y = np.interp(points[:, 1], SCULPT_Y[::-1], PAINT_Y[::-1])
    return np.column_stack((np.clip(x, 1.0, 363.0) / 365.0 * 0.625, np.clip(y, 1.0, 457.0) / 459.0))


def from_paint(points, widths, sign):
    # Artist's profile coordinates measured on the 365 x 459 registration image.
    a = np.asarray(points, float)
    z = -0.006 + (a[:, 0] - 204.0) / 1100.0
    y = np.interp(a[:, 1], PAINT_Y, SCULPT_Y)
    x = sign * np.interp(np.linspace(0.0, 1.0, len(a)), np.linspace(0.0, 1.0, len(widths)), widths)
    return np.column_stack((x, y, z))


def hairline_height(angles):
    front = (1.0 + np.cos(angles)) * 0.5
    hairline = 0.045 + 0.103 * front**1.97 + 0.022 * np.exp(-(((np.cos(angles) - 0.07) / 0.29) ** 2))
    # Arch over the helix and grow down in front of the ear, as in the side painting.
    around_ear = np.exp(-(((np.cos(angles) + 0.055) / 0.41) ** 2))
    hairline += 0.029 * around_ear
    return hairline + 0.0022 * np.sin(angles * 3.0 + 0.6)


def make_hair():
    from portrait import ART, hair_pigment, coil_uv, scalp_surface

    page = hair_pigment()
    pigment = np.asarray(page, float)
    crown, locks, jewels = HairSurface(), HairSurface(), Part()
    angles = np.linspace(0.0, TAU, 97)
    hairline = hairline_height(angles)
    # Register the hairline to the real head once. Above it a smooth swept shell
    # encloses the skull; it does not inherit the donor mesh's scanned pompadour.
    from scipy.ndimage import gaussian_filter1d

    rim = scalp_surface(angles, hairline)
    radius = np.hypot(rim[:, 0], rim[:, 2] + 0.022)
    smooth_radius = gaussian_filter1d(radius[:-1], 1.05, mode="wrap")
    radius = np.maximum(radius - 0.0015, np.r_[smooth_radius, smooth_radius[0]])
    start = np.arcsin(np.clip((hairline - 0.069) / 0.136, -0.9, 0.9))
    rows = []
    for t in np.linspace(0.0, 1.0, 27):
        phi = start + (np.pi * 0.497 - start) * t
        rho = radius * np.cos(phi) / np.cos(start)
        h = 0.069 + 0.136 * np.sin(phi)
        crownward = t * t * (3.0 - 2.0 * t)
        flow = grain_angle(angles, t)
        sweep = TAU * (12.0 * flow + 0.19 * np.sin(3.0 * TAU * flow - t * 0.84))
        lobes = (0.5 + 0.5 * np.cos(sweep)) ** 1.6
        ridges = 0.0048 * lobes * (0.41 + 0.59 * np.sin(np.pi * t))
        rho += ridges + 0.0059 * np.sin(np.pi * t) ** 1.2
        z = -0.022 - 0.039 * crownward
        rows.append(np.column_stack((rho * np.sin(angles), 1.64 + h, z + rho * np.cos(angles))))
    # Turn the silk-like roots under the fringe. The overlapping return keeps the
    # scalp and forehead connected even when their silhouettes cross in profile.
    edge = rows[0].copy()
    outward = np.column_stack((np.sin(angles), np.zeros_like(angles), np.cos(angles)))
    broken = 0.0012 * np.sin(angles * 19.0 + 0.44) + 0.0007 * np.sin(angles * 31.0)
    edge[:, 1] += broken
    rows[0] = edge
    inner = edge - outward * 0.009
    inner[:, 1] -= 0.0042
    middle = edge - outward * 0.0026
    middle[:, 1] -= 0.0025
    rows = [inner, middle] + rows
    crown.fibre_grid(rows, 1.36 * np.sin(angles + 0.17))
    vvalues = np.r_[0.0, 0.003, np.linspace(0.008, 1.0, len(rows) - 2)]
    crown.uv = [(k / (len(angles) - 1), 1.021 + 0.963 * v) for v in vvalues for k in range(len(angles))]
    # Tied oval coil, tilted towards the forehead. Both beaded rows follow the same ellipsoid.
    tilt = np.deg2rad(34.0)
    forward = np.array([0.0, np.sin(tilt), np.cos(tilt)])
    up = np.array([0.0, np.cos(tilt), -np.sin(tilt)])
    right = np.array([1.0, 0.0, 0.0])
    centre = np.array([-0.0015, 1.850, -0.065])

    def bun(lat, a, grooves=True):
        fraction = (
            1.0 + (0.049 * np.cos(8.0 * a + 4.1 * lat) + 0.022 * np.sin(13.0 * a - lat)) if grooves else 1.0
        )
        return (
            centre
            + np.sin(lat) * 0.041 * up
            + np.cos(lat) * fraction * (0.056 * right * np.sin(a) + 0.067 * forward * np.cos(a))
        )

    start = len(crown.uv)
    crown.fibre_grid(
        [[bun(lat, a) for a in np.linspace(0.0, TAU, 49)] for lat in np.linspace(-1.56, 1.56, 18)],
        sweep=4.7,
    )
    coil_uv(crown, start)
    for lat, beads in ((-0.69, 35), (-0.47, 38)):
        band = [
            bun(lat, a, True) + 0.0006 * unit(right * np.sin(a) + forward * np.cos(a))
            for a in np.linspace(0.0, TAU, 49)
        ]
        jewels.tube(band, 0.00145, 0, sides=5)
        for a in np.linspace(0.0, TAU, beads, endpoint=False):
            axis = unit(right * np.sin(a) + forward * np.cos(a))
            jewel = bun(lat, a, True) + axis * 0.0023
            # A small faceted bead keeps a clear umber gap between successive beads.
            seed(jewels, jewel, (0.0041, 0.00375, 0.0041), sides=8, bands=5, phase=float(a))
    # The shadowed mass under the waves follows the occiput down to the collar.
    # It closes the hair silhouette when viewed through the gaps between the outer curls.
    t_values = np.array([0.0, 0.12, 0.25, 0.42, 0.58, 0.73, 0.86, 0.94, 1.0])
    ys = [1.805, 1.784, 1.754, 1.718, 1.680, 1.642, 1.611, 1.589, 1.577]
    rx = [0.056, 0.077, 0.078, 0.075, 0.078, 0.085, 0.081, 0.057, 0.008]
    rz = [0.044, 0.054, 0.055, 0.055, 0.054, 0.050, 0.047, 0.037, 0.009]
    cz = [-0.045, -0.053, -0.059, -0.065, -0.072, -0.084, -0.105, -0.123, -0.133]
    rings = []
    angles_c = np.linspace(0.0, TAU, 45)
    for t in np.linspace(0.0, 1.0, 24):
        wave = (0.0038 + 0.0021 * np.sin(t * np.pi)) * np.cos(
            8.0 * angles_c + 3.0 * np.sin(7.0 * t) + angles_c * 0.13
        )
        scale = np.sin(np.pi * np.minimum(t * 1.04, 1.0)) ** 0.55
        depth = np.interp(t, t_values, rz) + wave * scale
        width = np.interp(t, t_values, rx) + wave * scale
        width -= 0.012 * np.exp(-(((t - 0.30) / 0.19) ** 2)) * np.maximum(np.cos(angles_c), 0.0)
        y = np.interp(t, t_values, ys) + 0.008 * np.sin(4.0 * angles_c + t * 3.0) * t**2
        rings.append(
            np.column_stack(
                (width * np.sin(angles_c), y, np.interp(t, t_values, cz) + depth * np.cos(angles_c))
            )
        )
    locks.fibre_grid(rings, 0.56 * np.sin(np.linspace(0.0, TAU, len(rings)))[:, None])
    uv = np.asarray(locks.uv)
    locks.uv = list(np.column_stack((0.66 + 0.301 * uv[:, 0], 0.017 + 0.96 * uv[:, 1])))
    # The side locks have different paths and endings. The first sweeps behind the ear,
    # the second coils inward at the collar, the third turns back up along the silhouette.
    side = [
        (
            [
                (213, 155),
                (186, 172),
                (167, 195),
                (169, 211),
                (160, 228),
                (143, 240),
                (137, 259),
                (142, 274),
                (135, 291),
                (119, 305),
                (110, 318),
                (103, 323),
                (96, 320),
                (98, 315),
            ],
            [0.063, 0.072, 0.079, 0.075, 0.067, 0.052, 0.049],
            0.0165,
        ),
        (
            [
                (184, 143),
                (153, 164),
                (137, 183),
                (134, 207),
                (118, 225),
                (102, 238),
                (105, 258),
                (109, 276),
                (99, 293),
                (80, 305),
                (72, 321),
                (75, 334),
                (68, 352),
                (57, 360),
                (49, 360),
                (48, 354),
            ],
            [0.057, 0.065, 0.074, 0.077, 0.072, 0.064, 0.058, 0.048],
            0.0195,
        ),
        (
            [
                (153, 150),
                (130, 154),
                (109, 173),
                (113, 190),
                (105, 207),
                (82, 218),
                (74, 236),
                (81, 250),
                (81, 266),
                (65, 276),
                (47, 282),
                (38, 297),
                (39, 313),
                (47, 326),
                (42, 346),
                (31, 358),
                (26, 368),
                (34, 375),
                (45, 370),
            ],
            [0.032, 0.051, 0.060, 0.062, 0.063, 0.060, 0.049, 0.039],
            0.019,
        ),
        (
            [
                (156, 143),
                (133, 145),
                (116, 157),
                (113, 169),
                (116, 181),
                (108, 195),
                (89, 202),
                (74, 206),
                (65, 220),
                (66, 231),
                (76, 235),
                (82, 228),
            ],
            [0.037, 0.047, 0.053, 0.055, 0.045, 0.038],
            0.0125,
        ),
    ]
    for sign in (-1.0, 1.0):
        for i, (trace, widths, w) in enumerate(side):
            points = from_paint(trace, widths, sign)
            t = np.linspace(0.0, 1.0, len(points))
            points[:, 2] += 0.003 * t**1.7
            points[:, 1] -= 0.005 * np.sin(np.pi * t)
            if sign < 0.0:
                points[:, 1] += 0.004 * np.sin(np.linspace(0.0, np.pi * 1.6, len(points)) + i * 0.71)
            lock(
                locks,
                points,
                w * 1.08,
                i + (5 if sign > 0 else 0),
                [sign * 0.94, 0.0, -0.34],
                profile_ink=(page, pigment, i + (4 if sign > 0 else 0)),
            )
            if i in (1, 2):
                # One fine end escapes the outer wave as it rolls up at the collar.
                # Keep it on the same surface and the same three hair bones.
                end = curve(points, 37)[21:].copy()
                extent = np.linspace(0.0, 1.0, len(end))
                bow = np.sin(np.pi * extent)
                end[:, 0] += sign * (0.0090 * bow + 0.0041 * extent)
                end[:, 1] -= (0.0062 + 0.001 * i) * np.sin(np.pi * extent * 0.80)
                end[:, 2] += (0.0079 if i == 1 else -0.0072) * bow + 0.0040 * extent
                lock(locks, end, 0.0021, 41 + i + (3 if sign > 0 else 0), [sign, 0.0, -0.34], True)
        # Overlapping waves grow fuller at the base of the neck. The ends brush
        # the trapezius and remain visible outside the jaw from the normal rear camera.
        for j, delta in enumerate((0.0, -0.009)):
            side_width = 0.010 if sign < 0 else 0.002
            path = [
                [sign * (0.058 + delta), 1.732, -0.068],
                [sign * (0.071 + delta), 1.708, -0.078],
                [sign * (0.081 + delta), 1.688, -0.066],
                [sign * (0.084 + delta), 1.665, -0.074],
                [sign * (0.072 + delta), 1.643, -0.099],
                [sign * (0.079 + delta), 1.622, -0.113],
                [sign * (0.092 + delta + side_width), 1.603, -0.100],
                [sign * (0.096 + delta + side_width), 1.584, -0.085],
                [sign * (0.088 + delta), 1.562, -0.081],
                [sign * (0.083 + delta), 1.548 + j * 0.010, -0.094],
                [sign * (0.090 + delta), 1.551 + j * 0.010, -0.102],
            ]
            if j:
                for k, p in enumerate(path):
                    u = k / (len(path) - 1)
                    p[1] += 0.019 * u * u
                    p[2] -= 0.012 * np.sin(np.pi * u)
            lock(locks, path, 0.017 - j * 0.0027, 26 + j + (2 if sign > 0 else 0), [sign * 0.74, 0.0, -0.64])
        # A single hooked sideburn outlines the temple. The lobe stays open.
        tendril = from_paint(
            [
                (267, 164),
                (253, 174),
                (241, 184),
                (232, 198),
                (228, 215),
                (232, 229),
                (237, 238),
                (237, 246),
                (232, 250),
                (226, 249),
                (225, 245),
            ],
            [0.062, 0.071, 0.073, 0.074, 0.071],
            sign,
        )
        lock(crown, tendril, 0.0060, 11 + sign, [sign, 0.05, 0.0], True)
    # These five clumps give the back its own volume and converge between the shoulders.
    for i, x in enumerate([-0.044, -0.022, 0.0, 0.022, 0.044]):
        wave = -1.0 if i in (0, 3) else 1.0
        controls = [
            [x * 0.56, 1.812, -0.080],
            [x * 0.88, 1.781, -0.109],
            [x + 0.010 * wave, 1.75, -0.122],
            [x + 0.014 * wave, 1.724, -0.113],
            [x - 0.003 * wave, 1.70, -0.119],
            [x - 0.012 * wave, 1.68, -0.143],
            [x + 0.002 * wave, 1.652, -0.152],
            [x + 0.013 * wave, 1.633, -0.138],
            [x + 0.007 * wave, 1.61, -0.143],
            [x - 0.008 * wave, 1.577 + 0.008 * np.cos(i), -0.151],
            [x - 0.012 * wave, 1.563 + 0.009 * np.cos(i), -0.139],
            [x - 0.006 * wave, 1.565 + 0.01 * np.cos(i), -0.126],
        ]
        lock(locks, controls, 0.0185 if i % 2 else 0.017, 18 + i, [x * 6.0, -0.05, -1.0])
    # Locate the piercing on the real neutral lobe, not at an assumed head radius.
    from portrait import head_triangles

    triangles = head_triangles()
    yz = triangles[:, :, 1:3]
    sample = np.array([0.052, 0.012])
    for sign in (-1.0, 1.0):
        hits = []
        for tri, plane in zip(triangles, yz):
            m = (plane[1:] - plane[0]).T
            if abs(np.linalg.det(m)) < 1e-10:
                continue
            b = np.linalg.solve(m, sample - plane[0])
            if b.min() >= 0.0 and b.sum() <= 1.0:
                hits.append(sign * (tri[0, 0] + b @ (tri[1:, 0] - tri[0, 0])))
        ear = np.array([sign * max(hits), 1.64 + sample[0], -0.01 + sample[1]])
        jewels.stud(ear + np.array([sign * 0.0012, 0.0, 0.0]), (0.0035, 0.0037, 0.0035))
        hoop = []
        for a in np.linspace(0.0, TAU, 31):
            hoop.append(
                ear
                + [
                    sign * (0.003 + 0.0031 * (1.0 - np.cos(a))),
                    -0.0116 * (1.0 - np.cos(a)),
                    0.01225 * np.sin(a) - 0.0010 * (1.0 - np.cos(a)),
                ]
            )
        jewels.tube(hoop, 0.0037, 0, sides=10)
    # The upper half of the atlas is shared by the profile pigment and loose fibres;
    # the lower half follows the whole crown without projected skin at the hairline.
    for piece in (crown, locks):
        piece.uv = [(u, v * 0.5) for u, v in piece.uv]
    page.save(ART / "road-rama-hair.webp", quality=95, method=5)
    return crown, locks, jewels
