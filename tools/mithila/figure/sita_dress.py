"""Hair and silk for Sita's two existing rigged outfits.

Use the same finished, unmodified costumes and separate output directory as
sita_court. Existing material slots, joints and their rest frames are retained.
"""
import argparse
from pathlib import Path

from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d, map_coordinates

from study import (PIVOT, Source, Surface, copy_scene, gauss, np, parts,
                   reader, save, shape_quality, smooth, unit, warp)
from scan import Skinned
from drape_balance import retain_seams
from drape_scan import connected
from sita_throat import clavicle
from sita_cuffs import fit


class Layer:
    """Append details to a skinned material in a single draw surface."""
    def __init__(self, out, name):
        self.out = out
        src = reader(out)
        self.pr = dict(parts(src))[name]
        self.attrs = self.pr['attributes']
        self.data = {k: [src.array(v)] for k, v in self.attrs.items()}
        self.count = len(self.data['POSITION'][0])
        self.faces = [src.array(self.pr['indices']).ravel().astype(int)]

    def add(self, data, triangles):
        p, n = data['POSITION'], data['NORMAL']
        assert self.data.keys() == data.keys()
        assert len(p) == len(n) and np.isfinite(p).all()
        assert np.min(shape_quality(p, n, triangles)) > 0.
        for key, arrays in self.data.items():
            assert len(data[key]) == len(p)
            arrays.append(data[key])
        self.faces.append(self.count+triangles.ravel())
        self.count += len(p)

    def finish(self):
        assert self.count < 65536
        for k, arrays in self.data.items():
            self.attrs[k] = self.out.array(np.vstack(arrays), component=5123 if k == 'JOINTS_0' else 5126)
        self.pr['indices'] = self.out.array(np.concatenate(self.faces), component=5123)


def tube_grid(rows, sides):
    i, k = np.mgrid[:rows, :sides+1].reshape(2, -1)
    a = k/sides * (2.*np.pi)
    lo = np.arange(len(i)).reshape(rows, sides+1)[:-1, :-1].ravel()
    hi = lo+sides+1
    faces = np.stack((lo, lo+1, hi, hi, lo+1, hi+1), 1).reshape(-1, 3)
    return i, k/sides, np.cos(a)[:, None], np.sin(a)[:, None], faces


def lock(layer, head, path, width, thickness, seed, flex=0., sides=7, surface=None):
    """Tapered elliptic locks with a comb direction along the curved path."""
    line = unit(np.gradient(path, axis=0))
    across = unit(np.cross(line, [0., 0., 1.] if surface is None else -surface))
    up = np.cross(line, across)
    i, u, c, s, faces = tube_grid(len(path), sides)
    offset = c*across[i] + thickness*s*up[i]
    normal = unit(c*across[i] + s*up[i]/thickness)
    if surface is not None:
        # A lock on the crown is combed nearly flat. Its outward fibres
        # reflect light with the underlying wave, while a loose curl
        # retains the fully rounded highlight of its elliptical section.
        normal = unit(normal+up[i]*(.63+.18*s))
    # Keep N cross T along the length of the hair, matching the original
    # shell. The shader measures both reflected lobes against that axis.
    tangent = np.cross(line[i], normal)
    pos = PIVOT+.001*(path[i]+width[i, None]*offset)
    t = i/(len(path)-1.)
    v = len(i)
    uv = np.stack((.37*u+seed, .16+1.41*t), 1)
    emergence = smooth(t, .0, .48)
    light = .718+.194*emergence
    roots = .154+.059*np.cos(seed*23.)
    if surface is not None:
        light = .61+.226*emergence+.038*np.sin(seed*31.+t*5.1)
        roots += .068
    colour = np.column_stack((light, roots*np.ones(v),
                              np.zeros(v), 1.-flex*smooth(t, .11, 1.)))
    layer.add({'POSITION': pos, 'NORMAL': normal,
               'TANGENT': np.column_stack([tangent, np.ones(v)]),
               'COLOR_0': colour, 'TEXCOORD_0': uv,
               'TEXCOORD_1': uv*[.91, 2.4]+[.21, -8.+seed],
               'JOINTS_0': np.tile([head, 0, 0, 0], (v, 1)),
               'WEIGHTS_0': np.tile([1., 0., 0., 0.], (v, 1))}, faces)


