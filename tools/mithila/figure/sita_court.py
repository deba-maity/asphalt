"""Sita's portrait and two wardrobes. See docs/mithila-rebuild.md.

Use the unmodified head from 67985d4 as the expression cage. For the
complete figure, supply both ae03f63 costumes in a separate directory.
Only the portrait is written when --costumes is omitted.
"""
import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

from study import (Source, Surface, copy_scene, gauss, np, save,
                   shape_quality, smooth, warp)
from drape_balance import retain_seams

# The original expression mesh ends with the nose pin. All additional
# lip, lid and jewellery vertices are checked by portrait_motion.py.
BASE_VERTEX_COUNT = 7625


# The frontal view uses ~4 pixels/mm. The profile fixes the bridge, the
# two lip rolls and the return under the chin, measured from the ear root.
# The neutral animation cage is the 67985d4 topology before fitting. These
# cross sections are in mm relative to it. Columns run from midline to ear,
# rows from y=-10 mm under the chin to y=140 mm, at 10 mm intervals.
_DEPTH = np.array([
    [-6, -6, -5, -4, -2,  0,  0, 0, 0],
    [-4, -4, -5, -6, -6, -4, -2, 0, 0],
    [-1, -2, -5, -9,-12, -9, -4, 0, 0],
    [-3, -4, -7,-12,-15,-13, -6, 0, 0],
    [-6, -6, -8,-13,-16,-16,-10, 0, 0],
    [-6, -7, -9,-12,-16,-17,-11, 0, 0],
    [-5, -6, -7,-10,-13,-16,-11, 0, 0],
    [-2, -4, -5, -7,-11,-13,-10, 0, 0],
    [ 0, -4, -5, -7,-10,-11, -8, 0, 0],
    [-2, -5, -7, -9,-10,-11, -8, 0, 0],
    [-4, -5, -5, -5, -6, -7, -6, 0, 0],
    [-5, -5, -5, -5, -5, -6, -5, 0, 0],
    [-2, -2, -3, -3, -3, -4, -3, 0, 0],
    [ 0, -1, -2, -2, -2, -2, -2, 0, 0],
    [ 0,  0, -1, -1, -1, -1, -1, 0, 0],
    [ 0,  0,  0,  0,  0,  0,  0, 0, 0],
], dtype=float)


