"""Replay the Vaidehi GLB under the actual scene expression tracks.

Use check_silk.ps1 to capture the three takes. For an existing capture,
python tools/mithila/figure/portrait_motion.py lilyface-listen lilyface-speech lilyface-interrupt
"""
import sys
from pathlib import Path

from study import ART, Source, Surface, np, parts, head_name, unit
from scan import Motion
from surface import Tracer
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components


def match_sculpt(g):
    """Prove that the actual neutral head uses the sampled Blender surface."""
    from study import PIVOT
    folder = Path(__file__).resolve().parent/'vaidehi'
    sys.path.insert(0, str(folder))
    from portrait import rig, lower_face
    with np.load(folder/'head.npz') as grid:
        p = grid['p'].astype(float)
        expected = (rig(p)+lower_face(p, grid['q'], grid['theta']))*.001
    assert len(expected) == 18999
    gap = np.linalg.norm(g.p[:len(expected)]-expected, axis=1)
    assert gap.max() < 1.e-7, 'Head differs from the fitted Blender sample'
    # The seam is a common boundary. Both skins carry the same 22
    # positions, including a UV cut with a duplicate at the nape.
    from vaidehi_ears import _POST
    for outfit in ('videha', 'bride'):
        body = Source(ART/f'promise-{outfit}.glb')
        skin = Surface.read(body, dict(parts(body))['Skin'])
        # At the UV cut both normals must match the corresponding side.
        lookup = cKDTree(np.column_stack((g.p, g.n)))
        d, _ = lookup.query(np.column_stack((skin.p-PIVOT, skin.n)))
        joined = (d < .00001) & (skin.p[:, 1] < 1.622)
        assert joined.sum() == 23
        assert len(np.unique(np.round(skin.p[joined], 5), axis=0)) == 22
        metal = Surface.read(body, dict(parts(body))['Jewellery'])
        for post in _POST.values():
            distance = np.linalg.norm((metal.p-PIVOT)*1000.-post, axis=1)
            assert np.sum(distance < 6.) > 10, 'Earring moved away from its lobe'
    print('Matched',len(expected),'Blender samples and both costumes', flush=True)


def skin_surface(g):
    """The sculpt is the largest connected surface, separate from the props."""
    edges = (g.tri.ravel(), np.roll(g.tri, 1, axis=1).ravel())
    graph = coo_matrix((np.ones(g.tri.size), edges), shape=(len(g.p), )*2)
    _, component = connected_components(graph, directed=False)
    face = component == np.argmax(np.bincount(component))
    assert face.sum() > .5*len(g.p)
    return g.tri[face[g.tri[:, 0]]]


def check_folds(g, dp, dn, mix):
    """Check the sign of each moving triangle with its animated normal.

    Express the two edges and the mean normal as a change from the rest
    frame. Strict diagonal dominance of its symmetric part with positive
    diagonal guarantees a positive determinant. Only use that bound to
    skip safe cases. Test all remaining poses by direct determinant.
    """
    assert mix.min() >= 0.
    largest = mix.max(0)
    for start in range(0, len(g.tri), 1024):
        faces = g.tri[start:start+1024]
        a, b, c = faces.T
        rest = np.stack((g.p[b]-g.p[a], g.p[c]-g.p[a], g.n[faces].mean(1)), axis=2)
        assert np.all(np.linalg.det(rest) > 0), 'Reversed rest triangle'
        change = np.stack((dp[:, b]-dp[:, a], dp[:, c]-dp[:, a], dn[:, faces].mean(2)), axis=3)
        delta = change @ np.linalg.inv(rest.astype(float))
        sym = .5*(delta+delta.swapaxes(2, 3))
        diag = np.diagonal(sym, axis1=2, axis2=3)
        contraction = np.maximum(0., (abs(sym).sum(3)-abs(diag)-diag).max(2))
        maybe = np.flatnonzero(largest @ contraction >= .999)
        for k in range(0, len(maybe), 64):
            ids = maybe[k:k+64]
            frame, column = np.where(mix @ contraction[:, ids] >= .999)
            if not len(frame):
                continue
            for j in range(0, len(frame), 4096):
                chunk = slice(j, j+4096)
                transform = np.einsum('ij,jikl->ikl', mix[frame[chunk]],
                                       delta[:, ids[column[chunk]]])
                determinant = np.linalg.det(np.eye(3)+transform)
                if determinant.min() > 0.:
                    continue
                i = j+determinant.argmin()
                raise ValueError(f'Fold at sample {frame[i]}, triangle {start+ids[column[i]]}')
    print(len(mix), 'poses on', len(g.tri), 'triangles without folds', flush=True)