def plait(layer):
    """Round the three wound lengths and comb smaller waves along each.

    Each ring keeps its four original bindings, from the nape to the
    moving tie. Add only the missing half steps around the circumference.
    """
    first, last = 6072, 9012
    data = layer.data
    rows = np.arange(first, last).reshape(3, 98, 10)
    assert np.all(data['JOINTS_0'][0][rows] == data['JOINTS_0'][0][rows[:, :, :1]])
    assert np.all(data['WEIGHTS_0'][0][rows] == data['WEIGHTS_0'][0][rows[:, :, :1]])
    indices = layer.faces[0].reshape(-1, 3)
    remove = (indices >= first) & (indices < last)
    assert np.sum(remove.all(1)) == np.sum(remove.any(1)) == 5238
    layer.faces[0] = indices[~remove.all(1)].ravel()
    grid = np.empty((3, 98, 19), int)
    grid[:, :, ::2] = rows
    grid[:, :, 1::2] = np.arange(layer.count, layer.count+3*98*9).reshape(3, 98, 9)
    for key, arrays in data.items():
        old = arrays[0][rows]
        mid = .5*(old[:, :, :-1]+old[:, :, 1:])
        if key == 'POSITION':
            centre = old[:, :, :-1].mean(2, keepdims=True)
            mid += .060*(mid-centre)
        elif key == 'JOINTS_0':
            mid = old[:, :, :-1]
        elif key in ('TANGENT', 'NORMAL'):
            mid[..., :3] = unit(mid[..., :3])
        arrays[0] = np.vstack([arrays[0], mid.reshape(-1, old.shape[-1])])
    layer.count += 3*98*9
    radius = data['POSITION'][0][grid]
    normal = data['NORMAL'][0][grid]
    tangent = data['TANGENT'][0][grid]
    colour = data['COLOR_0'][0][grid]
    braid, ring, knot = np.mgrid[:3, :98, :19]
    twist = knot*(2.*np.pi/18.)+.24*np.sin(ring*.31+braid)
    phase = 4.*twist+.65*braid
    along = smooth(ring, 4., 20.) * (1.-smooth(ring, 77., 94.))
    ridge = (.61*np.sin(phase)+.23*np.cos(7.*twist+braid))*along
    radius += .001*ridge[..., None]*normal
    tilt = along*(.149*np.cos(phase)-.083*np.sin(7.*twist+braid))
    y = tangent[..., :3].copy()
    tangent[..., :3] = unit(y+tilt[..., None]*normal)
    normal = unit(normal-tilt[..., None]*y)
    # Averaging the old frame across a ring can leave a tangent that is
    # no longer perpendicular to the new rounded surface.
    q = tangent[..., :3]
    tangent[..., :3] = unit(q-(q*normal).sum(-1, keepdims=True)*normal)
    colour[..., 0] = np.minimum(1., colour[..., 0]+along*.089+ridge*.052)
    colour[..., 1] = .12+.07*np.cos(phase)
    colour[..., 2] = 0.
    data['POSITION'][0][grid] = radius
    data['NORMAL'][0][grid] = normal
    data['TANGENT'][0][grid] = tangent
    data['COLOR_0'][0][grid] = colour
    lo, hi = grid[:, :-1, :-1], grid[:, 1:, :-1]
    a, b = grid[:, :-1, 1:], grid[:, 1:, 1:]
    tri = np.stack((lo, hi, b, lo, b, a), axis=-1).reshape(-1, 3)
    assert np.min(shape_quality(data['POSITION'][0], data['NORMAL'][0], tri)) > .0
    layer.faces.append(tri.ravel())


