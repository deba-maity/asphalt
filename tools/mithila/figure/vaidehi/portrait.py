"""Build the playable Vaidehi from the Blender sample, in head-local mm.

Only the dental arches, pierced nose ornament, and channel names come
from the December 21 head. The costume supplies the seam ring.
The skin surface and performance are new.
"""
import argparse
from pathlib import Path
import sys
import numpy as np
from PIL import ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from study import PIVOT, Source, Surface, copy_scene, parts, save, smooth, unit
from surface import Tracer
from vaidehi_motion import deltas, jaw
from vaidehi_skin import bake, relief
from vaidehi_ears import ears, tint
from vaidehi_contour import lower_face


def rig(p):
    """Place the portrait's eye line in the head joint frame.

    Leave the central mask at sculpt scale. The upper and rear cranium
    taper into the existing centre part, braid, and bridal veil.
    """
    x, d, h = p.T
    central = smooth(d, 13., 63.)
    crown = smooth(h, 43., 119.)
    temple = smooth(abs(x), 37., 65.)*smooth(h, -18., 34.)
    y = h+94.3-31.*crown
    z = d+10.+central*(10.8+3.1*smooth(h, 4., 39.))
    # Ease the slope over the whole forehead. The rear half stays under the veil.
    retreat = np.maximum(h-24., 0.)
    z -= central*23.*np.tanh(.0057*retreat**2/23.)
    z += temple*7.
    return np.column_stack((x*(1.+.028*temple), y, z))


def faces(grid, loop=False, reverse=False):
    if loop:
        grid = np.column_stack([grid, grid[:, :1]])
    a, b = grid[:-1, :-1], grid[:-1, 1:]
    c, d = grid[1:, 1:], grid[1:, :-1]
    idx = np.stack((a, b, c, a, c, d), -1).reshape(-1, 3)
    return idx[:, ::-1] if reverse else idx


def normals(p, f):
    a, b, c = p[f].transpose(1, 0, 2)
    v = np.cross(b-a, c-a)
    v /= np.sqrt(np.maximum(1.e-20, np.linalg.norm(v, axis=1)[:, None]))
    index = f.T.flatten()
    return unit(np.stack([np.bincount(index, np.tile(i, 3), minlength=len(p)) for i in v.T], axis=1))


class Head:
    def __init__(self, src):
        self.src = src
        self.names = src.doc['meshes'][0]['extras']['targetNames']
        self.blocks = []
        self.size = 0

    def add(self, label, p, f, uv, moves=None, n=None, dn=None):
        count = len(p)
        if moves is None:
            moves = np.zeros((len(self.names), count, 3))
            if n is None:
                n = normals(p, f)
        if n is None:
            n = normals(p, f)
            dn = np.stack([normals(p+a, f)-n for a in moves])
        if dn is None:
            dn = np.zeros_like(moves)
        assert n.shape == p.shape and np.isfinite(n).all(), label
        assert np.isfinite(moves).all() and moves.shape == (len(self.names), count, 3)
        assert f.min() >= 0 and f.max() < count
        self.blocks.append((label, p, n, uv, f+self.size, moves, dn))
        self.size += count

    def write(self, path):
        out = copy_scene(self.src)
        pr = out.doc['meshes'][0]['primitives'][0]
        print('Head', {k: len(p) for k,p,*_ in self.blocks})
        _, pp, nn, uv, ff, motions, turns = zip(*self.blocks)
        assert self.size < 65536
        attrs = pr['attributes']
        attrs['POSITION'] = out.array(np.vstack(pp)*.001)
        attrs['NORMAL'] = out.array(np.vstack(nn))
        attrs['COLOR_0'] = out.array(np.ones((self.size, 4)))
        attrs['TEXCOORD_0'] = out.array(np.vstack(uv))
        pr['indices'] = out.array(np.vstack(ff).ravel(), component=5123)
        for i, key in enumerate(pr['targets']):
            dp = np.vstack([m[i] for m in motions])
            dn = np.vstack([d[i] for d in turns])
            # Keep submicron noise off the inactive parts of the Web stream.
            dp[np.linalg.norm(dp, axis=1) < .0003] = 0
            dn[np.linalg.norm(dn, axis=1) < .00009] = 0
            key['POSITION'] = out.array(dp*.001)
            key['NORMAL'] = out.array(dn)
        out.doc['asset']['extras']['vaidehi'] = 1
        save(out, path)