def check_eyelids(g, dp, names, mix, skin):
    """Check margin contact, then trace both moving pupils through the skin."""
    u, v = g.uv.T
    # The outer lash triangles use the same material as the upper rim.
    # The wet line on the skin has its own material coordinate.
    high = np.flatnonzero(np.isclose(u, -.24) & np.isclose(v, .66))
    low = np.flatnonzero(np.isclose(u, -.53) & np.isclose(v, .53))
    assert len(high) == len(low) and len(high) > 20
    high = high[np.argsort(g.p[high, 0])]
    low = low[np.argsort(g.p[low, 0])]
    assert np.max(abs(g.p[high, 0]-g.p[low, 0])) < .0005
    blink = mix[:, names.index('Blink')]
    shut = np.flatnonzero(blink > .92)
    opened = np.flatnonzero(blink < .05)
    assert len(shut) and len(opened)
    gap = g.p[high, 1]-g.p[low, 1]+mix @ (dp[:, high, 1]-dp[:, low, 1])
    assert gap[shut].max() < .0001, 'Gap between the closed eyelids'
    assert gap[opened].min() > 0., 'Open eyelids crossed'
    centres = np.flatnonzero((abs(u-.26355) < .0005) & (abs(v-.9324) < .0005))
    assert len(centres) == 2
    rings = []
    for i in centres:
        ring = np.unique(g.tri[(g.tri == i).any(1)])
        rings.append(np.r_[i, ring[ring != i]])
    assert all(len(r) == 19 for r in rings)
    x, y, z = g.p.T
    socket = (abs(x) > .020) & (abs(x) < .043) & (y > .081) & (y < .103) & (z > .070)
    lid = skin[socket[skin].any(1)]
    sample = np.unique(np.r_[opened[::45], opened[-1]])
    keep, ids = np.unique(lid, return_inverse=True)
    ids = ids.reshape(lid.shape)
    direction = np.broadcast_to([0., 0., 1.], (2*19, 3))
    for i in np.r_[shut, sample]:
        w = mix[i]
        points = g.p[keep] + np.einsum('k,kij->ij', w, dp[:, keep])
        globe = g.p[rings]+np.einsum('k,kijm->ijm', w, dp[:, rings])
        rays = (.77*globe[:, 0:1]+.23*globe).reshape(-1, 3)
        hit = Tracer(points[ids]).first(rays, direction, .04)
        blocked = (hit < .04).reshape(2, -1)
        if blink[i] > .92 and not blocked.all():
            raise ValueError(f'Pupil exposed during blink at sample {i}')
        if blink[i] < .05 and blocked.all(1).any():
            raise ValueError(f'Hidden pupil at sample {i}')
    print('Checked pupil visibility in both eyes for', len(shut), 'closed and',
          len(sample), 'open poses', flush=True)


def check_lips(g, dp, names, mix, skin):
    """Identify the two lining rows attached to the sculpted lip edges."""
    lining = np.flatnonzero(np.isclose(g.uv[:, 0], -2.))
    distance, _ = cKDTree(g.p[np.unique(skin)]).query(g.p[lining])
    upper, lower = np.split(lining[distance < 1.e-7], 2)
    assert len(upper) > 20 and np.max(abs(g.p[upper, 0]-g.p[lower, 0])) < .0005
    # Check that both returns meet the back wall and side caps at rest
    # and throughout every channel. Independent normals need duplicate
    # vertices, but their positions must follow the same lip landmarks.
    front_top, back_top, front_base, back_base = np.split(lining, 4)
    assert np.array_equal(upper, front_top) and np.array_equal(lower, front_base)
    rear = np.flatnonzero(np.isclose(g.uv[:, 0], -2.1))
    attach = np.r_[back_base, back_top, lower[0], back_base[0], back_top[0],
                   lower[-1], back_top[-1], back_base[-1]]
    assert np.array_equal(g.p[rear], g.p[attach]), 'Detached oral lining'
    assert np.array_equal(dp[:, rear], dp[:, attach]), 'Oral lining slips during speech'
    tips = np.array([0, -1])
    assert np.allclose(g.p[upper[tips]], g.p[lower[tips]], atol=1.e-6)
    assert np.max(abs(dp[:, upper[tips]]-dp[:, lower[tips]])) < 1.e-6
    rest = g.p[upper, 1]-g.p[lower, 1]
    motion = dp[:, upper, 1]-dp[:, lower, 1]
    assert (rest+motion[names.index('Mouth10')]).max() > .012, 'Missing open vowel'
    gap = rest + mix @ motion
    assert gap.min() >= -.00005, 'Crossed lips'
    print('Maximum lip opening (mm)', round(gap.max()*1000., 3), flush=True)


