"""Subdivide the neckline under Sita's jewellery and model its two ridges."""
from study import np, parts, reader, shape_quality, unit, smooth, warp, gauss


def refine(values, tri, bones):
    """Split only shared interior edges. Keep neckline seams and UV cuts.

    Longest-edge bisection avoids narrow triangles where the dense trim
    meets the coarse clavicle section. Each new edge retains both of its
    neighbours. All replacement points use the original skinning rig.
    """
    key = 'POSITION'
    x, y, z = values[key].T
    area = (y > 1.455) & (y < 1.593) & (abs(x) < .101) & (z > .0)
    inside = area[tri].all(1)
    rest, patch = tri[~inside], tri[inside]
    for _ in range(24):
        p, n = values[key], values['NORMAL']
        sides = np.stack((patch, patch[:, [1, 2, 0]]), axis=2)
        edges, inv, count = np.unique(np.sort(sides.reshape(-1, 2), 1),
                                      axis=0, return_inverse=True, return_counts=True)
        index = inv.reshape(-1, 3)
        a, b = edges.T
        length = np.linalg.norm(p[a]-p[b], axis=1)
        centre = .5*(p[a]+p[b])
        x, y, z = centre.T
        selected = (count == 2) & (length > .0075)
        selected &= (y > 1.494) & (y < 1.583) & (abs(x) < .064) & (z > .023)
        # Preserve complete influences near the clavicle. Dropping even a
        # small arm weight only on one side can tear the edge in motion.
        influence = np.where(values['WEIGHTS_0'][edges] > 0., values['JOINTS_0'][edges].astype(int), -1)
        joints = np.sort(influence.reshape(len(edges), -1), axis=1)
        selected &= np.sum(np.diff(joints, axis=1, prepend=-1) > 0, axis=1) <= 4
        selected[index[shape_quality(p, n, patch) < .129]] = False
        longest = index[np.arange(len(index)), np.argmax((length*selected)[index], axis=1)]
        selected &= np.bincount(longest, minlength=len(edges)) == 2
        if not np.any(selected):
            break
        mids = np.zeros(len(edges), int)
        mids[selected] = len(p)+np.arange(selected.sum())
        split = selected[longest]
        first = np.argmax(selected[index[split]], axis=1)
        i, j, k = np.take_along_axis(patch[split], (first[:, None]+np.arange(3))%3, axis=1).T
        mid = mids[longest[split]]
        patch = np.vstack((patch[~split], np.stack([i, mid, k], 1), np.stack([mid, j, k], 1)))

        # Interpolate by joint name before selecting the top four weights.
        # Columns of two adjacent vertices can refer to different joints.
        idx = edges[selected]
        joints = values['JOINTS_0'][idx].reshape(len(idx), -1).astype(int)
        weights = values['WEIGHTS_0'][idx].reshape(len(idx), -1)
        dense = np.zeros((len(idx), bones))
        rows = np.arange(len(idx))[:, None]
        np.add.at(dense, (rows, joints), weights)
        keep = np.argsort(-dense, axis=1, kind='stable')[:, :4]
        mass = dense[rows, keep]
        for field, data in values.items():
            if field == 'WEIGHTS_0':
                extra = mass/mass.sum(1, keepdims=True)
            elif field == 'JOINTS_0':
                extra = keep
            else:
                extra = data[idx].mean(1)
                if field == 'NORMAL':
                    extra = unit(extra)
            values[field] = np.vstack([data, extra])
    else:
        raise ValueError('Unfinished neck subdivision')
    return np.vstack([rest, patch])


def anatomy(p):
    x, y, z = p.T
    u = abs(x)
    q = p.copy()
    front = smooth(z, 11., 53.)*(1.-smooth(u, 48., 71.))
    front *= smooth(y, 1497., 1521.)*(1.-smooth(y, 1577., 1592.))
    # The two heads of the sternomastoid pass either side of the notch,
    # narrowing towards the clavicle. Keep the original necklace setting.
    muscle = gauss((u-10.4-.35*(y-1546.))/6.84)*gauss((y-1567.)/21.)
    hollow = gauss(x/11.6)*gauss((y-1545.)/9.14)
    crest = gauss((y-1534.-.29*u)/7.31)*smooth(u, 3., 26.)
    plane = gauss((y-1523.-.26*u)/10.7)
    q[:, 2] += front*(1.19*muscle-1.07*hollow+.81*crest-.66*plane)
    return q


def clavicle(out):
    src = reader(out)
    pr = dict(parts(src))['Skin']
    attrs = pr['attributes']
    values = {k: src.array(v) for k, v in attrs.items()}
    old = src.array(pr['indices']).reshape(-1, 3).astype(int)
    tri = refine(values, old, len(src.doc['skins'][0]['joints']))
    p, n = values['POSITION'], values['NORMAL']
    assert 7228 < len(p) < 8200
    q, m = warp(anatomy, p, n)
    fixed = (p[:, 1] >= 1.592) | (p[:, 1] <= 1.497) | (abs(p[:, 0]) >= .071)
    q[fixed], m[fixed] = p[fixed], n[fixed]
    assert not np.any((shape_quality(p, n, tri) > .0) & (shape_quality(q, m, tri) <= .0))
    values['POSITION'], values['NORMAL'] = q, m
    for k, data in values.items():
        attrs[k] = out.array(data, component=5123 if k == 'JOINTS_0' else 5126)
    pr['indices'] = out.array(tri.ravel(), component=5123)
    print('Neckline', len(p)-7228, 'new vertices,', len(tri)-len(old), 'new faces')