def skin(head, src):
    m = np.load(src)
    p, f, q, th, upper = (m[k] for k in ('p','f','q','theta','upper'))
    p = p.astype(float)
    uv, pigment, scatter = bake(p, q, th, upper, m['rgb'], f)
    movement = deltas(p, q, th, upper, head.names)
    points = rig(p)
    dp = np.stack([rig(p+a)-points for a in movement])
    points += lower_face(p, q, th)
    n = normals(points, f)
    dn = np.stack([normals(points+a, f)-n for a in dp])
    # Duplicate only the meridian underneath the hair. Keep matching
    # normals and expression tangents on both sides of the UV cut.
    crossing = np.ptp(uv[f, 0], axis=1) > .5
    ids = np.unique(f[crossing][uv[f[crossing], 0] < .1])
    table = np.arange(len(p))
    table[ids] = len(p)+np.arange(len(ids))
    triangles = f.copy()
    triangles[crossing] = table[f[crossing]]
    idx = np.r_[np.arange(len(p)), ids]
    chart = uv[idx].copy()
    chart[len(p):, 0] += .976
    head.add('Vaidehi', points[idx], triangles, chart, dp[:, idx], n[idx], dn[:, idx])
    return pigment, scatter, points, dp, f, q, th, upper


def throat(head, pigment, body):
    # Use the exact Head-weighted border on both the court and wedding
    # costumes. A separate tube inside this moving seam leaves a dark gap.
    import scipy.spatial
    g = Surface.read(body, dict(parts(body))['Skin'])
    original = Surface.read(head.src, next(parts(head.src))[1])
    distance, _ = scipy.spatial.cKDTree(original.p).query(g.p-PIVOT)
    ids = np.flatnonzero(distance < .00001)
    ring = (g.p[ids].astype(float)-PIVOT)*1000.
    theta = np.arctan2(ring[:,0], ring[:,2]-4.)
    # Cut the texture at the centre back, sharing the same normal.
    theta[theta > np.pi-.0001] -= 2.*np.pi
    order = np.argsort(theta)
    assert len(order)==23 and theta[order[0]] < -3.
    assert np.allclose(ring[order[0]], ring[order[1]], atol=.001)
    order = np.r_[order[1:], order[:1]]
    rim = ring[order]
    normal = g.n[ids[order]]
    t = theta[order]
    t[-1] += np.pi*2.
    u = .5+t/(2.*np.pi)
    # Continue the tangents at the shared edge before rounding the
    # sternomastoid into the mandible. Close the upper ring inside the jaw.
    v = np.linspace(0., 1., 16)[:,None]
    height = rim[:,1]+(55.-rim[:,1])*v
    arrival = smooth(v, .0, .54)
    top = smooth(height, 0., 55.)
    x = np.sin(t)*(44.-7.*top)
    d = 4.+12.*top+np.cos(t)*(47.-13.*top)
    z = rim[:,2]+(height-rim[:,1])*(-normal[:,1]*normal[:,2])
    a = rim[:,0]+(height-rim[:,1])*(-normal[:,1]*normal[:,0])
    p = np.stack((a+(x-a)*arrival, height, z+(d-z)*arrival), -1)
    p = p.reshape(-1,3)
    f = faces(np.arange(height.size).reshape(height.shape))
    n = normals(p, f).reshape(*height.shape, 3)
    n[:,0] = n[:,-1] = unit(n[:,0]+n[:,-1])
    n[0] = normal
    uv = np.stack(np.broadcast_arrays(.013+.165*u, .89+.096*(1.-v)), -1).reshape(-1,2)
    draw = ImageDraw.Draw(pigment)
    draw.rectangle((0,.88*pigment.height,.19*pigment.width,pigment.height), fill=(178,107,73))
    head.add('throat', p, f, uv, n=n.reshape(-1,3))