def hairline(arrays, surface):
    """Grade each short root separately where it emerges from skin."""
    groups = connected(surface)
    size = np.bincount(groups)
    fringe = np.flatnonzero(size[groups] == 14).reshape(-1, 7, 2)
    assert len(fringe) == 258 and (fringe < 13978).all()
    base = arrays['POSITION'][0][fringe[:, 0]].mean(1)
    x, y, _ = (1000.*(base-PIVOT)).T
    # In the existing temple material the red channel carries light from
    # the skin below these fine ribbons. Vary it by clump and strand.
    wave = np.sin(x*.612+y*.45)+.47*np.sin(x*1.17-y*.193)
    gain = .84+.186*wave+.105*np.cos(2.91*x-.67*y)
    gain *= 1.-.23*smooth(abs(x), 47., 74.)
    grade = np.array([.434, .319, .174, .081, .042, .012, 0.])
    arrays['COLOR_0'][0][fringe, 0] = gain[:, None, None]*grade[None, :, None]


def comb(out):
    src = reader(out)
    joints = src.doc['skins'][0]['joints']
    head = [src.doc['nodes'][j]['name'] for j in joints].index('Head')
    hair = Layer(out, 'Hair')
    g = Surface.read(src, hair.pr)
    # Retire the twelve old flyaway strips as complete disconnected parts.
    # The grouped curls below replace them without changing a rig control.
    assert hair.count == 13978+12*27*7
    keep = (g.tri < 13978).all(1)
    assert np.all(g.tri[~keep] >= 13978)
    hair.count = 13978
    hair.faces = [g.tri[keep].ravel()]
    for values in hair.data.values():
        values[0] = values[0][:hair.count]
    hairline(hair.data, g)
    plait(hair)

    # Each lock follows the combing direction of the underlying grid,
    # starting at the hairline and rolling backwards over the crown.
    for side in (-1., 1.):
        start = 3036 if side < 0 else 0
        shell = slice(start, start+32*51)
        base = (g.p[shell]-PIVOT)*1000.
        axes = g.n[shell]
        def combed(array, rows):
            chart = array.reshape(32, 51, 3).transpose(2, 0, 1)
            return np.stack([map_coordinates(v, rows, order=3, mode='nearest') for v in chart], 1)

        t = np.linspace(0., 1., 28)
        for j, (root, radius) in enumerate(((2.6, 1.21), (4.7, 2.46), (5.68, .82),
                                             (8.2, 1.5), (10.5, 2.32), (13.9, 1.33),
                                             (16.5, 1.87), (21.4, 1.53), (23.2, .87))):
            phase = t*6.91+j*1.92+side*1.59
            rows = np.stack([.94+t*(11.61+1.46*np.sin(j+side)),
                             root+.38*np.sin(phase)+.86*t])
            path = combed(base, rows)
            normal = unit(combed(axes, rows))
            buried = 1.-smooth(t, .0, .132)*(1.-smooth(t, .743, 1.))
            width = radius*(1.-.83*buried)*(1.17+.14*np.sin(t*7.34+j))
            lift = .291+.31*np.sin(phase)-2.51*buried
            lock(hair, head, path+lift[:, None]*normal, width, .47,
                 .087*j+.13*side, surface=normal)

        # The loose wave is asymmetric, passing under the narrow flyaways
        # and curling back towards the ear. Only the lengths move in wind.
        key = [[76., 132., 56.], [72., 111., 72.], [66., 86., 76.],
               [68., 65., 67.], [72., 51., 62.], [67., 38., 65.],
               [63., 29., 66.]] if side < 0. else [
               [73., 135., 57.], [70., 112., 74.], [68., 91., 73.],
               [73., 73., 68.], [71., 57., 63.], [65., 42., 64.],
               [64., 32., 62.]]
        curl = CubicSpline(np.linspace(0., 1., len(key)), key, bc_type='natural')
        for j, (r, length) in enumerate(((3.52, .94), (1.85, 1.), (1.16, .86),
                                          (.83, .68), (.57, .77))):
            t = np.linspace(0., 1., 28)
            path = curl(t*length)
            root = smooth(t, 0., .23)
            path[:, 0] += root*(1.71*j-.68+2.16*np.sin(7.1*t+j*.79))
            path[:, 0] *= side
            path[:, 2] += 1.69*np.cos(7.7*t+j*1.34)-.82*j
            width = r*(1.-.942*smooth(t, .26, 1.))*(.61+.39*root)
            lock(hair, head, path, width, .79, .133*j+.142*side,
                 flex=.39+.023*j, sides=8 if j == 0 else 5)
    hair.finish()


