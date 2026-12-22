"""Vaidehi's ear surfaces in millimetres, seated on the costume piercings.

The original sculpt's ear() defines the helix as a relief on a curved disc,
with a medial pinna, lobe and tragus. Retain those four components on each
side, sampling the helix preferentially along its folds and returning the
outside edge beneath the skin. UV islands occupy only the lower atlas margin.
"""
import numpy as np
from PIL import Image


_BANDS = (.0, .122, .182, .244, .29)

# Mean centres in mm of the two Head-weighted posts on both costumes.
# The socket cancels the Head rest basis, so these are measured by
# subtracting its pivot from the costume vertices, without a rotation.
_POST = {-1: (-64.400, 36.808, 19.831), 1: (70.555, 36.886, 34.362)}


def _island(side, part):
    start = .4 if side < 0 else .69
    return start + _BANDS[part], start + _BANDS[part + 1]


def _helix(t):
    # The authored helix spline sampled at each of its original knots and at
    # intermediate shoulders. Polar t=0 points forwards.
    r = np.array([0., .2, .35, .47, .56, .62, .68, .75, .8, .83,
                  .88, .92, .965, 1.])[:, None]
    knot = np.array([0., .2, .47, .56, .68, .83, .92, 1.])
    depth = np.array([-4., -3.1, 1.9, 3.5, 1.8, 5.3, 4.5, -1.5])
    slope = np.diff(depth)/np.diff(knot)
    a, b = slope[:-1], slope[1:]
    m = np.r_[slope[0], np.where(a*b > 0., 2.*a*b/(a+b), 0.), slope[-1]]
    i = np.maximum(0, np.searchsorted(knot, r)-1)
    h = knot[i+1]-knot[i]
    u = (r-knot[i])/h
    relief = (depth[i] + (depth[i+1]-depth[i])*u*u*(3.-2.*u)
              + h*u*(1.-u)*((1.-u)*m[i]-u*m[i+1]))
    v, w = r*np.sin(t), r*np.cos(t)
    across = (12.+3.*v)*w-4.1*v
    relief = relief + v*2.1 + 3.*np.exp(-((v+.73)/.28)**2)
    # Taper the lower helix behind the free lobe at the earring post.
    taper = np.clip((-v-.43)/.38, 0., 1.)
    ear = np.stack((71.3+.88*relief-.29*across-3.9*taper*taper*(3.-2.*taper),
                    -16.+30.*v, across+.33*relief-1.-2.*v*v*(v<0)), axis=-1)
    # Back of the rim. Carry the medial edge into the existing head.
    edge = ear[-1]
    rim = edge * [.0, .8, .81] + [55., -3.2, -.19]
    mid = .62*edge + .38*rim + [0., .04, 0.]
    return np.vstack([ear, mid[None], rim[None]]), np.r_[.84*r[:, 0], .92, 1.]


def _bead(t, count, centre, extent):
    latitude = np.linspace(0., np.pi*.94, count+1)[:, None]
    radius = np.sin(latitude)
    sphere = np.stack(np.broadcast_arrays(
        np.cos(latitude), radius*np.sin(t), radius*np.cos(t)), axis=-1)
    return centre + sphere * extent, latitude[:, 0]/latitude[-1, 0]


def _disc(side, part, segments, profile, *args):
    t = np.arange(segments) * (2*np.pi/segments)
    rings, radius = profile(t, *args)
    p = np.vstack((rings[0, 0], rings[1:].reshape(-1, 3)))
    p *= [side, 1., 1.]
    p += [0., 94.3, 10.]
    target = np.asarray(_POST[side])
    lobe = target + [-side*5.07, 2.82, -5.23]
    # The silk and hair sit differently behind each ear. Curve the helix
    # into its lobe rather than displacing both rigidly with the stud.
    sweep = np.clip((101.-p[:, 1])/47., 0., 1.)
    sweep = sweep*sweep*(3.-2.*sweep)
    p[:, 0] += (lobe[0]-side*66.6)*sweep
    p[:, 1] += lobe[1]-54.
    p[:, 2] += (lobe[2]-10.2)*(.18+.82*sweep)
    if part != 2:
        # Return the upper, rear helix beneath the swept temple hair.
        above = np.clip((p[:, 1]-41.)/12., 0., 1.)
        rear = np.clip((lobe[2]+6.-p[:, 2])/10., 0., 1.)
        p[:, 0] -= side * above * (2.+4.*rear+1.8*(part == 3))
    # Close the hidden medial return inside the cheek.
    radial = np.r_[0., np.repeat(radius[1:], segments)]
    p[:, 0] -= side*np.clip((radial-.74)/.26, 0., 1.)**2 * (8., 6., 10., 8.)[part]
    lo, hi = _island(side, part)
    polar = np.column_stack([np.cos(t), -np.sin(t)])
    uv = np.vstack([[0., 0.], (radius[1:, None, None]*polar).reshape(-1, 2)])
    uv *= [.43*(hi-lo), .045]
    uv += [.5*(hi+lo), .94]
    idx = np.arange(1, len(p)).reshape(-1, segments)
    nxt = np.roll(idx, -1, axis=1)
    a, b = idx[:-1].ravel(), nxt[:-1].ravel()
    c, d = nxt[1:].ravel(), idx[1:].ravel()
    f = np.vstack([np.column_stack((np.zeros_like(idx[0]), nxt[0], idx[0])),
                   np.column_stack((a, b, c)), np.column_stack((a, c, d))])
    return p, f if side > 0 else f[:, ::-1], uv


def ears():
    """Return game-space (positions in mm, outward triangles, UV0)."""
    points, faces, charts = [], [], []
    offset = 0
    for side in (-1, 1):
        for part, spec in enumerate((
                (28, _helix),
                (14, _bead, 10, (63.2, -14., -1.), (4.7, 27., 11.)),
                (16, _bead, 10, (66.6, -40.3, .2), (7.9, 8.35, 7.3)),
                (12, _bead, 8, (68.9, -19., 9.), (3.6, 5.9, 3.2)))):
            p, f, uv = _disc(side, part, *spec)
            points.append(p)
            faces.append(f+offset)
            charts.append(uv)
            offset += len(p)
    return np.vstack(points), np.vstack(faces).astype(np.int32), np.vstack(charts)


def tint(pigment):
    """Return a copy with only the eight ear islands and their padding painted."""
    image = pigment.copy()
    width, height = image.size
    top = int(np.ceil(.89*height))
    bottom = int(.99*height)
    for side in (-1, 1):
        for part in range(4):
            lo, hi = _island(side, part)
            left, right = int(np.ceil(lo*width)), int(hi*width)
            x = ((np.arange(left, right)+.5)/width-.5*(hi+lo))/(.43*(hi-lo))
            y = (.94-(np.arange(top, bottom)+.5)/height)/.045
            r = np.hypot(x, y[:, None])
            if part == 0:
                # Match the concha-to-helix colour change in the Blender study.
                t = np.clip((r/.84-.35)/(.86-.35), 0., 1.)
                t = (t*t*(3.-2.*t))[:, :, None]
                rgb = [166., 76., 54.] + np.array([17., 38., 26.])*t
            else:
                rgb = np.broadcast_to([173., 105., 72.], (*r.shape, 3)).copy()
                if part == 2:
                    rgb += np.exp(-(r[:, :, None]/.55)**2)*[7., 1., 2.]
            patch = Image.fromarray(np.uint8(np.clip(rgb+.5, 0., 255.)))
            image.paste(patch, (left, top))
    return image