def eyes(head, side):
    # A separate curved optical surface behind the sculpted lid margins.
    # Rotate the central iris under the lids, damping to zero at its rim.
    a, r = np.meshgrid(np.arange(18)*np.pi/9, [.12,.23,.36,.50,.68,.86,1.])
    r = np.r_[0, r.ravel()]
    a = np.r_[0, a.ravel()]
    dx, dy = 17.7*r*np.cos(a), 10.8*r*np.sin(a)
    centre = 31.5*side
    def cap(x, y):
        t = abs(x)-31.5
        d = 78.1-.039*t*t-.034*(y-side*.3)**2-.178*t
        return rig(np.column_stack((x, d-.29-3.25*smooth(y-side*.3,3.9,8.), y)))
    x, y = centre + dx-.77*side, dy+.3*side-.04
    p = cap(x,y)
    rings = np.arange(1,len(x)).reshape(-1,18)
    middle = np.column_stack([np.zeros(18, int), rings[0], np.roll(rings[0],-1)])
    f = np.vstack((middle, faces(rings, loop=True, reverse=True)))
    uv = np.column_stack((.26355+.05628*dx/19.7,.9324-.05710*dy/16.8))
    steps = {'LookLeft': (4.5,0), 'LookRight': (-4.5,0), 'LookUp': (0,2.8), 'LookDown': (0,-3.)}
    motions = np.zeros((len(head.names), len(x), 3))
    w = smooth(r, 1.04, .32)
    for name, (du,dv) in steps.items():
        motions[head.names.index(name)] = cap(x+du*w, y+dv*w)-p
    motions[head.names.index('Blink'), :, 2] = -.83
    head.add('eye '+str(side), p, f, uv, motions)


def lashes(head, base, rim, travel, side, top):
    """Two rows of swept, tapered lashes bound to the moving lid margins."""
    # Each strand follows a single material point on the wet line. Interpolate
    # between samples so none of the tips has to slide during a blink.
    rng = np.random.default_rng(1553+side+3*int(top))
    count = 52 if top else 24
    t = (np.arange(count)+rng.uniform(.16, .84, count))/count
    t = (.038+.954*t) if top else (.13+.80*t)
    x = np.abs(base[:, 0])
    u = np.interp(16.+31.*t, x, np.arange(len(x)))
    j = np.minimum(u.astype(int), len(x)-2)
    w = (u-j)[:, None]
    roots = base+rim*(.82 if top else .68)
    origin = roots[j]*(1.-w)+roots[j+1]*w
    moves = travel[:, j]*(1.-w)+travel[:, j+1]*w

    v = 2.*t-1.
    # Lash roots leave the lid almost horizontally before curling upward.
    length = rng.uniform(4.45, 7.35, count)*(.59+.41*np.cos(v-.4))
    length *= smooth(t, .01, .25)*smooth(t, 1.065, .91)
    if not top:
        length *= .51
    spread = .36+.37*v+rng.uniform(-.17, .18, count)
    curl = rng.uniform(.50, .75, count)*(1.-.54*np.maximum(v, 0.))
    pitch = rng.uniform(-.14, .04, count)
    if not top:
        pitch, curl = rng.uniform(.24, .36, count), .36
    width = rng.uniform(.116, .207, count) if top else rng.uniform(.069, .113, count)
    direction = 1. if top else -1.
    def path(s, edge):
        dx = side*length*s*spread+width*edge
        dy = direction*length*s*(pitch+s*curl)
        dz = .13+.54*length*np.sin(1.84*s)
        return origin+np.stack([dx, dy, dz], axis=1)

    shafts = np.stack([path(0., -1.), path(0., 1.), path(.53, -.6),
                       path(.53, .6), path(1., 0.)], axis=1)
    indices = np.array([[0, 1, 3], [0, 3, 2], [2, 3, 4]])
    if not top:
        indices = indices[:, ::-1]
    f = (np.arange(count)[:, None, None]*5+indices).reshape(-1, 3)
    opacity = [.97, .97, .88, .88, .46] if top else [.48, .48, .38, .38, .12]
    uv = np.tile(np.column_stack([np.full(5, -.28), opacity]), (count, 1))
    vertices = shafts.reshape(-1, 3)
    head.add('lashes %s %s'%(side, top), vertices, f, uv, moves.repeat(5, axis=1),
             n=normals(vertices, f))