def portrait_form(p):
    """Fit a single, continuous head volume, including the mobile eyes and teeth."""
    from scipy.ndimage import map_coordinates

    x, y, z = p.T
    a = abs(x)
    s = np.tanh(x / 7.)
    mask = smooth(y, -15., -3.) * (1. - smooth(y, 125., 140.))
    cheek = smooth(z, 16., 82.)
    face = smooth(z, 44., 85.)
    oral = smooth(z, 54., 100.)

    def pad(u, v, rx, ry):
        return gauss((a-u)/rx)*gauss((y-v)/ry)

    dz = map_coordinates(_DEPTH, (1.+y*.1, a*.1), mode='nearest') * cheek
    # Rounded cheeks with a continuous taper where the lower jaw meets the chin.
    angle = pad(48., 31., 23., 33.)*smooth(z, 4., 55.)
    edge = pad(31., 10., 25., 20.)*cheek
    chin = pad(0., 1., 19., 18.)*face
    dx = s*(-2.7*angle-1.87*edge+.73*chin-.42*pad(55., 81., 20., 28.)*cheek)
    dy = 4.44*angle+3.18*edge+5.53*chin
    dz += (1.26*pad(0., 7., 16., 9.)+.56*pad(5., 17., 12., 6.))*face
    dz += 2.81*pad(36., 56., 24., 25.)*cheek
    # Turn the jaw into the cheek in three-quarter view. Maintain the neck
    # seam and keep the earlobe stationary against the hanging ornament.
    dx += s*cheek*(2.25*pad(42., 57., 22., 28.)-.88*pad(21., 7., 12., 15.))
    dz -= 3.96*pad(17., -1., 29., 11.)*cheek
    dz += 4.28*pad(29., 25., 19., 22.)*face

    # The eye opening is carried as one unit with the waterline and limbus.
    # The inner corners are low. Arch the upper lid and let the outer tip rest.
    orbit = pad(31., 94., 30., 18.)*face
    inner = pad(17., 94., 11., 12.)*face
    outer = pad(47., 95., 14., 12.)*face
    brow = pad(28., 114., 26., 10.)*face
    tail = pad(47., 115., 13., 12.)*face
    dx += s*(-.26*orbit-1.83*inner-1.63*outer-2.87*brow)
    dy += (.043*(y-94.)-.42)*orbit+1.23*inner-.78*outer
    dy += -5.77*brow-1.21*tail+1.26*pad(37., 116., 13., 9.)*face
    dz += (.63*pad(33., 95., 17., 10.)+2.02*pad(20., 79., 17., 10.))*face
    # Sweep the brow tail and give the two sides slightly different arcs.
    dy += s*(.52*brow+.22*tail)
    dx += s*.68*tail

    # A soft, rounded tip with a small columella, continuous dorsum and
    # shallow alar grooves. Keep the nostril width as the bridge narrows.
    tip = pad(2., 62., 9., 9.)*oral
    alar = pad(13., 61., 7., 8.)*oral
    bridge = pad(6., 80., 8., 14.)*oral
    dx += s*(-.43*tip-.89*alar-.79*bridge)
    dy += -.44*tip+.51*alar-.22*bridge
    dz += -1.62*tip-.51*alar-.77*bridge+.96*pad(4., 56., 6., 5.)*oral
    dz -= 2.42*pad(0., 69., 15., 18.)*oral

    # Project both lips from the profile, ease the bow down at the centre,
    # bring the corners forward and carry the lower lip into the jaw roll.
    lip = pad(10., 34., 21., 14.)*oral
    corner = pad(27., 34., 15., 14.)*oral
    upper = pad(4., 39., 10., 6.)*oral
    lower = pad(3., 25., 13., 6.)*oral
    dx -= s*(2.48*corner-.94*lip)
    dy += .72*lip-.09*corner+1.84*upper+.33*lower+.34*s*corner
    dz += .44*upper+.6*lower+.44*corner-1.35*pad(6., 42., 10., 3.1)*oral
    dz += .85*pad(0., 46., 11., 4.)*oral+.37*pad(6., 32., 12., 3.)*oral
    # Flatten the central V in the expression cage. Roll the sides of
    # the vermilion away from the teeth and soften the nasal sill.
    dy += oral*(2.12*pad(0., 31., 5., 5.4)+1.28*pad(0., 21., 5., 6.)
                -.61*pad(12., 32., 8., 6.)-1.01*pad(6., 59., 5., 3.))
    dz += oral*(1.07*pad(8., 58., 5., 4.)-1.27*pad(5., 22., 12., 4.))
    dz -= 2.24*pad(0., 33., 16., 12.)*oral
    dz += 1.47*pad(16., 32., 16., 17.)*oral
    dy -= .91*pad(11., 24., 9., 5.)*oral
    # Upper and lower profile anchors. The chin sits just behind the
    # vermilion. The soft tissue outside the mouth carries its corners.
    dz += (5.45*pad(2., 4., 19., 12.)-1.89*pad(11., 30., 12., 6.))*face
    dz += (3.61*pad(29., 30., 15., 21.)+.93*pad(41., 40., 19., 16.))*face
    dx += s*cheek*(2.6*pad(42., 26., 22., 18.)+1.2*pad(28., 12., 17., 13.))
    dy -= (1.79*pad(25., 37., 14., 14.)+.8*pad(7., 36., 12., 6.))*oral
    # Ease the tip up and back, round the bridge and widen the transition
    # into the ala. Lower the break at the brow into the eye socket.
    dz += (1.12*pad(0., 65., 8., 8.)-2.15*pad(0., 58., 6., 5.5))*oral
    dx += s*oral*(1.77*pad(5., 62., 6., 8.)+.75*pad(6., 77., 6., 12.))
    dy += 1.54*tip-1.84*brow-1.83*tail
    dz += (1.26*pad(1., 32., 6., 7.)-.9*pad(10., 37., 10., 9.))*oral
    dy -= .85*pad(10., 26., 12., 9.)*oral
    return p + np.column_stack((dx, dy, dz))*mask[:, None]