def petal(layer, mesh, pin, origin, along, outward, size, stone=0):
    """A low, chased leaf with a single skinned anchor, in millimetres."""
    normal = unit(outward)
    cross = unit(np.cross(normal, along))
    axis = np.array([np.cross(cross, normal), cross, normal])
    a = np.arange(8)*(np.pi/4.)
    rim = np.stack([np.cos(a), np.sin(a)*(1.-.41*np.abs(np.cos(a))),
                    np.zeros_like(a)], 1)
    local = np.vstack([rim, rim*.72+[0., 0., .77], [0., 0., 1.]])
    n = unit(np.vstack([rim+[0., 0., .14], .47*rim+[0., 0., .77], [0., 0., 1.]]))
    i = np.arange(8)
    j = (i+1)%8
    tri = np.stack((i, j, i+8, j, j+8, i+8, i+8, j+8, 0*i+16), 1).reshape(-1, 3)
    count = len(local)
    layer.add({'POSITION': origin+.001*(local*size)@axis, 'NORMAL': n@axis,
               'TEXCOORD_0': np.tile([.5, -float(stone)], (count, 1)),
               'COLOR_0': np.tile([.88, .62, .24, 1.], (count, 1)),
               'JOINTS_0': np.tile(mesh.joints[pin], (count, 1)),
               'WEIGHTS_0': np.tile(mesh.weights[pin], (count, 1))}, tri)


def collar(out):
    """Carry the woven V's lotus leaves onto the two rolled cuffs."""
    src = reader(out)
    cloth = Skinned(src, 'WovenBorder')
    p, n = cloth.mesh.p, cloth.mesh.n
    ids = np.arange(69, 555).reshape(6, 81)
    assert np.allclose(p[ids[2, 40]], [0., 1.4857, .1099], atol=.0003)
    trim = Layer(out, 'Jewellery')
    for k in range(21, 60):
        a, b = ids[2:4, k]
        front = unit(n[a]+n[b])
        tangent = unit(p[a+1]-p[a-1])
        centre = .5*(p[a]+p[b])+.00053*front
        if k%2:
            petal(trim, cloth, a, centre, tangent, front, [2.44, 1.31, 1.17], 3)
        else:
            leaf = unit(p[b]-p[a])
            leaf += .41*np.sign(k-40)*tangent if k%4 else -.39*np.sign(k-40)*tangent
            petal(trim, cloth, a, centre, leaf, front, [4.61, 2.81, 1.34])
            petal(trim, cloth, a, centre+.00117*front, leaf, front,
                  [2.71, 1.63, .79], 1 if k == 40 else 2)
    # At the wedding a pair of red lacquer bands covers the rolled silk.
    # Set each small ornament on the outside of the upper band and follow
    # its own rigid binding. Keep the second one plain beside the gold.
    if 'Lac' in dict(parts(src)):
        lac = Skinned(src, 'Lac')
        for start in (0, 1162):
            band = start+np.arange(33)*7
            assert np.allclose(lac.mesh.p[band[0]], lac.mesh.p[band[-1]])
            for k, pin in enumerate(band[:-1]):
                top = lac.mesh.p[pin]
                outward = lac.mesh.n[pin]
                along = unit(lac.mesh.p[band[k+1]]-lac.mesh.p[band[(k-1) % 32]])
                if k % 2:
                    petal(trim, lac, pin, top, along, outward, [2.07, 1.63, 1.44], 3)
                else:
                    petal(trim, lac, pin, top, along, outward, [6.01, 3.05, 1.72])
                    petal(trim, lac, pin, top+.00133*outward, along, outward,
                          [3.48, 1.76, .89], 2)
        trim.finish()
        return

    # In court the chased leaves sit directly on the rolled silk.
    for start in (555, 1129):
        band = np.arange(start, start+574).reshape(14, 41)
        assert np.allclose(p[band[:, 0]], p[band[:, -1]])
        for k in range(40):
            a, b = band[6:8, k]
            centre = .5*(p[a]+p[b])
            outward = unit(n[a]+n[b])
            around = unit(p[a+1]-p[band[6, (k-1) % 40]])
            along = unit(p[b]-p[a])
            if k % 2:
                petal(trim, cloth, a, centre, around, outward, [2.13, 1.61, 1.46])
            else:
                axis = unit(around+(.49 if k % 4 else -.49)*along)
                petal(trim, cloth, a, centre, axis, outward, [6.29, 3.15, 1.69])
                petal(trim, cloth, a, centre+.00143*outward, axis, outward,
                      [3.92, 1.86, .91], 2)
    trim.finish()