def edges(head, p, dp, q, th, upper):
    # The wet line, lash fans and oral lining grow out of the two open
    # boundary loops and share every movement of their attachment points.
    for side in (-1, 1):
        for top in (True, False):
            ids = np.flatnonzero((q == 0.) & (upper == top) & (np.sign(th) == side) &
                                 (abs(th)<1.) & (abs(69.*np.sin(abs(th))-31.5)<15.49))
            ids = ids[np.argsort(abs(th[ids]))]
            base = p[ids]
            progress = (abs(base[:, 0])-16.)/31.
            curve = np.sin(progress*np.pi)**.57
            # Roll under the eyelid and shade the inside edge.
            rim = np.c_[side*.19*curve, (.39 if top else -.33)*curve, .42*curve]
            layer = np.vstack((base+[0,0,-1.44], base, base+rim))
            idx = faces(np.arange(len(layer)).reshape(3,-1), reverse=top != (side > 0))
            color = np.repeat([.32,.66,.85] if top else [.34,.53,.74], len(ids))
            uv = np.c_[np.full(len(layer), -.24 if top else -.53), color]
            head.add('lid %s %s'%(side,top), layer, idx, uv, np.tile(dp[:,ids], (1,3,1)))
            lashes(head, base, rim, dp[:, ids], side, top)

    # Continue the two lip borders into the mouth, with normals facing
    # the inside of the chamber. Share displacements with the lips all
    # the way back so the corners stay closed when speaking in profile.
    aperture = (q == -61.) & (abs(th) < .49)
    returns = []
    anchors = []
    for top in (True, False):
        ids = np.flatnonzero(aperture & (upper == top))
        base = p[ids]
        behind = base.copy()
        # The central vault leaves the animated tongue and incisors visible.
        behind[:, 2] -= 17.+8.*smooth(abs(base[:, 0]), 18., 8.)
        behind[:, 1] += 4. if top else -3.
        returns.append(behind)
        anchors.append(ids)
        layer = np.vstack((base, behind))
        f = faces(np.arange(len(layer)).reshape(2, -1), reverse=top)
        head.add('lining '+str(top), layer, f, np.tile([-2., 0.], (len(layer), 1)),
                 np.tile(dp[:, ids], (1, 2, 1)))

    # Separate edge normals for the back and sides. Both lip curves
    # already share their endpoints on the sculpt.
    high, low = anchors
    upper_wall, lower_wall = returns
    shell = np.vstack([lower_wall, upper_wall])
    rear = faces(np.arange(len(shell)).reshape(2, -1))
    left = np.stack([p[low[0]], lower_wall[0], upper_wall[0]])
    right = np.stack([p[low[-1]], upper_wall[-1], lower_wall[-1]])
    ends = len(shell)+np.arange(6).reshape(2, 3)
    shell = np.vstack([shell, left, right])
    ids = np.r_[low, high, low[0], low[0], high[0], low[-1], high[-1], low[-1]]
    head.add('palate', shell, np.vstack([rear, ends]),
             np.tile([-2.1, 0.], (len(shell), 1)), dp[:, ids])


