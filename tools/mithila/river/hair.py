"""Swept crown, bound coil and overlapping ringlets traced in profile from the road painting."""

import math
import numpy as np
from forge_trial_costumes import Part
from cast.gold import bind_knot, kundala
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
        self.guides = []
        self.fibre_uv = []
        self.flutter = []

    def fibre_grid(self, rows, sweep=0.0):
        # The painted sides use a planar UV projection. Its texture axes change
        # direction at the back of each curl, even though the real fibres do not.
        # Carry actual root-to-tip flow in the skin's tangent frame for lighting.
        rows = np.asarray(rows)
        start = len(self.normals)
        from fibres import flow_coords
        self.fibre_uv.extend(flow_coords(rows,len(self.guides),sweep).reshape(-1,2))
        self.guides.append((start,rows))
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


def swept_crown(crown, angles, hairline, radius):
    """Comb the roots back along curved meridians shared by the mesh and pigment."""
    from scipy.interpolate import CubicSpline

    roll = CubicSpline(
        [0.0, 0.06, 0.16, 0.29, 0.40, 0.52, 0.67, 0.83, 1.0],
        [[10, 0], [23, 5], [31, 13], [36, 20], [31, 25], [17, 25], [4, 19], [0, 11], [0, 7]],
    )
    # Let the temple hair travel farther back than the wave over the brow.
    # The order of adjacent meridians is preserved all the way to the knot.
    rows = []
    for t in np.linspace(0.0, 1.0, 38):
        span = np.sin(np.pi * t)
        theta = angles + (1.65 * t / (1.0 + 1.0 * t) + 0.16 * span) * np.sin(angles)
        theta += 0.165 * t + 0.056 * np.sin(t * 6.7) + 0.029 * span * np.sin(angles * 4.0 - 3.2 * t)
        front = np.maximum(0.0, np.cos(theta))
        start = np.arcsin(np.clip((np.interp(theta % TAU, angles, hairline) - 0.069) / 0.136, -0.9, 0.9))
        phi = start + (np.pi * 0.497 - start) * t
        rho = np.interp(theta % TAU, angles, radius) * np.cos(phi) / np.cos(start)
        h = 0.069 + 0.136 * np.sin(phi)
        crownward = t * t * (3.0 - 2.0 * t)
        flow = grain_angle(angles, t)
        sweep = TAU * (17.0 * flow + 0.19 * np.sin(4.0 * TAU * flow - t * 0.84))
        lobes = (0.5 + 0.5 * np.cos(sweep)) ** 1.28
        partings = (0.5 - 0.5 * np.cos(sweep + 0.47)) ** 3
        ridges = (0.0049 * lobes - 0.0014 * partings) * (0.34 + 0.66 * span)
        ridges += 0.0011 * np.sin(39.0 * TAU * flow + 2.4 * t) * span
        outward, rise = 0.001 * roll(t)
        rho += outward * front**1.55 + ridges + 0.0063 * span**1.2
        h += 0.007 * crownward + (rise - 0.007 * crownward) * (0.38 + 0.62 * front)
        h += ridges * np.sin(t * np.pi * 0.70)
        z = -0.022 - 0.039 * crownward
        rows.append(np.column_stack((rho * np.sin(theta), 1.64 + h, z + rho * np.cos(theta))))
    # The short return at the roots is beneath the swept fringe. Match its
    # outline to the forehead without slicing into the exposed temple.
    edge = rows[0].copy()
    outward = np.column_stack((np.sin(angles), np.zeros_like(angles), np.cos(angles)))
    edge[:, 1] += 0.0012 * np.sin(angles * 19.0 + 0.44) + 0.0007 * np.sin(angles * 31.0)
    rows[0] = edge
    inset = 0.009 + 0.011 * np.maximum(np.cos(angles), 0.0) ** 2
    inner = edge - outward * inset[:, None]
    inner[:, 1] -= 0.005
    middle = edge - outward * 0.0038
    middle[:, 1] -= 0.0026
    crown.fibre_grid([inner, middle] + rows)
    vvalues = np.r_[0.0, 0.003, np.linspace(0.008, 1.0, len(rows))]
    crown.uv = [(u / TAU, 1.021 + 0.963 * v) for v in vvalues for u in angles]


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
    points = curve(controls, 31 if tiny else 51)
    t = np.linspace(0.0, 1.0, len(points))
    tangent = unit(np.gradient(points, axis=0))
    radial = transport_frames(tangent, np.asarray(outer, float))
    width_axis = unit(np.cross(tangent, radial))
    # Roll the flattened section as the lock bends. Each ribbon exposes
    # some of its narrow edge and then turns its broad face back to the light.
    if not tiny:
        twist = (0.55 * np.sin(t * 9.8 + index * 1.79) + 0.32 * np.sin(t * 19.0 + index))[:, None]
        radial = np.cos(twist) * radial + np.sin(twist) * width_axis
        width_axis = unit(np.cross(tangent, radial))
    a = np.linspace(0.0, TAU, 9 if tiny else 13)
    # A pair of low ridges breaks the highlight across each irregular, flattened lock.
    phase = index * 1.79 + t[:, None] * 2.4
    profile = 1.0 + 0.080 * np.cos(3.0 * a + phase) + 0.054 * np.sin(5.0 * a - 0.7 * phase)
    radius = width * (0.72 + 0.28 * np.sin(np.pi * t * 0.84)) * (1.0 - 0.990 * t**3.5)
    # Sink the tapered root into its parent lock to keep rectangular cut ends off the crown.
    root = np.clip(t / 0.14, 0.0, 1.0)
    radius *= 0.042 + 0.958 * root * root * (3.0 - 2.0 * root)
    radius *= 1.0 + (0.046 if tiny else 0.128) * np.sin(t * 19.7 + index * 2.4)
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


