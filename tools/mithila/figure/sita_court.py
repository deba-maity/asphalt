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
# facial and jewellery vertices are checked by portrait_motion.py.
BASE_VERTEX_COUNT = 7625


# The profile and frontal sit at about 3.8 px per mm with a pupil
# separation of 60 mm. The eye line is at 94 mm. Build the depth of the
# facial mask from sagittal sections before turning the alae, vermilion,
# cheeks and sockets. Columns are 10 mm apart, from the median to the ear.
# Values are the depth change from the 67985d4 animation cage in mm.
_RELIEF = np.array([
    [-3, -3, -4, -5, -4,  0,  0,  0, 0],   # under the jaw
    [-4, -4, -5, -7, -7, -4, -1,  0, 0],   # chin
    [-5, -5, -7, -9,-10, -7, -3,  0, 0],
    [-9, -9, -9,-11,-13,-12, -5,  0, 0],
    [-9,-10,-11,-13,-16,-17,-10, -2, 0],
    [-9,-10,-11,-15,-17,-17,-10, -2, 0],   # upper lip
    [-7, -6, -7,-12,-14,-14,-10, -2, 0],
    [-3, -3, -6, -9,-10,-11, -8, -2, 0],   # alar base
    [-3, -4, -6, -8, -8, -9, -7, -2, 0],
    [-4, -5, -6, -7, -7, -7, -5, -1, 0],
    [-5, -5, -6, -5, -5, -5, -3,  0, 0],   # inner canthus
    [-6, -6, -6, -6, -6, -6, -4,  0, 0],
    [-5, -5, -5, -5, -5, -5, -4,  0, 0],   # brow
    [-4, -4, -4, -4, -4, -4, -2,  0, 0],
    [-1, -1, -1, -1, -1, -1, -1,  0, 0],
    [ 0,  0,  0,  0,  0,  0,  0,  0, 0],
], dtype=float)


