"""Refine the cheek and mandibular silhouette on the animated face itself.

Work on the facial shell. Exclude dental arches, eyelids, inside edges of
the lip, eyeballs, throat join and independent jewellery attachment points.
Split the curved edges using one shared face list for all expression keys.
"""
from study import (np, ART, Source, Surface, WORK, unit, dot, smooth, gauss, mix,
                   shape_quality, copy_scene, reader, parts, save, head_name)
from portrait import expression_delta
from drape_scan import connected
from rounding import split_faces
from scipy.sparse import csr_matrix
from argparse import ArgumentParser


def features(p):
    x, y, z = (p*1.e3).T
    u = abs(x)
    lower = smooth(z, 9., 34.) * (1.-smooth(y, 68., 81.))
    lower *= smooth(y, -30., -17.) * (1.-smooth(u, 60., 70.))
    lower *= 1.-(1.-smooth(u, 29., 42.))*(1.-smooth(abs(y-25.), 13., 23.))
    lower *= 1.-(1.-smooth(u, 20., 34.))*smooth(y, 21., 44.)
    return lower


def transition(p, n, edges, mask, amount):
    # Project a small Laplacian step onto the local normal. The tangential
    # component of a naive blur would move the edges of UV charts.
    a, b = np.concatenate((edges, edges[:, ::-1])).T
    length = np.linalg.norm(p[a] - p[b], axis=1)
    w = smooth(dot(n[a],n[b]), .52, .97) / np.maximum(.002, length)
    w /= np.maximum(.01, np.bincount(a,w)[a])
    average = csr_matrix((w, (a, b)), shape=(len(p), len(p)))
    q = p.copy()
    for _ in range(4):
        slope = np.clip(dot(average@q-q, n), -.00132, .00132)
        q += n*(slope*mask*amount*.56)[:, None]
    shift = np.minimum(1., .00215/np.maximum(1.e-8, np.linalg.norm(q-p, axis=1)))
    q = mix(p, q, shift)
    soft = unit(mix(n, unit(average@n), mask*amount*.67))
    return q, soft


def curve(p, n, edges):
    a, b = edges.T
    span = p[b]-p[a]
    rise = (.119*dot(span,n[b]))[:,None]*n[b] - (.119*dot(span,n[a]))[:,None]*n[a]
    depth = np.linalg.norm(rise, axis=1)
    rise *= np.minimum(1.,.00084/np.maximum(depth, 1.e-10))[:,None]
    return .5*(p[a]+p[b])+rise, unit(n[a]+n[b])