def check_hoop(g, dp, dn, mix, skin, names):
    """Trace the entire hoop as it follows the animated pierced ala."""
    gold = np.flatnonzero(np.isclose(g.uv[:, 0], -.735))
    assert len(gold) == 144+40*8
    pin, wire = gold[:144], gold[144:]
    tube = g.p[wire].reshape(40, 8, 3)
    centres = tube.mean(1)
    hub = centres.mean(0)
    seat = g.p[pin].mean(0)
    assert np.allclose(np.linalg.norm(centres-hub, axis=1), .00375, atol=1.e-6)
    assert np.allclose(np.linalg.norm(tube-centres[:, None], axis=2), .00025, atol=1.e-6)
    assert np.linalg.norm(centres-seat, axis=1).min() < 1.e-6
    assert np.allclose(dp[:, gold], dp[:, pin[:1]], atol=1.e-8), 'Hoop slips from pin'
    assert not np.any(dn[:, gold]), 'Metal normals stretch in a key'
    axis = unit(centres[0]-hub)
    free = np.repeat((centres-seat) @ axis >= -1.e-6, 8)
    assert free.any() and not free.all()
    # In the moving hoop frame the rays are fixed. Exclude triangles that
    # cannot touch any ray, accounting for all captured movement bounds.
    relative = dp-dp[:, pin[:1]]
    across = unit(np.cross([0., 1., 0.], axis))
    axes = np.stack((across, unit(np.cross(axis, across))), axis=1)
    lateral = g.p @ axes
    # The fourteen speech keys share a single envelope. Bound the total
    # movement in each direction by its largest contribution per group.
    motion = relative @ axes
    speech = [i for i, name in enumerate(names) if name.startswith('Mouth')]
    groups = [speech] + [[i] for i in range(len(dp)) if i not in speech]
    margin = sum(abs(motion[k]).max(0)*mix[:, k].sum(1).max() for k in groups)
    lo = lateral[wire].min(0)-1.e-6
    hi = lateral[wire].max(0)+1.e-6
    keep = ((lateral+margin)[skin].max(1) >= lo).all(1) & ((lateral-margin)[skin].min(1) <= hi).all(1)
    region = skin[keep]
    vertices, faces = np.unique(region, return_inverse=True)
    faces = faces.reshape(region.shape)
    local = relative[:, vertices].reshape(len(dp), -1)
    smallest = np.inf
    least_seated = -np.inf
    # Pack independent poses along X, well outside the ray length.
    for k in range(0, len(mix), 96):
        batch = mix[k:k+96]
        shift = np.zeros((len(batch), 1, 3), dtype='f')
        shift[:, 0, 0] = (np.arange(len(batch))-len(batch)//2)*.25
        pose = g.p[vertices]+(batch @ local).reshape(len(batch), -1, 3)+shift
        origins = g.p[wire]+.025*axis+shift
        tracer = Tracer(pose[:, faces].reshape(-1, 3, 3))
        origins = origins.reshape(-1, 3)
        depth = tracer.first(origins, np.broadcast_to(-axis, origins.shape), .055)
        if not np.isfinite(depth).all() or (depth >= .055).any():
            raise ValueError(f'Hoop ray missed the skin in batch at sample {k}')
        distance = depth.reshape(len(batch), -1)-.025
        smallest = min(smallest, distance[:, free].min())
        least_seated = max(least_seated, distance[:, ~free].min(1).max())
    print(len(mix)*len(wire), 'rays, minimum outer clearance and piercing depth (mm)',
          round(smallest*1000., 3), round(-least_seated*1000., 3), flush=True)
    if smallest < 0. or least_seated >= 0.:
        raise ValueError('Nose ring cuts the skin or is not attached')


def evaluate(labels):
    src = Source(ART/head_name('sita'))
    prim = next(parts(src))[1]
    g = Surface.read(src, prim)
    names = src.doc['meshes'][0]['extras']['targetNames']
    assert len(names) == 28 and src.doc['asset']['extras']['vaidehi']
    dp, dn = [np.stack([src.array(a[k]) for a in prim['targets']]) for k in ('POSITION', 'NORMAL')]
    assert np.isfinite(dp).all() and np.isfinite(dn).all()
    weights = []
    for label in labels:
        motion = Motion(label)
        order = [motion.header['channels'].index(name) for name in names]
        w = np.array([sample[-1] for sample in motion.samples], dtype='f')[:, order]
        assert np.isfinite(w).all() and w[:, names.index('Blink')].max() > .92
        weights.append(w)
    mix = np.vstack(weights)
    match_sculpt(g)
    skin = skin_surface(g)
    check_eyelids(g, dp, names, mix, skin)
    check_lips(g, dp, names, mix, skin)
    check_folds(g, dp, dn, mix)
    check_hoop(g, dp, dn, mix, skin, names)


if __name__ == '__main__':
    if not sys.argv[1:]:
        raise SystemExit('Provide one or more capture labels')
    evaluate(sys.argv[1:])