def fall(p):
    """Release the front edge of the veil at the nape and upper arm."""
    x, y, z = p.T
    side = np.tanh(x/38.)
    mask = smooth(z, -81., 31.) * smooth(y, 1190., 1410.) * (1.-smooth(y, 1664., 1782.))
    wrap = gauss((y-1556.)/91.)
    arm = gauss((y-1446.)/63.)
    line = (y-1551.)/24.+side*.64-abs(x)/79.
    face = np.cos(line)
    gather = np.sin((z+5.)/12.+line*.42)
    dx = side*(wrap*(2.51+2.6*face)+arm*(2.67-2.11*face)+3.7*gather)
    dy = wrap*(3.77+2.8*face)+arm*2.1*gather
    dz = 5.6+13.4*wrap+10.2*arm+6.71*face+2.8*np.sin(line*2.19)
    q = p + np.stack((dx, dy, dz), 1)*mask[:, None]
    # Reserve the sweep of the sleeves when Janaka places their hands
    # together. The two shoulders have slightly different bind heights.
    room = gauss((y-1414.-side*12.)/46.) * gauss((z+12.-side*7.)/39.)
    q[:, 0] += side*16.2*room*smooth(abs(x), 186., 247.)
    # Give the back of each deltoid enough ease as the upper arm swings
    # around behind the waist. Leave the jaw and shoulder pins alone.
    sweep = gauss((y-1431.)/54.)*gauss((z+84.)/49.)*smooth(abs(x), 145., 216.)
    q[:, 0] += side*11.2*sweep
    q[:, 2] -= 10.3*sweep
    return q


def pleat(p, n, veil=False):
    """Open the existing gathers below the waist and under the veil.

    Follow the ridges cut into each panel, including asymmetry and the
    much denser fan of folds at the front. Preserve both the end binding
    of the veil and the turn of the sari at the waist.
    """
    x, y, z = p.transpose(2, 0, 1)
    axis = unit(np.stack([x, np.zeros_like(y), z], axis=2))
    radius = np.hypot(x, z)
    if veil:
        row, col = np.mgrid[:59, :89]
        envelope = smooth(row, 22., 37.)*(1.-smooth(row, 50., 58.))
        envelope *= smooth(np.minimum(col, 88-col), 0., 7.)
        base = gaussian_filter1d(radius, 3.34, axis=1)
        change = .48*envelope*(radius-base)
    else:
        envelope = 1.-smooth(y, .798, 1.025)
        base = gaussian_filter1d(radius[:, :-1], 3.76, axis=1, mode='wrap')
        ridge = radius-np.column_stack((base, base[:, :1]))
        # Tucked pleats flare at the hem, where the heavier gold return
        # opens. Keep some softness at the knee rather than a rigid cone.
        depth = .43+.22*(1.-smooth(y, .131, .457))
        change = envelope*depth*np.clip(ridge, -.013, .016)
    raised = p + axis*change[..., None]

    def frame(points):
        along, across = np.gradient(points, axis=(0, 1))
        if not veil:
            across[:, 0] = across[:, -1] = .5*(points[:, 1]-points[:, -2])
        return unit(np.cross(along, across))

    original = frame(p)
    sign = np.sign((original*n).sum(2, keepdims=True))
    bent = unit(n+.87*sign*(frame(raised)-original))
    return raised, bent


def ease(p):
    """The bent sleeve carries the veil outward and back over each cuff."""
    x, y, z = p.T
    side = np.tanh(x/32.)
    room = gauss((y-1409.-16.*side)/84.)*gauss((z+36.-19.*side)/88.)
    room *= smooth(abs(x), 173., 244.)
    room *= smooth(y, 1189., 1280.)*(1.-smooth(y, 1536., 1601.))
    return room, side


def drape_over_cuffs(p):
    room, side = ease(p)
    q = p.copy()
    q[:, 0] += side*room*(10.47+3.27*side)
    q[:, 2] -= room*(14.15+1.55*side)
    return q