# In the neutral listening pose, the head inclines by twelve degrees. Register
# the curls in that plane, then take them back to the skeleton's bind space.
PROFILE_ORIGIN = np.array([197.0, 301.0])
PROFILE_SCALE = 1065.0
PROFILE_ROTATION = np.array([[math.cos(0.208), math.sin(0.208)], [-math.sin(0.208), math.cos(0.208)]])
HEAD_YZ = np.array([1.64, -0.010])


def profile_coordinates(points):
    local = points[:, [2, 1]] - HEAD_YZ[::-1]
    pixels = PROFILE_ORIGIN + (local @ PROFILE_ROTATION.T) * [PROFILE_SCALE, -PROFILE_SCALE]
    return np.clip(pixels, [1.0, 1.0], [363.0, 457.0]) / [365.0, 459.0] * [0.625, 1.0]


def from_paint(points, widths, sign):
    # Artist's profile coordinates measured on the 365 x 459 registration image.
    coordinates = (np.asarray(points, float) - PROFILE_ORIGIN) / [PROFILE_SCALE, -PROFILE_SCALE]
    z, y = (coordinates @ PROFILE_ROTATION + HEAD_YZ[::-1]).T
    x = sign * np.interp(np.linspace(0.0, 1.0, len(y)), np.linspace(0.0, 1.0, len(widths)), widths)
    return np.column_stack((x, y, z))


def hairline_height(angles):
    front = (1.0 + np.cos(angles)) * 0.5
    hairline = 0.045 + 0.103 * front**1.97 + 0.022 * np.exp(-(((np.cos(angles) - 0.07) / 0.29) ** 2))
    # Arch over the helix and grow down in front of the ear, as in the side painting.
    around_ear = np.exp(-(((np.cos(angles) + 0.055) / 0.41) ** 2))
    hairline += 0.029 * around_ear
    # A raised temple and a small asymmetric peak break up the frontal arc.
    arc = np.arccos(np.cos(angles))
    hairline += 0.013 * np.exp(-(((arc - 0.424) / 0.277) ** 2))
    hairline += 0.0024 * np.exp(-((arc / 0.7) ** 2))
    return hairline + 0.0022 * np.sin(angles * 3.0 + 0.6)