def perform(label, g, p, n, q, m):
    """Carry the lid with an upward glance and lift the cheek with a smile.

    Keep all 28 names, eye rotations and tongue and jaw channels intact.
    The neck and the fixed back of the head stay on the original rig.
    """
    if label not in ('LookUp', 'Notice', 'Squint', 'Smile', 'Welcome'):
        return q, m
    x, y, z = p.T*1000.
    front = smooth(z, 50., 83.)
    cap = (g.uv[:, 0] > .18) & (g.uv[:, 1] > .84)
    if label in ('LookUp', 'Notice'):
        upper = smooth(y, 90., 96.)*(1.-smooth(y, 104., 115.))
        orbit = gauss((abs(x)-31.)/21.)
        factor = .3392 if label == 'LookUp' else .2368
        blend = 1.-factor*(upper*orbit*front*(~cap))
    elif label == 'Squint':
        eye = gauss((abs(x)-32.)/24.)*gauss((y-94.)/14.)
        blend = 1.-.38*eye*front*(~cap)
    elif label == 'Smile':
        # Avoid over-pulling the corners. Leave the cheek lift in the key.
        blend = 1.-.43*front*smooth(y, 7., 23.)*(1.-smooth(y, 47., 75.))
    else:
        blend = np.ones_like(y)
    active = (blend != 1.) & ((p != q).any(1) | (m != n).any(1))
    w = blend[active, None]
    q[active] = p[active]+(q[active]-p[active])*w
    m[active] = n[active]+(m[active]-n[active])*w
    m[active] /= np.maximum(np.linalg.norm(m[active], axis=1, keepdims=True), 1.e-9)
    if label in ('Smile', 'Welcome'):
        def lift(points):
            xx, yy, zz = points.T
            corner = gauss((abs(xx)-29.)/18.)*gauss((yy-62.)/20.)
            # Lift the outer eye and brow in the smile, with the arch of
            # the upper lid leaving room for the visible top of the iris.
            lower = gauss((abs(xx)-41.)/12.)*gauss((yy-89.)/7.)
            arch = gauss((abs(xx)-31.)/13.)*gauss((yy-99.)/6.)
            brow = gauss((abs(xx)-41.)/16.)*gauss((yy-112.)/8.)
            scale = 1. if label == 'Smile' else .83
            gain = (scale*smooth(zz, 45., 83.)*smooth(yy, 18., 38.)
                    *(1.-smooth(yy, 114., 128.)))
            return points+np.column_stack((.55*np.tanh(xx/8.)*corner,
                                           1.85*corner+1.12*lower+1.32*arch+1.39*brow,
                                           1.17*corner+.5*lower))*gain[:, None]
        zone = (q[:, 1] > .017) & (q[:, 1] < .129) & (q[:, 2] > .044) & ~cap
        q[zone], m[zone] = warp(lift, q[zone], m[zone])
    return q, m