def portrait_form(p):
    """Reconstruct the front, three-quarter and profile on the same volume.

    The field extends into the skull to move the gums, tongue and inner
    lids with the outer envelope. The hair, ears and neck have fixed seats.
    Work in millimetres. Lay out the primary volumes, then fit the eyelid
    folds, smile lines, alar rims and lip seal in that same space. The
    last pass uses the displaced depth to turn the wing into the cheek.
    """
    from scipy.ndimage import map_coordinates
    x, y, z = p.T
    a = abs(x)
    s = np.tanh(x/6.)
    mask = smooth(y, -15., -5.) * (1.-smooth(y, 124., 142.))
    side = smooth(z, 19., 72.)
    face = smooth(z, 49., 86.)
    mouth = smooth(z, 62., 101.)

    def oval(u, v, w, h):
        return gauss((a-u)/w)*gauss((y-v)/h)

    # Build an oval lower face with a full malar curve into the temple.
    # Depth drops behind the mouth without a ledge at the commissure.
    dz = map_coordinates(_RELIEF, (1.+y*.1, a*.1), mode='nearest')*side
    angle = oval(48., 28., 23., 26.)*side
    roll = oval(28., 9., 21., 17.)*side
    chin = oval(0., 1., 20., 16.)*face
    cheek = oval(43., 59., 24., 27.)*side
    pad = oval(30., 60., 16., 20.)*side
    dx = s*(1.04*angle-.12*roll+1.12*chin+2.57*cheek)
    dy = 1.02*angle+1.41*roll+2.57*chin-.09*cheek
    dz += 1.71*chin+2.12*pad+1.65*cheek-.83*roll
    dz += face*(1.68*oval(27., 31., 16., 19.)-.81*oval(3., 14., 12., 6.))
    dz -= side*1.14*oval(56., 52., 13., 36.)

    # Continuous curvature around the orbital margin. Move the cornea,
    # waterline, lash roots and lid folds together. The highest point of
    # the arch sits just outward of the iris and falls at the temple.
    orbit = oval(31., 94., 31., 19.)*face
    inner = oval(16., 93., 10., 10.)*face
    outer = oval(47., 94., 14., 10.)*face
    centre = oval(30., 94., 14., 9.)*face
    brow = oval(27., 114., 26., 11.)*face
    tail = oval(48., 115., 13., 10.)*face
    root = oval(15., 112., 14., 11.)*face
    dx -= s*(2.35*orbit-.17*inner+.52*outer+2.13*root+1.88*brow)
    dy += centre*(y-93.)*.096-.52*inner-.12*outer+1.03*centre
    dy += (-5.87+.41*s)*brow-.26*root-5.32*tail
    dy += 1.04*oval(40., 116., 13., 10.)*face
    dz += .56*orbit+1.11*inner-.95*brow
    dz += face*(1.22*oval(23., 80., 15., 9.)-.57*oval(28., 103., 15., 5.))

    # Lower lid embraces the globe in a cup, without the straight
    # lower edge of the speech cage. Curl the lash line into the fold.
    floor = oval(29., 88., 19., 6.)*face
    dy += .52*floor + face*(.82*oval(42., 90., 7., 4.)+.53*oval(20., 88., 6., 4.))
    dz += face*(.71*oval(29., 89., 17., 4.)-.47*oval(30., 84., 15., 5.))
    dy -= .29*oval(39., 100., 11., 6.)*face
    dz -= 1.26*oval(46., 113., 15., 9.)*face

    # Tilt the orbital surface forward above the pupil. The cornea and
    # rims share the same shear, including at both ends of a blink.
    dz += (y-94.)*.271*oval(31., 94., 21., 11.)*face
    dy += face*(.47*oval(36., 100., 8., 5.)-.19*oval(33., 89., 8., 6.))
    dz += .53*oval(17., 90., 9., 10.)*face

    # Rounded cartilaginous tip, narrow bridge, visible nostril wings.
    # Place the sill just above the philtrum, under the turning tip.
    bridge = oval(0., 78., 10., 18.)*mouth
    radix = oval(0., 97., 9., 11.)*mouth
    tip = oval(1., 62., 11., 10.)*mouth
    wing = oval(14., 61., 7., 8.)*mouth
    base = oval(5., 55., 10., 6.)*mouth
    dx += s*(.32*wing+1.37*tip-.17*bridge)
    dy += -.33*tip+.58*base-1.39*wing
    dz += -1.64*tip-.34*base-1.63*bridge-1.24*radix+.83*wing
    dz += mouth*(.31*oval(9., 57., 5., 5.)-.86*oval(17., 59., 5., 9.))
    dy += mouth*(-1.74*oval(10., 56., 5., 5.)+.26*oval(0., 57., 5., 4.))

    # The two lip volumes meet on a shallow curve. Soften the central
    # notch, retaining the lining for the lip seal, and make the smile
    # fall away slightly more on her right.
    corner = oval(25., 35., 14., 13.)*mouth
    centre = oval(5., 33., 14., 11.)*mouth
    upper = oval(5., 39., 13., 6.)*mouth
    lower = oval(4., 24., 14., 7.)*mouth
    dx += s*(-.49*corner+1.66*lower+1.31*upper)
    dy += (-1.94+.39*s)*corner+2.21*upper+.46*lower-.64*centre
    dy += mouth*(1.24*oval(0., 31., 6., 5.)+1.17*oval(0., 21., 5., 6.))
    dy -= mouth*(.57*oval(11., 32., 9., 7.)+2.14*oval(16., 26., 9., 10.))
    dz += .77*upper-.76*lower+.55*corner
    dz += mouth*(2.03*oval(16., 29., 10., 11.)-.76*oval(9., 31., 8., 6.))
    dz -= mouth*.61*oval(6., 42., 12., 4.)

    # Describe the turn below the zygoma with a softly defined smile
    # line, sitting lateral to the moving edge of the lip.
    naris = 19.+.43*(51.-y)
    dz += face*(1.32*oval(24., 46., 19., 16.)
                -.96*gauss((a-naris)/5.)*gauss((y-44.)/14.))
    dx += s*1.23*oval(34., 21., 21., 14.)*side

    # Deep-set eyes. Cup the upper fold around the globe instead of
    # letting a diagonal edge pinch the outer third of the aperture.
    # Its lateral crest turns down just before the temple.
    crease = 100.2-.016*(a-32.)**2
    high = oval(39., 98., 10., 6.)*face
    outer_lid = oval(45., 91., 7., 4.)*face
    lid = gauss((y-crease)/3.3)*gauss((a-31.)/16.5)*face
    hood = gauss((y-crease-4.1)/2.6)*gauss((a-31.)/17.)*face
    dx += s*(-.69*high-.93*outer_lid+.43*inner-1.29*root)
    dy += 1.58*high+.26*outer_lid+.53*inner-.36*lid
    dz += 1.28*lid-.82*hood+.15*high

    # Reduce the brow peak while lifting the point above the tear duct.
    dy += face*(.97*oval(18., 113., 14., 10.)-1.44*oval(42., 115., 15., 10.))
    dz -= .82*brow

    # Turn the alar wings into the cheek, and the root into the inner
    # eye. Avoid the strong notches on either side of the tip in profile.
    dx += s*(.78*tip+.44*bridge-.54*wing)
    dz += face*(1.49*oval(18., 62., 7., 11.)+1.2*oval(8., 73., 7., 12.))
    dz -= .43*tip+.69*radix
    dy += mouth*(-1.47*oval(1., 63., 12., 9.)+.97*oval(7., 55., 10., 6.))

    # Round out the diagonal jaw and compress the ledge above the upper
    # lip. Carry the side pads of the chin into the cheek during speech.
    dx += s*side*(.87*oval(43., 38., 18., 26.)+1.42*oval(56., 83., 14., 21.))
    dz += side*(2.18*oval(38., 32., 27., 24.)+2.41*oval(27., 10., 12., 15.))
    dz += 1.09*chin-.67*roll
    dy += .37*chin-.93*angle
    dz += mouth*(-1.56*oval(4., 40., 13., 6.)+1.38*oval(15., 35., 12., 13.))
    dz += mouth*(1.41*oval(0., 32., 12., 4.)-.46*oval(12., 28., 11., 6.))
    dy += mouth*(.49*oval(11., 33., 12., 6.)-.83*oval(5., 40., 10., 6.))
    dy += .74*lower+.43*corner
    dx += .91*s*corner

    # Under load the wing turns into the cheek over a very short fold.
    # Pull the deep part forward, retaining the convex nose tip and the
    # clearance inside each nostril. The pin follows this same mapping.
    wing_roll = oval(14.8, 64., 6.7, 8.3)*smooth(z, 94., 108.)
    dz += .48*wing_roll*(110.4-(z+dz))
    dz += face*1.23*oval(13., 70., 9., 10.)
    dy -= mouth*.47*oval(1., 61., 7., 7.)

    # Ease open the upper vermilion and return volume near the bow.
    # Stretch away from the lip seal and toward the philtrum.
    dy += mouth*(1.61*oval(6., 39., 13., 5.1)-.63*oval(2., 32., 14., 4.8))
    dy -= mouth*.61*oval(21., 35., 10., 13.)
    dz += mouth*(.89*oval(5., 38., 12., 6.)-.49*oval(5., 24., 13., 8.))

    # Let the lower eyelid rise into each corner, tapering the outer lid.
    dy += face*(.42*oval(17., 88., 7., 4.)-.19*oval(30., 89., 8., 4.))
    dx += s*face*(.49*oval(22., 93., 9., 11.)-.44*oval(42., 92., 11., 9.))
    return p+np.column_stack((dx, dy, dz))*mask[:, None]