def make_hair():
    from portrait import ART, hair_pigment, coil_uv, scalp_surface

    page = hair_pigment()
    pigment = np.asarray(page, float)
    crown, locks, jewels = HairSurface(), HairSurface(), Part()
    angles = np.linspace(0.0, TAU, 193)
    hairline = hairline_height(angles)
    # Register the hairline to the real head once. Above it a smooth swept shell
    # encloses the skull; it does not inherit the donor mesh's scanned pompadour.
    from scipy.ndimage import gaussian_filter1d

    rim = scalp_surface(angles, hairline)
    radius = np.hypot(rim[:, 0], rim[:, 2] + 0.022)
    smooth_radius = gaussian_filter1d(radius[:-1], 1.05, mode="wrap")
    radius = np.maximum(radius - 0.0030, np.r_[smooth_radius, smooth_radius[0]])
    radius = gaussian_filter1d(radius, 1.45, mode="wrap")
    swept_crown(crown, angles, hairline, radius)
    # Tied oval coil, tilted towards the forehead. Both beaded rows follow the same ellipsoid.
    tilt = np.deg2rad(36.0)
    forward = np.array([0.0, np.sin(tilt), np.cos(tilt)])
    up = np.array([0.0, np.cos(tilt), -np.sin(tilt)])
    right = np.array([1.0, 0.0, 0.0])
    centre = np.array([-0.0015, 1.850, -0.080])

    def bun(lat, a, grooves=True):
        fraction = (
            1.0
            + (0.058 * np.cos(8.0 * a + 4.1 * lat) + 0.032 * np.sin(13.0 * a - lat))
            * np.clip((lat + 0.36) / 0.67, 0.09, 1.0)
            if grooves
            else 1.0
        )
        return (
            centre
            + np.sin(lat) * 0.045 * up
            + np.cos(lat) * fraction * (0.058 * right * np.sin(a) + 0.073 * forward * np.cos(a))
        )

    start = len(crown.uv)
    crown.fibre_grid(
        [[bun(lat, a) for a in np.linspace(0.0, TAU, 49)] for lat in np.linspace(-1.56, 1.56, 18)],
        sweep=4.7,
    )
    coil_uv(crown, start)
    bind_knot(jewels,centre,right,forward,up)
    # The shadowed mass under the waves follows the occiput down to the collar.
    # It closes the hair silhouette when viewed through the gaps between the outer curls.
    t_values = np.array([0.0, 0.12, 0.25, 0.42, 0.58, 0.73, 0.86, 0.94, 1.0])
    ys = [1.805, 1.784, 1.754, 1.718, 1.680, 1.640, 1.604, 1.578, 1.563]
    rx = [0.053, 0.065, 0.068, 0.067, 0.065, 0.065, 0.058, 0.043, 0.008]
    rz = [0.044, 0.054, 0.055, 0.053, 0.049, 0.048, 0.044, 0.032, 0.009]
    cz = [-0.045, -0.053, -0.059, -0.064, -0.068, -0.077, -0.092, -0.112, -0.126]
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
            [0.047, 0.069, 0.079, 0.080, 0.077, 0.066, 0.062],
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
            [0.046, 0.068, 0.079, 0.081, 0.077, 0.070, 0.058, 0.048],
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
            [0.032, 0.050, 0.062, 0.067, 0.066, 0.058, 0.043, 0.030],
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
                w * 1.13,
                i + (5 if sign > 0 else 0),
                [sign * 0.94, 0.0, -0.34],
                profile_ink=(page, pigment, i + (4 if sign > 0 else 0)),
            )
            if i in (0, 1, 2):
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
        for j, (path, distances, width) in enumerate(
            [
                (
                    [
                        (190, 182),
                        (179, 200),
                        (177, 221),
                        (166, 242),
                        (151, 258),
                        (149, 272),
                        (155, 289),
                        (154, 304),
                        (143, 313),
                        (132, 310),
                        (130, 301),
                    ],
                    [0.053, 0.067, 0.075, 0.072, 0.067, 0.059],
                    0.0135,
                ),
                (
                    [
                        (158, 210),
                        (148, 237),
                        (136, 255),
                        (130, 271),
                        (132, 288),
                        (122, 310),
                        (104, 322),
                        (81, 322),
                        (65, 334),
                        (63, 353),
                        (52, 365),
                        (37, 361),
                        (35, 353),
                    ],
                    [0.064, 0.078, 0.085, 0.081, 0.070, 0.056, 0.050],
                    0.016,
                ),
            ]
        ):
            wave = from_paint(path, distances, sign)
            wave[:, 1] += sign * 0.0047 * np.sin(np.linspace(0.0, 6.0, len(wave)))
            lock(locks, wave, width, 26 + j + (2 if sign > 0 else 0), [sign * 0.91, 0.0, -0.36])
        # A wide, swept root splits into two fine hooks in front of the ear.
        # These stay on the head joint while the longer hair drapes from the nape.
        tendril = 0.001 * np.array(
            [
                [64, 138, 73],
                [74, 122, 65],
                [82, 112, 51],
                [80, 99, 41],
                [76, 85, 35],
                [76, 75, 33],
                [76, 69, 37],
                [74, 63, 46],
                [73, 55, 48],
                [72, 52, 39],
                [73, 56, 34],
                [74, 64, 36],
            ]
        )
        tendril[:, 0] *= sign
        tendril += [0.0, 1.640, -0.010]
        lock(crown, tendril, 0.0074, 11 + sign, [sign, 0.05, 0.0], True)
        wisp = tendril[3:].copy()
        extent = np.linspace(0.0, 1.0, len(wisp))
        wisp[:, 0] += sign * 0.004 * np.sin(np.pi * extent)
        wisp[:, 1] -= 0.0050 * extent
        wisp[:, 2] += 0.0070 * np.sin(extent * TAU - 0.6)
        lock(crown, wisp, 0.00165, 48 + sign, [sign, 0.0, -0.10], True)
        # The temple folds cross the upright sweep. Start them below the crown
        # surface, lift over the ear, then bury their tapered ends in the knot.
        for j, (path, widths, thickness) in enumerate(
            [
                (
                    [
                        (286, 156),
                        (278, 170),
                        (261, 178),
                        (238, 177),
                        (216, 169),
                        (195, 159),
                        (173, 138),
                        (160, 111),
                        (164, 91),
                    ],
                    [0.072, 0.083, 0.085, 0.082, 0.078, 0.076, 0.070, 0.060, 0.038],
                    0.0097,
                ),
                (
                    [
                        (298, 149),
                        (283, 157),
                        (259, 165),
                        (232, 157),
                        (212, 141),
                        (195, 119),
                        (186, 96),
                        (187, 71),
                    ],
                    [0.061, 0.080, 0.084, 0.078, 0.074, 0.067, 0.059, 0.033],
                    0.0098,
                ),
                (
                    [
                        (271, 175),
                        (256, 185),
                        (240, 184),
                        (217, 174),
                        (193, 167),
                        (170, 148),
                        (153, 121),
                        (151, 105),
                    ],
                    [0.076, 0.083, 0.082, 0.077, 0.076, 0.074, 0.056, 0.035],
                    0.0081,
                ),
            ]
        ):
            fold = from_paint(path, widths, sign)
            fold[:, 1] += sign * 0.0025 * np.sin(np.linspace(0.0, 5.0, len(path)))
            # Taper the free end into the hairline. The other end sits under the band.
            lock(crown, fold[::-1], thickness, 55 + j + sign * 2, [sign, 0.25, 0.15], True)
            if j == 0:
                loose = fold[:6].copy()
                loose[:, 1] -= np.array([0.0, 0.008, 0.010, 0.011, 0.010, 0.002])
                loose[:, 0] += sign * 0.003
                lock(crown, loose, 0.00165, 64, [sign, 0.0, 0.0], True)
    # These five clumps give the back its own volume and converge between the shoulders.
    for i, x in enumerate([-0.044, -0.022, 0.0, 0.022, 0.044]):
        wave = -1.0 if i in (0, 3) else 1.0
        controls = [
            [x * 0.56, 1.812, -0.080],
            [x * 0.88, 1.781, -0.112],
            [x + 0.010 * wave, 1.75, -0.122],
            [x + 0.019 * wave, 1.724, -0.118],
            [x - 0.003 * wave, 1.70, -0.119],
            [x - 0.015 * wave, 1.68, -0.142],
            [x + 0.002 * wave, 1.652, -0.152],
            [x + 0.018 * wave, 1.633, -0.137],
            [x + 0.013 * wave, 1.612, -0.140],
            [x - 0.009 * wave, 1.595 + 0.006 * np.cos(i), -0.149],
            [x - 0.016 * wave, 1.576 + 0.011 * np.cos(i), -0.151],
            [x - 0.005 * wave, 1.554 + 0.012 * np.cos(i), -0.142],
            [x + 0.010 * wave, 1.548 + 0.012 * np.cos(i), -0.132],
            [x + 0.016 * wave, 1.557 + 0.014 * np.cos(i), -0.125],
            [x + 0.013 * wave, 1.567 + 0.014 * np.cos(i), -0.123],
        ]
        # Stagger the crests from side to side instead of repeating one wave.
        points = np.asarray(controls)
        t = np.linspace(0.0, 1.0, len(points))
        points[:, 1] += 0.015 * np.sin(t * 5.0 + 2.6 * i) * np.sin(np.pi * t)
        points[:, 2] -= 0.006 * np.sin(t * 7.5 + i * 2.2)
        lock(locks, points, 0.0185 if i % 2 else 0.017, 18 + i, [x * 6.0, -0.05, -1.0])
        # Smaller ringlets cross the main mass at alternating heights.
        # Their tips re-enter the dark side of the wave above the nape.
        if i in (1, 3):
            strand = curve(points, 50)[6:44].copy()
            extent = np.linspace(0.0, 1.0, len(strand))
            swell = np.sin(np.pi * extent)
            strand[:, 0] += wave * 0.019 * np.sin(9.4 * extent) * swell
            strand[:, 1] -= 0.009 * np.sin(8.4 * extent + i)
            strand[:, 2] -= 0.017 * swell
            lock(locks, strand, 0.0098, 72 + i, [0.22 * wave, 0.0, -1.0])
        if i % 2 == 0:
            flyaway = curve(points, 40)[15:].copy()
            turn = np.linspace(0.0, 1.0, len(flyaway))
            flyaway[:, 0] += 0.015 * np.sin(turn * 7.1 - 0.17)
            flyaway[:, 1] -= 0.005 * turn
            flyaway[:, 2] -= 0.013 * np.sin(np.pi * turn)
            lock(locks, flyaway, 0.0021, 67 + i, [0.0, 0.0, -1.0], True)
    # Locate the piercing on the real neutral lobe, not at an assumed head radius.
    from portrait import head_triangles

    triangles = head_triangles()
    yz = triangles[:, :, 1:3]
    sample = np.array([0.051, 0.013])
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
        kundala(jewels, ear, sign)
    # The upper half of the atlas is shared by the profile pigment and loose fibres;
    # the lower half follows the whole crown without projected skin at the hairline.
    for piece in (crown, locks):
        piece.uv = [(u, v * 0.5) for u, v in piece.uv]
    from fibres import separate
    separate(crown, True)
    separate(locks, False)
    if len(crown.verts)+len(locks.verts)>65535:
        raise ValueError("Hair no longer fits in the mobile index buffer")
    page.save(ART / "road-rama-hair.webp", quality=95, method=5)
    return crown, locks, jewels