def round_planes(g, p, n, keys, colour):
    """Subdivide the visible cheek, jaw, chin and nose on all 28 keys.

    Share midpoints along interior edges only. Preserve the original vertex
    order, material flags, seams, mouth lining and eye rims. The stencil is
    fixed in rest space so that applying any blend commutes with subdivision.
    """
    from scipy.sparse import coo_matrix
    from study import unit

    x, y, z = p.T * 1000.
    a = abs(x)
    nose = (1.-smooth(a, 13., 23.))*smooth(y, 48., 54.)*(1.-smooth(y, 78., 92.))
    jaw = (1.-smooth(y, 19., 26.))*smooth(y, -9., 0.)
    cheek = smooth(a, 24., 35.)*(1.-smooth(a, 56., 65.))*smooth(y, 3., 18.)
    cheek *= 1.-smooth(y, 70., 86.)
    mobility = np.maximum.reduce([nose, jaw, cheek])*smooth(z, 34., 78.)
    skin = (g.uv[:, 0] > .18) & (g.uv[:, 0] < .82) & (g.uv[:, 1] < .55)
    safe = skin & (np.arange(len(p)) < BASE_VERTEX_COUNT)
    safe &= (y < 82.) | ((a < 10.) & (y < 91.))
    good = safe[g.tri].all(1) & (shape_quality(p, n, g.tri) > .155)
    # Only ease original vertices inside a complete ring of skin.
    abc = np.vstack([np.roll(g.tri, -i, axis=1) for i in range(3)])
    pairs, order, counts = np.unique(np.sort(abc[:, :2], axis=1),
                                       axis=0, return_inverse=True, return_counts=True)
    order = order.ravel()
    slots = np.argsort(order)
    first = np.cumsum(counts)-counts
    valid = counts == 2
    valid[order[~np.tile(good, 3)]] = False
    mobility[np.unique(pairs[~valid])] = 0.
    visible = mobility[pairs].max(1) > .025
    length = np.linalg.norm(p[pairs[:, 0]]-p[pairs[:, 1]], axis=1)
    chosen = np.flatnonzero(valid & visible & (length > .00125))
    mid = np.full(len(pairs), -1)
    mid[chosen] = np.arange(len(chosen))+len(p)
    split = mid[order].reshape(3, -1).T
    faces = []
    for tri, row in zip(g.tri, split):
        count = (row >= 0).sum()
        if count == 0:
            faces.append(tri)
        elif count == 3:
            i, j, k = tri
            h, t, r = row
            faces.extend([(i,h,r), (h,j,t), (r,t,k), (h,t,r)])
        elif count == 1:
            turn = np.argmax(row >= 0)
            i, j, k = np.roll(tri, -turn)
            h = row[turn]
            faces.extend([(i,h,k), (h,j,k)])
        else:
            turn = (np.argmin(row)+1) % 3
            i, j, k = np.roll(tri, -turn)
            h, t, _ = np.roll(row, -turn)
            faces.extend([(i,h,t), (i,t,k), (h,j,t)])
    faces = np.asarray(faces, dtype='i')
    centre, neighbour, _ = abc.T
    valence = np.bincount(centre, minlength=len(p)).clip(min=1)
    pull = mobility*.396
    v = np.arange(len(p))
    i, j = pairs[chosen].T
    sample = first[chosen]
    k, l = abc[slots[sample], 2], abc[slots[sample+1], 2]
    h = mid[chosen]
    curve = .125*np.maximum(mobility[i], mobility[j])
    row = np.r_[v, centre, h, h, h, h]
    col = np.r_[v, neighbour, i, j, k, l]
    weight = np.r_[1.-pull, (pull/valence)[centre], .5-curve, .5-curve, curve, curve]
    stencil = coo_matrix((weight, (row, col)), shape=(len(p)+len(h), len(p))).tocsr()
    surface = Surface(stencil @ p, unit(stencil @ n), stencil @ g.uv, faces)
    poses = []
    for dp, dn in keys:
        q = stencil @ dp
        m = unit(stencil @ (n+dn))
        if (shape_quality(surface.p+q, m, faces[faces.max(1) >= len(p)]) <= 0.).any():
            raise ValueError('Inverted subdivision')
        poses.append((q, m-surface.n))
    return surface, poses, stencil @ colour


def pin_ring(out, pr, g, keys, colour):
    """Attach an 8 mm gold wire hoop to the moving nose pin.

    The upper inside arc passes through the pin. Use the same colour flag
    as its gold base. Follow pin translation without stretching the metal
    when the nostril lifts during a smile or a vowel.
    """
    p, n = g.p, g.n
    pin = np.isclose(g.uv[:, 0], -.735)
    if pin.sum() != 144:
        raise ValueError('Missing Sita nose pin')
    centre = p[pin].mean(0)
    u = np.array([.76, 0., .65])
    u /= np.linalg.norm(u)
    v = np.array([0., 1., 0.])
    axis = np.cross(u, v)
    # Forty sections in the circle and eight around the half-mm wire.
    rows, cols = 40, 8
    i, j = np.indices((rows, cols))
    t = (2.*np.pi/rows)*i.ravel()[:, None]
    r = (2.*np.pi/cols)*j.ravel()[:, None]
    radial = np.cos(t)*u + np.sin(t)*v
    ring_n = radial*np.cos(r)+axis*np.sin(r)
    seat = (-u+v)/np.sqrt(2.)
    ring_p = centre + .00375*(radial-seat) + .00025*ring_n
    a = i*cols+j
    b = np.roll(a, -1, 0)
    c = np.roll(b, -1, 1)
    d = np.roll(a, -1, 1)
    faces = np.stack((a, b, c, a, c, d), axis=-1).reshape(-1, 3)+len(p)
    idx = np.concatenate((g.tri, faces), axis=0)
    pr['indices'] = out.array(idx.ravel(), component=5123)
    uv = np.tile([-.735, 0.], (len(ring_p), 1))
    attrs = pr['attributes']
    attrs['TEXCOORD_0'] = out.array(np.vstack((g.uv, uv)))
    attrs['COLOR_0'] = out.array(np.vstack((colour, np.ones((len(uv), 4)))))
    attrs['POSITION'] = out.array(np.vstack((p, ring_p)))
    attrs['NORMAL'] = out.array(np.vstack((n, ring_n)))
    for key, (dp, dn) in zip(pr['targets'], keys):
        offset = np.broadcast_to(dp[pin].mean(0), ring_p.shape)
        key['POSITION'] = out.array(np.vstack((dp, offset)))
        key['NORMAL'] = out.array(np.vstack((dn, np.zeros_like(ring_n))))
    return len(ring_p)


