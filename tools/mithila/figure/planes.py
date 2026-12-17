"""Contour work on the live cast portrait meshes.

The same smooth map is evaluated on the open mouth, blink, thought, brow
and gaze poses. This retains the individual convergence of the two lips
and the fit of the eyelid to the cornea. The lower edge is shared with
the body and must use the identical map on both meshes.
"""
from study import (ART, PIVOT, Source, Surface, original, head_name, body_name, wardrobe,
                   copy_scene, reader, save, warp, gauss, ellipse, mix, dot, unit, np,
                   smooth, parts, shape_quality, prefix, WORK)
from portrait import expression_delta
from drape_scan import connected
from scipy.spatial import cKDTree
from argparse import ArgumentParser


def throat(points, role):
    """Local head coordinates, also used on the upper body and the beads."""
    x, y, z = points.T
    u = abs(x)
    sign = np.tanh(x / 13.)
    scale = {'rama': .78, 'lakshmana': .712, 'sita': .52}.get(role, .73)
    inside = (1.-smooth(u, 64., 116.)) * (1.-smooth(abs(z), 68., 115.))
    height = smooth(y, -173., -95.) * (1.-smooth(y, -31., 17.))
    # From under the ear down to the inner end of the clavicle.
    track = 23. + .328*(y+92.)
    tendon = gauss((u-track)/12.) * smooth(z, -4., 36.)
    dx = .194*x + 1.23*sign*tendon
    dz = .126*(z+8.) + 2.72*tendon
    dz += 1.58*gauss(x/11.)*gauss((y+55.)/15.)*smooth(z, 12., 39.)
    dy = -1.37*gauss(x/24.)*gauss((z-41.)/38.)
    return np.stack([dx, dy, dz], 1) * (inside*height*scale)[:, None]


def rama(p):
    x, y, z = p.T
    u = abs(x)
    sign = np.tanh(x / 12.)
    cheek = smooth(z, 15., 57.)
    front = smooth(z, 57., 97.)

    def patch(cx, cy, rx, ry):
        return ellipse(u, y, cx, cy, rx, ry)

    # Soften the angle of the mandible behind the mouth. Let the underside
    # turn into a rounded chin rather than continuing a straight diagonal.
    corner = patch(55., 13., 18., 21.) * smooth(z, 11., 38.)
    line = patch(46., 6., 19., 21.) * smooth(z, 36., 70.)
    tip = patch(7., -6., 23., 15.) * smooth(z, 71., 101.)
    jaw = patch(26., 3., 14., 15.) * smooth(z, 54., 87.)
    cheek_pad = patch(43., 43., 23., 26.) * cheek
    apple = patch(37., 66., 21., 14.) * smooth(z, 51., 88.)
    dx = -4.31*corner - 1.92*line + 1.94*jaw + .61*tip
    dy = 2.67*corner + 1.08*line - 1.18*jaw + 1.1*tip
    dz = -.78*line + 1.88*jaw + 2.74*tip
    dx += 1.99*cheek_pad + 1.24*apple
    dy += .61*apple - 1.27*cheek_pad
    dz += 3.16*cheek_pad + 1.98*apple
    # Philtrum, alae and a small change of angle between bridge and tip.
    # Keep the lip corners mobile and both dental arches inside the mouth.
    alar = patch(14., 48., 8., 8.)*front
    nose = patch(3., 48., 10., 11.) * smooth(z, 110., 132.)
    ridge = patch(0., 73., 11., 21.) * smooth(z, 105., 124.)
    oral = patch(7., 25., 26., 11.)*front
    dx += -.82*alar + .45*nose + .59*oral
    dy += .87*alar + 1.46*nose + .42*oral
    dz += .97*alar - 1.92*nose - .72*ridge + .58*oral
    # Gentle arc up to the outer brow. Leave a rigid zone around each eye.
    brow = patch(31., 108., 29., 10.)*front
    dx += .51*brow
    dy += (1.43-.035*(u-31.))*brow
    dz += .87*brow
    lid = gauss(((u-31.)/21.)**2)*gauss(((y-89.)/11.)**2)*smooth(z, 60., 90.)
    area = (1.-smooth(u, 60., 71.)) * (1.-lid)
    area *= smooth(y, -31., -13.) * (1.-smooth(y, 121., 143.))
    return np.stack([sign*dx, dy, dz], 1) * area[:, None]