def tongue(head):
    # A low curved pad behind the lower incisors. Open vowels lower the
    # dorsum with the jaw. Alveolar consonants lift the blade independently.
    a, t = np.meshgrid(np.linspace(-1., 1., 17), np.linspace(-1.5, 1.32, 13))
    x = a*(13.+2.*np.cos(t))
    y = 26.6+7.2*np.sin(t)-1.94*a*a-.5*np.exp(-(a/.18)**2)
    z = 79.9+10.35*np.cos(t)-7.6*a*a
    p = np.stack((x,y,z), -1).reshape(-1, 3)
    grid = np.arange(a.size).reshape(a.shape)
    colour = np.clip(.47+.42*np.sin(t)-.34*a*a, .02, 1.)
    uv = np.column_stack((np.full(a.size, -2.63), colour.ravel()))
    lower = smooth(p[:,1], 33., 23.)
    moves = jaw(head.names)[:,None,[0,2,1]]*(.46+.45*lower[None,:,None])
    tip = (1.-a*a)*np.exp(-((t-.83)/.64)**2)
    for name, lift in [('Mouth03',2.7), ('Mouth04',3.1), ('Mouth08',3.7), ('Mouth09',1.8)]:
        moves[head.names.index(name),:,1] += lift*tip.ravel()
    head.add('tongue', p, faces(grid), uv, moves)


def fittings(head, p, dp, f):
    src = head.src
    g = Surface.read(src, next(parts(src))[1])
    # Preserve the two existing sets of individual rounded incisors and
    # molars. Their new rest position is measured from Vaidehi's lip line.
    for code, shift in ((-1.3, (0.,9.1,-1.7)),(-1.4,(0.,6.4,3.3))):
        keep = np.isclose(g.uv[:,0], code)
        tri = (keep.cumsum()-1)[g.tri[keep[g.tri].all(1)]]
        pts = g.p[keep]*1000.+shift
        if code == -1.3:
            # Show the central incisal edges below the upper lip during
            # speech and let the line rise at the corners of the mouth.
            pts[:,1] += -1.73+.0105*pts[:,0]**2
        moves = None
        if code == -1.4:
            moves = np.repeat(jaw(head.names)[:,None,[0,2,1]], len(pts), axis=1)
        head.add('arch '+str(code), pts, tri, g.uv[keep], moves, n=g.n[keep])

    # Seat a rigid, mobile nath on the *new* ala. Keep the wire's metal
    # cross section intact under the nasal and cheek expression channels.
    gold = np.isclose(g.uv[:,0], -.735)
    pts = g.p[gold]*1000.
    centre = pts[:144].mean(0)
    x, y = 13.25, 61.
    nose = Tracer(p[f]*.001)
    depth = nose.first(np.array([[x,y,150.]])*.001, np.array([[0.,0.,-1.]]), .10)[0]
    seat = np.array([x, y, 150.-depth*1000.+.45])
    assert 104. < seat[2] < 119., seat
    tri = (gold.cumsum()-1)[g.tri[gold[g.tri].all(1)]]
    nearest = np.argsort(np.linalg.norm(p-seat, axis=1))[:5]
    moves = np.repeat(dp[:,nearest].mean(1)[:,None,:], len(pts), axis=1)
    head.add('nath', pts-centre+seat, tri, g.uv[gold], moves, n=g.n[gold])


def build(source, grid, output, preview):
    output.mkdir(parents=True, exist_ok=True)
    head = Head(Source(source/'sita-portrait.glb'))
    pigment, scatter, p, dp, f, q, th, upper = skin(head, grid)
    throat(head, pigment, Source(source/'promise-videha.glb'))
    head.add('ears', *ears())
    pigment = tint(pigment)
    for s in (-1, 1):
        eyes(head, s)
    edges(head, p, dp, q, th, upper)
    tongue(head)
    fittings(head, p, dp, f)
    head.write(output/'sita-portrait.glb')
    pigment.save(output/'sita-pigment.webp', quality=97, method=6)
    relief().save(output/'vaidehi-normal.webp', lossless=True, method=5)
    if preview:
        scatter.save(output/'sita-scatter.webp', lossless=True)


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--source', type=Path, required=True)
    cli.add_argument('--grid', type=Path, default=HERE/'head.npz')
    cli.add_argument('--output', type=Path, required=True)
    cli.add_argument('--preview', action='store_true', help='Write provisional visibility for fitting only.')
    opt = cli.parse_args()
    if opt.source.resolve() == opt.output.resolve():
        cli.error('Keep the source fittings and the new head separate.')
    build(opt.source, opt.grid, opt.output, opt.preview)