def moving_edge(out, src, name, p, n, edge):
    mesh = Skinned(src, name)
    room, side = ease(1000.*p)
    extra = room*(.351+.0585*side)
    if name == 'WeddingVeil':
        rows = extra.reshape(59, 89)
        edge[:] = np.r_[rows[::-1, 0], rows[1:, -1]]
    else:
        # Match the two front selvedges and keep every section of the
        # round gold piping rigid. Its ornaments use the same links.
        extra[:1053] = np.repeat(edge, 9)
        extra[1053:] = 0.
    # Borrow only translation from the cuff. Keep the veil's own swing
    # and exclude arm twist, which would wind it around the wrist.
    links = np.array([mesh.names.index('Cuff'+s+'Travel') for s in ('Right', 'Left')])
    control = links[(side > 0.).astype(int)]
    old = mesh.weights
    weights = np.column_stack([old*(1.-extra[:, None]), extra])
    bones = np.column_stack([mesh.joints, control])
    pick = np.argsort(-weights, kind='stable', axis=1)[:, :4]
    values = np.take_along_axis(weights, pick, axis=1)
    joints = np.take_along_axis(bones, pick, axis=1)
    active = (pick == 4).any(1)
    mesh.joints[active] = joints[active]
    mesh.weights[active] = values[active]/values[active].sum(1, keepdims=True)
    attrs = dict(parts(src))[name]['attributes']
    attrs['JOINTS_0'] = out.array(mesh.joints, component=5123)
    attrs['WEIGHTS_0'] = out.array(mesh.weights)
    return warp(drape_over_cuffs, p, n)


def veil(out):
    edge = np.zeros(117)
    src = reader(out)
    for name in ('WeddingVeil', 'VeilGold'):
        pr = dict(parts(src))[name]
        g = Surface.read(src, pr)
        p, n = warp(fall, g.p, g.n)
        if name == 'WeddingVeil':
            cloth, normals = pleat(p.reshape(59, 89, 3), n.reshape(59, 89, 3), True)
            p, n = cloth.reshape(-1, 3), normals.reshape(-1, 3)
        p, n = moving_edge(out, src, name, p, n, edge)
        retain_seams(g, g.p, g.n, p, n)
        pr['attributes']['POSITION'] = out.array(p)
        pr['attributes']['NORMAL'] = out.array(n)

    # Set small leaf pairs into the rim. They move with the same veil
    # weights as the cord, including the free edges beside both arms.
    src = reader(out)
    cord = Skinned(src, 'VeilGold')
    border = Layer(out, 'VeilGold')
    p = cord.mesh.p[:1053].reshape(117, 9, 3)[:, :8].mean(1)
    for row in range(20, 97):
        d = abs(row-58)
        if d < 8:
            continue
        scale = .61+.39*smooth(float(d), 10., 19.)
        pin = row*9
        normal = cord.mesh.n[pin]
        along = unit(p[row+1]-p[row-1])
        front = unit(np.cross(along, normal))
        # Turn the flared gold fringe toward the front where the edging
        # wraps over the arms. Leave space between its tips and the cuffs.
        x, y, _ = p[row]
        angle = 1.65*smooth(abs(x), .17, .245)*smooth(y, 1.19, 1.315)
        angle *= 1.-smooth(y, 1.44, 1.536)
        scale *= 1.-.104*angle
        curl = np.sin(angle)*front-np.cos(angle)*normal
        face = np.cos(angle)*front+np.sin(angle)*normal
        for side in (-1., 1.):
            point = p[row]+.001*scale*(side*3.7*along+4.9*curl+2.34*face)
            petal(border, cord, pin, point, side*.88*along+curl, face,
                  np.array([5.18, 2.12, 1.36])*scale)
    border.finish()