def perform(label, g, p, n, q, m):
    """Carry the lid with an upward glance and lift the cheek with a smile.

    Keep all 28 names, eye rotations and tongue and jaw channels intact.
    The neck and the fixed back of the head stay on the original rig.
    """
    if label == 'Blink':
        # Let each globe recede under the closing lids. Their arcs differ
        # across the two eyes. Move each entire corneal island together
        # so a moving iris cannot break through the lid during a glance.
        u, v = g.uv.T
        globe = (abs(u-.26355) < .0571) & (abs(v-.9324) < .05765)
        if globe.sum() != 146 or np.any(globe[g.tri].any(1) != globe[g.tri].all(1)):
            raise ValueError('Expected two complete corneal islands')
        q[globe, 2] -= np.where(p[globe, 0] < 0., .0011, .0019)
        return q, m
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
    """Subdivide the cheeks, jaw, chin, nose, eyelids and lips on all 28 keys.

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
    # A narrow belt between the brow and upper lid needs enough vertices
    # for a rounded fold. Hold the lash roots and the moving lip seal fixed.
    t = g.uv[:, 1]
    fold = smooth(a, 13., 20.)*(1.-smooth(a, 44., 53.))
    fold *= smooth(t, .228, .248)*(1.-smooth(t, .264, .273))
    upper = (1.-smooth(a, 15., 26.))*smooth(t, .368, .38)*(1.-smooth(t, .39, .399))
    lower = (1.-smooth(a, 12., 22.))*smooth(t, .41, .421)*(1.-smooth(t, .428, .44))
    mobility = np.maximum.reduce([nose, jaw, cheek, .72*fold, upper, lower])*smooth(z, 34., 78.)
    skin = (g.uv[:, 0] > .18) & (g.uv[:, 0] < .82) & (g.uv[:, 1] < .55)
    safe = skin & (np.arange(len(p)) < BASE_VERTEX_COUNT)
    safe &= (y < 82.) | ((a < 10.) & (y < 91.)) | ((t < .277) & (y > 94.))
    mobile = (fold+upper+lower) > 0.
    good = safe[g.tri].all(1) & (shape_quality(p, n, g.tri) > .155)
    local = np.flatnonzero(mobile[g.tri].any(1) & good)
    for dp, dn in keys:
        good[local] &= shape_quality(p+dp, n+dn, g.tri[local]) > .089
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
