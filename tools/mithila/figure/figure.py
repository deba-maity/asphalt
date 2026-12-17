"""Rebuild the skinned rest forms and their fitted dress without changing bone lengths."""
from argparse import ArgumentParser
from functools import partial

from study import (ART, WORK, Source, Surface, np, warp, unit, mix, gauss, shape_quality,
                   original, body_name, wardrobe, copy_scene, parts, reader, save, smooth)
from archer import physique
from scan import Skinned
from drape_scan import connected


def jewellery(p, rest, n, normal, geo, part):
    # Clusters on the shoulder and upper arm are rigid objects on a
    # deforming strand. Grow each seed with the spacing to a lesser degree
    # than the thread, preserving a more circular bead and its drilled core.
    cluster = connected(geo)
    count = np.bincount(cluster)
    centre = lambda a: np.stack([np.bincount(cluster, w)/count for w in a.T], 1)[cluster]
    dp = p - centre(p)
    dr = rest - centre(rest)
    strength = np.maximum(1., np.minimum(1.12, np.sqrt(
        np.bincount(cluster, (dr*dr).sum(1)) / np.maximum(1.e-9, np.bincount(cluster, (dp*dp).sum(1))))))[cluster]
    eligible = np.isin(count[cluster], [50, 66, 88, 90, 120]) & (p[:, 1] < 1.61)
    if part == 'TiedFlowers':
        eligible = count[cluster] < 184
    keep = .43*eligible
    offset = strength[:, None]*dp
    return rest + keep[:, None]*(offset-dr), unit(mix(normal, n, keep))


def build(role, costume, target):
    source = Source(original(body_name(costume)))
    b = copy_scene(source)
    collar = np.load(WORK/(role+'-interface.npz'))
    silks = role in ('sita','malini')
    if silks:
        from court_dress import dress, sleeves
    fn = partial(dress if silks else physique, role=role)
    for name, pr in parts(reader(b)):
        geo = Surface.read(source, pr)
        p = geo.p.astype(float)
        n = geo.n.astype(float)
        if name in ('SweptHair','Hair'):
            continue
        if name in ('Leather', 'Fletching'):
            obj = Skinned(source, name)
            main = obj.joints[np.arange(len(p)), obj.weights.argmax(1)]
            rigid = np.array([obj.names[i].startswith('Travel') for i in main])
            pos, normal = p.copy(), n.copy()
            if not rigid.all():
                pos[~rigid], normal[~rigid] = warp(fn, p[~rigid], n[~rigid])
            # The shoulder strap remains draped on the body. Move the
            # quiver with its arrows as a single fitted piece behind it.
            pos[rigid] += [-.006, .006, -.017]
        else:
            pos, normal = warp(fn, p, n)
        if silks and name == 'Choli':
            pos, normal = sleeves(geo, pos, normal, role)
        if name in ('Rudraksha', 'KnotBinding', 'TiedFlowers'):
            pos, normal = jewellery(p, pos, n, normal, geo, name)
        if name == 'Skin':
            ids = collar['ids']
            if not np.allclose(p[ids], collar['before'], atol=.00001):
                from scipy.spatial import cKDTree
                d, ids = cKDTree(p).query(collar['before'])
                if d.max() > .00001:
                    raise ValueError('Neck reference mismatch')
            pos[ids] = collar['p']
            normal[ids] = collar['n']
        q0 = shape_quality(p, n, geo.tri)
        q1 = shape_quality(pos, normal, geo.tri)
        folds = ((q1 < 0.) & (q0 > 0.)).sum()
        if folds or name == 'Skin':
            print(name, 'new negative normal projections', folds, 'minimum', q1.min().round(4),
                  'max shift mm', round(np.linalg.norm(pos-p, axis=1).max()*1.e3, 1))
        pr['attributes']['POSITION'] = b.array(pos)
        pr['attributes']['NORMAL'] = b.array(normal)
    save(b, target)


if __name__ == '__main__':
    parser = ArgumentParser()
    parser.add_argument('role')
    parser.add_argument('--test', action='store_true')
    args = parser.parse_args()
    for costume in wardrobe(args.role):
        build(args.role, costume, (WORK if args.test else ART)/body_name(costume))