def support_lining(p, n, triangles):
    """Leave room for the lip lining to roll under during consonants.

    The added vertices split long edges of the original 7,625-vertex
    expression mesh. Move the centre of a nearly straight split by a
    fraction of a millimetre. Its animation deltas and UV stay unchanged.
    """
    added = triangles >= BASE_VERTEX_COUNT
    slim = (added.sum(1) == 1) & (shape_quality(p, n, triangles) < .018)
    adjusted = p.copy()
    for face in triangles[slim]:
        i, j, k = np.roll(face, -np.argmax(face >= BASE_VERTEX_COUNT))
        a, b, c = p[[i, j, k]]
        axis = n[face].sum(0)
        axis /= np.linalg.norm(axis)
        u, v = b-a, c-a
        target = .019*(u@u+v@v-u@v)/np.sqrt(3.)
        force = np.cross(b-c, axis)
        if force@force < 1.e-15:
            raise ValueError('Degenerate lip split')
        move = (target-np.cross(u, v)@axis)*force/(force@force)
        if np.linalg.norm(move) > .00011:
            raise ValueError('Lining clearance exceeds the lip surface')
        adjusted[(p == a).all(1)] += move
    return adjusted


def portrait(source, output):
    name = 'sita-portrait.glb'
    src = Source(source / name)
    out = copy_scene(src)
    pr = out.doc['meshes'][0]['primitives'][0]
    g = Surface.read(src, pr)
    fixed = g.p[:, 1] < -.015
    def project(p, normals):
        q, n = warp(portrait_form, p, normals)
        q[fixed], n[fixed] = p[fixed], normals[fixed]
        return q, n

    p, n = project(g.p, g.n)
    seam = p.copy()
    retain_seams(g, g.p, g.n, p, n)
    seam = p-seam
    channels = src.doc['meshes'][0]['extras']['targetNames']
    assert len(channels) == len(pr['targets']) == 28
    keys = []
    for label, target in zip(channels, pr['targets']):
        dp, dn = (src.array(target[k]) for k in ('POSITION', 'NORMAL'))
        q, m = project(g.p+dp, g.n+dn)
        q += seam
        still = (dp == 0.).all(1) & (dn == 0.).all(1)
        q[still], m[still] = p[still], n[still]
        q, m = perform(label, g, p, n, q, m)
        # A straight interpolation between two bent eyelids can reverse a
        # narrow edge halfway through a blink. Correct the moving key only.
        for amount in (.5, 1.):
            sample = p+(q-p)*amount
            before = sample.copy()
            retain_seams(g, g.p+dp*amount, g.n+dn*amount, sample, n+(m-n)*amount)
            q += (sample-before)/amount
        keys.append((q-p, m-n))
        for amount in (.5, 1.):
            before = shape_quality(g.p+dp*amount, g.n+dn*amount, g.tri)
            after = shape_quality(p+(q-p)*amount, n+(m-n)*amount, g.tri)
            if np.any((before > .001) & (after < -.001)):
                raise ValueError('Face inversion in '+label)
    # Apply to the common rest positions after solving all channel deltas.
    p = support_lining(p.astype('f'), n.astype('f'), g.tri)
    colour = src.array(pr['attributes']['COLOR_0'])
    head, keys, colour = round_planes(g, p, n, keys, colour)
    ring_count = pin_ring(out, pr, head, keys, colour)
    save(out, output / name)
    print(name, len(head.p)+ring_count, 'vertices,', len(keys), 'poses, maximum sculpt displacement',
          round(1000*np.linalg.norm(p-g.p, axis=1).max(), 2), 'mm')


def collection(source, output, costumes):
    from court_gold import assemble as jewellery
    from temple_waves import assemble as costumes_and_hair

    portrait(source, output)
    with TemporaryDirectory(dir=output) as stage:
        jewellery(costumes, Path(stage))
        costumes_and_hair(Path(stage), output, output / 'sita-portrait.glb')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--costumes', type=Path)
    args = parser.parse_args()
    if args.output.resolve() in [d.resolve() for d in (args.source, args.costumes) if d]:
        parser.error('Choose a separate output directory')
    args.output.mkdir(exist_ok=True, parents=True)
    if args.costumes:
        collection(args.source, args.output, args.costumes)
    else:
        portrait(args.source, args.output)
