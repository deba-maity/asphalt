"""Fit Sita's temple curls, bridal veil and lotus settings to the final sari.

Run after the fitted dress and light pass. All dimensions are millimetres
from the reference head pivot. The new work uses the rig, materials, normals
and tangent conventions of each original skinned surface.
"""
from scipy.interpolate import CubicSpline

from study import (PIVOT, Source, Surface, copy_scene, gauss, np, parts, reader,
                   save, shape_quality, smooth, unit, warp)
from sita_dress import Layer, Skinned, lock, petal


def cover(p):
    """Let the fabric settle over the crown and flow around both temples."""
    x, y, z = p.T
    side = np.tanh(x/21.)
    frame = smooth(z, -81., 31.)
    crown = smooth(y, 123., 211.)
    temple = gauss((y-81.)/82.)
    jaw = gauss((y+27.)/49.)
    # Keep the back panels and the sleeve bearings on their animated paths.
    edge = smooth(y, -113., 8.)
    fold = np.sin(.043*y+side*.7+.038*z)
    inward = side*frame*edge*(7.8*temple+14.6*jaw-1.3*fold)
    settle = frame*edge*(11.1*crown+3.4*temple)
    over = edge*frame*(14.*temple+18.6*jaw+21.*crown+1.9*fold)
    return p + np.column_stack((-inward, -settle, over))


def silk(out):
    src = reader(out)
    for name, pr in parts(src):
        if name not in ('WeddingVeil', 'VeilGold', 'Jewellery'):
            continue
        geo = Surface.read(src, pr)
        p, n = geo.p.copy(), geo.n.copy()
        # The border has inset buds in the Jewellery surface. Its anchors
        # are separate from the rigid brow and the earrings.
        ids = np.ones(len(p), bool)
        if name == 'Jewellery':
            ids = np.zeros(len(p), bool)
            ids[17571:18957] = True
            assert np.all((p[ids, 1]-PIVOT[1]) > .10)
        p[ids], n[ids] = warp(cover, geo.p[ids]-PIVOT, geo.n[ids])
        p[ids] += PIVOT
        valid = shape_quality(geo.p, geo.n, geo.tri)
        new = shape_quality(p, n, geo.tri)
        if np.any((valid > .001) & (new < -.001)):
            raise ValueError('Folded bridal trim in '+name)
        pr['attributes']['POSITION'] = out.array(p)
        pr['attributes']['NORMAL'] = out.array(n)


def tendrils(out):
    src = reader(out)
    head = [src.doc['nodes'][j]['name'] for j in src.doc['skins'][0]['joints']].index('Head')
    hair = Layer(out, 'Hair')
    for side in (-1, 1):
        # Different rhythms at each temple. The curl turns away from the
        # cheek and back towards the earring. Its finer tips move in wind.
        knots = [[72, 131, 52], [67, 110, 75], [64, 89, 78], [70, 68, 69],
                 [73, 50, 63], [67, 31, 67], [65, 17, 68], [71, 4, 61],
                 [70, -.8, 57]] if side < 0 else [
                 [72, 132, 53], [68, 106, 73], [66, 83, 74], [72, 66, 64],
                 [71, 47, 63], [66, 35, 65], [67, 21, 65], [73, 14, 57]]
        curve = CubicSpline(np.linspace(0., 1., len(knots)), knots, bc_type='natural')
        t = np.linspace(0., 1., 35)
        for k, (radius, end) in enumerate(((3.12, .937), (1.81, .99), (.91, .81), (.57, 1.))):
            path = curve(t*end)
            path[:, 0] = side*(path[:, 0]+1.32*k+.96*np.sin(t*10.+k))
            path[:, 2] += 1.26*np.cos(t*8.2+.77*k)-.41*k
            width = radius*(1.-.965*smooth(t, .42, 1.))*(.54+.46*smooth(t, .0, .29))
            lock(hair, head, path, width, .79, .167*k, flex=.57, sides=7 if k < 2 else 5)
    hair.finish()


def ornament(out, bride):
    """A floral maang tikka and alternating ruby and pearl settings."""
    src = reader(out)
    mesh = Skinned(src, 'Jewellery')
    trim = Layer(out, 'Jewellery')
    local = (mesh.mesh.p-PIVOT)*1000.
    centre = np.argmin(np.linalg.norm(local-[0., 134., 110.], axis=1))
    head = src.doc['skins'][0]['joints'][int(mesh.joints[centre, 0])]
    assert src.doc['nodes'][head]['name'] == 'Head'

    def gem(at, axis, depth, size, stone=0, pin=centre):
        petal(trim, mesh, pin, PIVOT+.001*np.asarray(at), axis, unit(np.array(depth)),
              size, stone)

    normal = np.array([0., .084, 1.])
    up = np.array([0., 1., -.084])
    origin = np.array([0., 133.51, 110.09])
    scale = 1. if bride else .78
    for i in range(10):
        a = .2*np.pi*i
        ray = np.array([np.sin(a), np.cos(a), -.084*np.cos(a)])
        bloom = origin + ray*scale*7.76
        gem(bloom, ray, normal, scale*np.array([4.26, 2.78, 2.02]))
        gem(bloom+1.6*normal, ray, normal, scale*np.array([2.85, 1.56, 1.15]),
            3 if i%2 else 2)
    gem(origin+normal*1.4, up, normal, [6.81, 6.46, 2.62])
    gem(origin+normal*3.7, up, normal, [5.21, 4.91, 2.01], 2 if bride else 1)
    gem(origin+normal*5.45, up, normal, [1.46, 1.46, .73], 3)
    if bride:
        # Follow each side of the centre part, leaving the red bindi clear.
        for sign in (-1, 1):
            path = [[7., 139., 111.], [18., 142., 107.4], [32., 145., 103.8],
                    [49., 148., 96.], [64., 150., 85.], [76., 153., 72.]]
            curve = CubicSpline(np.linspace(0., 1., len(path)), path)
            for j, t in enumerate(np.linspace(0., 1., 22)):
                pos = curve(t)*[sign, 1., 1.]
                tangent = curve(t, 1)*[sign, 1., 1.]
                outwards = unit(pos-[0., 115., 25.])
                gem(pos, tangent, outwards, [3., 1.73, 1.82])
                gem(pos+1.21*outwards, tangent, outwards, [1.81, 1.74, 1.4], 2 if j%4 == 1 else 3)
        # The inner collar follows the existing row of pearls. Attach each
        # setting to the same weighted pin to retain the dip over the chest.
        for j in range(-16, 17):
            pin = 8606+j*35
            top = local[pin:pin+35].mean(0)
            assert abs(top[0]) < 64. and -99. < top[1] < -54.
            outwards = unit(top-[0., -111., 13.])
            axis = np.array([-.67*top[0]/58., 1., -.23])
            point = top+axis*7.4+outwards*1.7
            gem(point, axis, outwards, [5.16, 3.46, 2.87], pin=pin)
            gem(point+2.07*outwards, axis, outwards, [3.69, 1.89, 1.43], 2 if j%2 else 3, pin)
            gem(top+11.81*axis+outwards*2.27, axis, outwards, [1.86, 2.92, 2.24], pin=pin)
    trim.finish()


def finish(source, output):
    for costume in ('videha', 'bride'):
        name = 'promise-'+costume+'.glb'
        out = copy_scene(Source(source/name))
        if costume == 'bride':
            silk(out)
        tendrils(out)
        ornament(out, costume == 'bride')
        save(out, output/name)