def refine(source, path, strength=.84, budget=680):
    src = Source(source)
    b = copy_scene(src)
    pr = next(parts(reader(b)))[1]
    attr = pr['attributes']
    g = Surface.read(src, pr)
    p0 = g.p.astype(float)
    n0 = g.n.astype(float)
    tri = g.tri
    zone = connected(g)
    shell = zone == np.bincount(zone).argmax()
    mask = features(p0) * shell
    unique, first, weld, copies = np.unique(np.rint(p0*1.e6),axis=0,return_index=True,
                                            return_inverse=True,return_counts=True)
    mask[copies[weld]>1] = 0.
    a, lookup, count = np.unique(np.sort(tri[:, [[0,1],[1,2],[2,0]]].reshape(-1,2),axis=1),
                                 axis=0,return_inverse=True,return_counts=True)
    # Preserve exposed border edges. No new vertex is allowed to open a
    # crack along the UV seam or introduce a split at the socket ring.
    mask[a[count!=2].ravel()] = 0.
    p, n = transition(p0, n0, a, mask, strength)
    base_q = shape_quality(p0,n0,tri)
    for _ in range(8):
        lower = shape_quality(p,n,tri)
        bad = (lower < np.minimum(base_q*.57, .05)) & (base_q > .0)
        if not bad.any():
            break
        ids = np.unique(tri[bad])
        p[ids] = .5*(p0[ids]+p[ids])
        n[ids] = unit(n0[ids]+n[ids])
    left, right = a.T
    mid, _ = curve(p, n, a)
    deviation = np.linalg.norm(mid - .5*(p[left]+p[right]), axis=1)
    length = np.linalg.norm(p[left]-p[right], axis=1)
    separation = dot(n[left],n[right])
    # Also retain the bridge of the nose and the changing brow arc.
    x,y,z = (.5*(p[left]+p[right])*1000.).T
    ridge = (z > 108.) & (y > 42.) & (y < 77.) & (abs(x) < 18.)
    brow = (z > 82.) & (y > 100.) & (y < 117.) & (abs(x) < 57.)
    edge_mask = np.maximum(features(mid), np.where(ridge | brow,.82,.0))
    good = (count == 2) & (separation > .61) & (edge_mask > .11) & (length > .00251)
    good &= shell[left] & shell[right] & (copies[weld[left]]==1) & (copies[weld[right]]==1)
    min_quality = np.full(len(a), 1.)
    np.minimum.at(min_quality,lookup.ravel(),np.repeat(base_q,3))
    good &= min_quality > .108
    score = np.where(good, deviation*edge_mask, .0)
    chosen = np.argsort(-score, kind='stable')[:budget]
    chosen = np.sort(chosen[score[chosen]>.000048])
    def split(use):
        slots = np.full(len(a),-1)
        slots[use] = np.arange(len(use)) + len(p)
        cells = slots[lookup.reshape(-1,3)]
        t = split_faces(tri, cells)
        parent = np.repeat(np.arange(len(tri)),(cells>=0).sum(1)+1)
        return t, parent

    def expand(pos, norm, edges):
        q, u = curve(pos, norm, edges)
        return np.vstack([pos, q]), np.vstack([norm, u])

    # Pose the candidate edges before settling on the final topology.
    # A smile and a speech closure can compress different cheeks.
    poses = [(p,n)]
    for target in pr['targets']:
        dp = expression_delta(src, target['POSITION'])
        dn = expression_delta(src, target['NORMAL'])
        poses.append((p+dp, unit(n+dn)))
    for _ in range(6):
        new, parent = split(chosen)
        trim = np.zeros(len(tri), bool)
        change = (new>=len(p)).any(1)
        for q, m in poses:
            v, r = expand(q, m, a[chosen])
            original = shape_quality(q, m, tri)
            refined = shape_quality(v, r, new)
            bad = change & (refined < np.minimum(.123, original[parent]*.26)) & (original[parent]>.0)
            trim[parent[bad]] = True
        if not trim.any():
            break
        chosen = np.setdiff1d(chosen, lookup.reshape(-1,3)[trim].ravel())
    new, parent = split(chosen)
    edges = a[chosen]
    rest, normal = expand(p, n, edges)
    for key in ('TEXCOORD_0','COLOR_0'):
        channels = src.array(attr[key])
        attr[key] = b.array(np.vstack([channels, channels[edges].mean(1)]))
    attr['POSITION'] = b.array(rest)
    attr['NORMAL'] = b.array(normal)
    pr['indices'] = b.array(new.ravel(), component=5123)
    # A narrow patch of the upper lid stopped short on the left.
    # Adjust the blink key here so fixed and animated brows agree.
    role = source.stem.split('-portrait')[0]
    travel = {'dasharatha': .143, 'ketu': .088, 'janaka': .137, 'vishvamitra': .157}
    if role in travel:
        from eyes import groups
        i = b.doc['meshes'][0]['extras']['targetNames'].index('Blink')
        posed = poses[i+1][0]
        left, right = groups(p,tri[g.uv[tri,0].min(1)>=.0])
        x = p[:,0]*1.e3
        motion = travel[role]*gauss((x+28.)/6.73)
        if role == 'janaka':
            motion += .161*gauss((x-19.)/5.)
        posed[:,1] += (posed[:,1]-p[:,1])*motion
        posed[left|right,2] -= .00018
    for target, (q,m) in zip(pr['targets'], poses[1:]):
        pos, norm = expand(q, m, edges)
        target['POSITION'] = b.array(pos-rest)
        target['NORMAL'] = b.array(norm-normal)
    print('contour', len(p), 'to', len(rest), 'vertices,', len(new)-len(tri), 'new triangles',
          'displaced mm', round(1.e3*np.linalg.norm(p-p0, axis=1).max(), 3))
    save(b,path)


if __name__ == '__main__':
    parser = ArgumentParser()
    parser.add_argument('role')
    parser.add_argument('--strength', type=float, default=.84)
    parser.add_argument('--budget', type=int, default=680)
    parser.add_argument('--test', action='store_true')
    cli = parser.parse_args()
    name = head_name(cli.role)
    refine(WORK/name, (WORK/('smooth-'+name) if cli.test else ART/name), cli.strength, cli.budget)