FEATURES = {'rama': rama}


def sculpt(role, p):
    out = p + throat(p, role)
    if role in FEATURES:
        out += FEATURES[role](p)
    return out


def author(role, target):
    src = Source(original(head_name(role)))
    b = copy_scene(src)
    pr = next(parts(reader(b)))[1]
    geo = Surface.read(src, pr)

    # Keep the teeth, tongue and corneas rigid. The oral lining meets
    # the outside at a UV seam. Match the contour at the lip margin.
    islands = connected(geo)
    shell = islands == np.bincount(islands).argmax()
    inner = (~shell) & (geo.p[:, 1] < .061) & (abs(geo.p[:, 0]) < .042)
    enamel = geo.uv[:, 0] < -.9
    iris = (abs(geo.uv[:, 0]-.26355) < .05641) & (abs(geo.uv[:, 1]-.9324) < .05753)
    nearest, _ = cKDTree(geo.p[shell]).query(geo.p)
    shell_weight = np.where(inner, 1.-smooth(nearest, .001, .008), 1.)
    shell_weight[enamel | iris] = 0.

    def deform(p, n):
        fitted, lit = warp(lambda mm: sculpt(role, mm), p, n)
        return mix(p, fitted, shell_weight), unit(mix(n, lit, shell_weight))

    rest, normal = deform(geo.p, geo.n)
    # Snap the interface to a shared, single-precision copy. It has 23
    # vertices per actor, including UV copies on the hair side.
    body = Source(original(body_name(wardrobe(role)[0])))
    skin = Surface.read(body, dict(parts(body))['Skin'])
    d, pair = cKDTree(skin.p).query(geo.p + PIVOT)
    boundary = d < .00001
    assert boundary.sum() == 23
    collar = rest[boundary] - geo.p[boundary]
    if np.max(abs(collar-throat(geo.p[boundary]*1e3, role)*.001)) > 1.e-7:
        raise ValueError('Face edits intruded on neck seam')
    np.savez(WORK/(role+'-interface.npz'), ids=pair[boundary], p=rest[boundary]+PIVOT,
             before=geo.p[boundary]+PIVOT, n=normal[boundary])
    pr['attributes']['POSITION'] = b.array(rest)
    pr['attributes']['NORMAL'] = b.array(normal)
    keys = b.doc['meshes'][0]['extras']['targetNames']
    assert len(keys) == 28
    neutral = shape_quality(rest, normal, geo.tri)
    base = shape_quality(geo.p, geo.n, geo.tri)
    print(role, 'vertices', len(rest), 'max shift, mm', np.linalg.norm(rest-geo.p, axis=1).max()*1e3,
          'neutral new inversions', ((neutral < 0.) & (base > 0.)).sum())
    for key, pose in zip(keys, pr['targets']):
        dp = expression_delta(src, pose['POSITION'])
        dn = expression_delta(src, pose['NORMAL'])
        shaped, lit = deform(geo.p+dp, geo.n+dn)
        delta = shaped - rest
        delta[boundary] = 0.
        bend = lit - normal
        bend[boundary] = 0.
        pose['POSITION'] = b.array(delta)
        pose['NORMAL'] = b.array(bend)
        if np.linalg.norm(delta, axis=1).max() > .085:
            raise ValueError(key)
    save(b, target)


if __name__ == '__main__':
    parser = ArgumentParser()
    parser.add_argument('role', choices=FEATURES)
    parser.add_argument('--test', action='store_true')
    args = parser.parse_args()
    author(args.role, (WORK if args.test else ART) / head_name(args.role))
