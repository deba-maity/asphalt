"""Shape the brothers' shoulder girdles in bind space and soften skin normals.

Run on the unmodified GLBs from 33cab61. Cloth and jewellery move with the
body. The face attachments, hairline, hands and lower body stay fixed.

Use the same Godot project as rebuild_cast.ps1. Capture the movement.gd
takes under tools/cache/cast16 with these script arguments, expanding
CACHE to that directory's absolute path.

    rama CACHE/fig-all-rama 24,30,60,90,120 road,janaka,wedding
    lakshmana CACHE/fig-lakshmana 24,30,60,90,120 road,janaka,wedding

Run python archer_finish.py ORIGINAL_DIR OUTPUT_DIR with the figure
tool dependencies installed. Copy the two GLBs to art and regenerate
the matching silhouettes with bake.ps1 -Roles @('rama','lakshmana')
-BodyOnly. The game only needs the finished GLBs and silhouettes.
"""
from pathlib import Path
import sys

from scipy.spatial import cKDTree

from study import (Source, Surface, body_name, copy_scene, dot, ellipse, gauss,
                   np, parts, reader, save, shape_quality, smooth, unit, warp)


def contour(mm, elder):
    x, y, z = mm.T
    u = abs(x)
    side = np.tanh(x/37.)
    front = smooth(z, 29., 108.)
    back = 1.-smooth(z, -68., -6.)
    # The clavicle runs almost horizontally to the acromion. Raise its
    # medial end above the sternal notch and turn the head of the deltoid
    # out of the chest wall before it descends to the biceps.
    trap = ellipse(u, y, 126., 1513., 74., 71.)
    clavicle = gauss((y-1492.+.079*u)/16.)*gauss((u-109.)/82.)
    shoulder = ellipse(u, y, 224., 1467., 60., 66.)
    fold = ellipse(u, y, 194., 1412., 38., 51.)
    deltoid = gauss((u-245.+.44*(y-1450.))/36.)*gauss((y-1440.)/57.)
    chest = ellipse(u, y, 93., 1443., 78., 66.)
    origin = gauss((u-25.)/66.)*gauss((y-1375.)/61.)
    # Give the brothers distinct slopes from the neck to the shoulder.
    dx = (4.8 if elder else 2.6)*shoulder + 3.8*trap - 1.9*fold
    dy = (8.9 if elder else 6.1)*trap - 3.7*shoulder + 3.4*fold
    dz = front*(8.3*chest - 7.5*origin + 10.6*fold - 5.7*shoulder +
                4.1*deltoid + 3.3*clavicle + 2.3*trap)
    dz -= back*(4.2*trap+3.4*fold+3.1*shoulder)
    # Tangent at both ends is zero. Leave the collar seam and belt exact.
    extent = smooth(y, 1234., 1336.)*(1.-smooth(y, 1517., 1581.))
    extent *= 1.-smooth(u, 287., 345.)
    # The quiver hangs behind the shoulder on a rigid backboard.
    extent *= smooth(z, -99., -50.)
    return mm + np.stack((side*dx, dy, dz), 1)*extent[:, None]


def blend_skin(p, n):
    # Include duplicated UV boundary vertices. Keep the facing test tight
    # to avoid averaging the arm with the opposite side of the armpit.
    mm = p*1000.
    x, y, z = mm.T
    w = smooth(y, 1230., 1340.)*(1.-smooth(y, 1550., 1591.))
    w *= 1.-smooth(abs(x), 278., 368.)
    out = n.copy()
    ii = np.flatnonzero(w>.0)
    weights = cKDTree(mm[ii]).sparse_distance_matrix(cKDTree(mm), 32., output_type='coo_matrix')
    i, j = ii[weights.row], weights.col
    a = gauss(weights.data/19.)*smooth(dot(n[i], n[j]), .28, .906)
    aggregate = np.zeros_like(out)
    np.add.at(aggregate, i, a[:, None]*n[j])
    amount = .68*w[ii, None]
    out[ii] = unit(n[ii]*(1.-amount)+unit(aggregate[ii])*amount)
    return out


def guard(body, pos, normal, take):
    """Keep the original bend at places that double back during a draw.

    Evaluate the actual clips on a spread of arm rotations. A protection
    radius in bind space feathers the same edit across skin, cloth and
    trim, including the duplicated vertices of texture seams.
    """
    from scan import Motion
    from limbs import sample, quality
    motion = Motion(take)
    seq = sample(motion, 112)
    mesh = body.mesh
    touched = (np.linalg.norm(pos-mesh.p, axis=1)>1.e-7)
    tri = mesh.tri[touched[mesh.tri].any(1)]
    ids, faces = np.unique(tri, return_inverse=True)
    faces = faces.reshape(-1, 3)
    start, n = body.pose(motion, seq, ids)
    source, original_normals = mesh.p, mesh.n
    mesh.p, mesh.n = pos.astype('f'), normal.astype('f')
    end, m = body.pose(motion, seq, ids)
    mesh.p, mesh.n = source, original_normals
    before = quality(start, n, faces)

    def oriented(p):
        a, b, c = (p[:, i] for i in faces.T)
        return unit(np.cross(b-a, c-a))

    old = oriented(start)
    locked = np.zeros(len(pos), dtype=bool)
    tree = None
    for _ in range(14):
        if tree is None:
            p, q = end, m
        else:
            influence = freedom(source[ids], tree).astype('f')
            p = start + (end-start)*influence
            q = unit(n + (m-n)*influence)
        now = quality(p, q, faces)
        weak = ((before > 1.e-5) & (now < np.minimum(.025, before*.36)))
        weak |= dot(old, oriented(p)) < .69
        bad = weak.any(0)
        if not bad.any():
            break
        locked[tri[bad]] = True
        tree = cKDTree(source[locked])
    else:
        raise ValueError('Fold near a moving shoulder')
    print(take, len(seq), 'poses,', locked.sum(), 'protected points')
    return tree


def freedom(p, tree):
    if tree is None:
        return 1.
    distance, _ = tree.query(p)
    return smooth(distance, .006, .046)[:, None]


def fit(source, dest, role):
    name = body_name(role)
    base = Source(source/name)
    from scan import Skinned
    skin = Skinned(base, 'Skin')
    p, n = warp(lambda mm: contour(mm, role=='rama'), skin.mesh.p, skin.mesh.n)
    tree = guard(skin, p, blend_skin(p, n),
                 'fig-all-rama' if role == 'rama' else 'fig-lakshmana')
    out = copy_scene(base)
    for label, part in parts(reader(out)):
        geo = Surface.read(base, part)
        p, n = warp(lambda mm: contour(mm, role=='rama'), geo.p, geo.n)
        if np.max(abs(geo.p-p))<1.e-7:
            continue
        if label == 'Skin':
            n = blend_skin(p, n)
        a = freedom(geo.p, tree)
        p = geo.p + (p-geo.p)*a
        n = unit(geo.n + (n-geo.n)*a)
        before = shape_quality(geo.p, geo.n, geo.tri)
        after = shape_quality(p, n, geo.tri)
        new = (before>0.) & (after<0.)
        if new.any():
            raise ValueError((role, label, 'reversals', new.sum(), after[new].min()))
        part['attributes']['POSITION'] = out.array(p)
        part['attributes']['NORMAL'] = out.array(n)
    save(out, dest/name)


if __name__ == '__main__':
    src, output = map(Path, sys.argv[1:])
    if src.resolve() == output.resolve():
        raise ValueError('Use a separate output directory')
    output.mkdir(exist_ok=True, parents=True)
    for actor in ['rama', 'lakshmana']:
        fit(src, output, actor)