def sleeve(p):
    """Round the cap and let the brocade gather just above the armband."""
    x, y, z = p.T
    u = abs(x)
    q = p.copy()
    shoulder = smooth(u, 143., 195.)*(1.-smooth(u, 244., 276.))
    upper = gauss((y-1471.)/30.)*gauss((z+42.)/34.)
    turn = gauss((y-1436.)/30.)*gauss((z+24.)/34.)
    hem = gauss((y-1419.)/38.)*smooth(u, 199., 256.)
    back = shoulder*(5.2*upper-1.07*turn)
    q[:, 0] -= np.sign(x)*(.74*back+5.7*hem)
    q[:, 2] += back
    # Suppler silk over the front deltoid with compression lines opening
    # out from the armpit. Keep the top seam under the shoulder pleat.
    # The dense bias seam under either arm reverses under compression.
    # Start beyond those pins and blend the gather into the outside cap.
    front = smooth(z, 19., 79.)*smooth(u, 193., 226.)
    fold = y-.51*(u-171.)
    wave = 2.12*gauss((fold-1418.)/9.)-2.91*gauss((fold-1407.)/7.)
    wave += 1.94*gauss((fold-1396.)/8.)-2.47*gauss((fold-1388.)/6.)
    q[:, 2] += front*(wave-5.94*gauss((y-1444.)/52.))
    q[:, 0] += np.sign(x)*wave*smooth(u, 187., 246.)*smooth(z, -18., 41.)
    return q


def tailoring(out, cuffs):
    src = reader(out)
    pr = dict(parts(src))['Choli']
    g = Surface.read(src, pr)
    # Preserve all narrow vertices and joint weights at the original seam.
    network = connected(g)
    sleeves = np.isin(network, np.argsort(np.bincount(network))[-2:])
    assert sleeves.sum() == 2580 and abs(g.p[sleeves, 0]).min() > .1
    p, n = g.p.copy(), g.n.copy()
    p[sleeves], n[sleeves] = warp(sleeve, p[sleeves], n[sleeves])
    retain_seams(g, g.p, g.n, p, n)
    pr['attributes']['POSITION'] = out.array(p)
    pr['attributes']['NORMAL'] = out.array(n)
    joints, weights = fit(out, sleeves, cuffs)
    pr['attributes']['JOINTS_0'] = out.array(joints, component=5123)
    pr['attributes']['WEIGHTS_0'] = out.array(weights)

    # Let the two borders fall separately at the shoulder.
    pr = dict(parts(src))['Drape']
    g = Surface.read(src, pr)
    ids = np.flatnonzero(connected(g) == 1).reshape(119, 35)
    cloth, base = g.p[ids], g.n[ids]
    row, col = np.mgrid[:119, :35].astype(float)
    hold = smooth(row, 5., 34.)*(1.-smooth(row, 53., 63.))
    centre = col+.81*np.sin(row*.119)+.47*np.cos(row*.21)
    peak = 2.79*gauss((centre-1.31)/1.21)+4.12*gauss((centre-7.34)/1.64)
    peak += 3.74*gauss((centre-16.5)/1.88)+2.94*gauss((centre-24.6)/1.28)
    peak += 3.54*gauss((centre-32.23)/1.08)
    direction = unit(gaussian_filter1d(base, 3.14, axis=1))
    q = cloth+.001*(hold*peak)[..., None]*direction
    def slope(points):
        return unit(np.cross(np.gradient(points, axis=1), np.gradient(points, axis=0)))
    start = slope(cloth)
    sign = np.sign(np.sum(start*base, axis=2, keepdims=True))
    p, n = g.p.copy(), g.n.copy()
    p[ids] = q
    n[ids] = unit(base+.89*sign*(slope(q)-start))
    skirt = np.flatnonzero(connected(g) == 0).reshape(42, 161)
    p[skirt], n[skirt] = pleat(g.p[skirt], g.n[skirt])
    retain_seams(g, g.p, g.n, p, n)
    pr['attributes']['POSITION'] = out.array(p)
    pr['attributes']['NORMAL'] = out.array(n)


def dress(source, output):
    cuffs = {}
    for costume in ('videha', 'bride'):
        name = 'promise-'+costume+'.glb'
        out = copy_scene(Source(source / name))
        comb(out)
        tailoring(out, cuffs)
        clavicle(out)
        collar(out)
        if costume == 'bride':
            veil(out)
        save(out, output / name)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error('Choose a separate output directory')
    args.output.mkdir(exist_ok=True, parents=True)
    dress(args.source, args.output)
