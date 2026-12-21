"""Fit Sita's two silk sleeves over the performed arm sweeps.

The compact pose table records the existing sari.gd cuff helpers in
upper-chest coordinates. Per row, the first three numbers are Travel
in 0.01 mm and the last three are the Roll rotation vector in 0.1 mrad.
The centre of that rotation is PINS from the same rig. Each sleeve
gets separate coefficients. The runtime uses its ordinary skin.

The rows are farthest-point samples of the two helpers relative to
spine_03. In the distance metric, 100 mm of travel is one radian.
Court, procession, dialogue and travelling poses cover both arms.
The separate forest reaction takes extend the right-arm sweep.
"""
import json
from pathlib import Path

from scipy.optimize import minimize
from scipy.spatial.transform import Rotation

from study import dot, np, reader, unit
from scan import Skinned

PINS = {'Left': [208.6362, 1376.5791, 29.7637],
        'Right': [-189.7663, 1400.0604, 52.4943]}


def transforms(side):
    path = Path(__file__).with_name('sita_cuffs.json')
    sampled = np.asarray(json.loads(path.read_text())[side], 'f') / 10000.
    rotation = Rotation.from_rotvec(sampled[:, 3:]).as_matrix()
    change = (rotation - np.eye(3)).astype('f')
    centre = (-change @ PINS[side]).astype('f')
    return 100*sampled[:, :3], change, centre


def area(p, n, faces, weights, poses):
    """Projected, scale-free area. Negative values indicate a reversal."""
    shift, turn, centre = poses
    advance = weights[:, 1] + weights[:, 2]
    roll = weights[:, 2][None, :, None]
    rotate = turn.transpose(0, 2, 1)
    q = p[None] + advance[None, :, None]*shift[:, None]
    q = q + roll*(p @ rotate + centre[:, None])
    normals = unit(n[None] + roll*(n @ rotate))
    a, b, c = faces.T
    axis = unit(normals[:, a]+normals[:, b]+normals[:, c])
    u, v = q[:, b]-q[:, a], q[:, c]-q[:, a]
    return np.sqrt(3.)*dot(np.cross(u, v), axis)/np.maximum(
        .00001, dot(u, u)+dot(v, v)-dot(u, v))


def solve(p, n, faces, old, side):
    # Weld the repeated longitude of the UV chart, including the armhole
    # and cuff rings. Interior rows respond to the two existing helpers.
    width = len(p)//20
    chart = np.arange(len(p)).reshape(20, width)
    chart[:, -1] = chart[:, 0]
    ids, inv = np.unique(chart.ravel(), return_inverse=True)
    origin = np.stack([1-old[ids, 0], old[ids, 2]], axis=1).astype(float)
    a, b, c = faces.T
    edges = np.stack([np.r_[a, b, c], np.r_[b, c, a]], axis=1)
    i, j = np.unique(np.sort(inv[edges], axis=1), axis=0).T
    fixed = (ids < width) | (ids >= len(p)-width)
    low = np.maximum(0., origin-.118)
    high = np.minimum(1., origin+.118)
    low[fixed] = high[fixed] = origin[fixed]
    bounds = list(zip(low.flat, high.flat))
    poses = transforms(side)
    shift, turn, centre = poses
    active = np.zeros((len(shift), len(faces)), dtype=bool)

    def weights(w):
        advance, roll = w[inv].T
        return np.stack([1-advance, advance-roll, roll], axis=1).astype('f')

    current = origin.copy()
    for step in range(13):
        score = np.vstack([area(p, n, faces, weights(current),
                                tuple(v[i:i+32] for v in poses))
                           for i in range(0, len(shift), 32)])
        if score.min() > .006 or step == 12:
            break
        # Retain prior critical poses as new ones become limiting.
        target = np.minimum(.052, np.maximum(.024, .5*score.max(0)))
        active[score.argmin(0), np.arange(len(faces))] |= score.min(0) < target+.028
        frame, triangle = np.nonzero(active)
        corners = faces[triangle]
        local = inv[corners]
        point = p[corners].astype(float)
        normal = n[corners].astype(float)
        travel = shift[frame, None].astype(float)
        rotation = turn[frame].transpose(0, 2, 1)
        spin = point @ rotation + centre[frame, None]
        lift = normal @ rotation
        limit = target[triangle]
        scale = 84.*(1.12**step)

        def objective(x):
            w = x.reshape(-1, 2)
            delta = w-origin
            advance, roll = w[local].transpose(2, 0, 1)
            q = point+travel*advance[:, :, None]+spin*roll[:, :, None]
            m = normal+lift*roll[:, :, None]
            length = np.linalg.norm(m, axis=-1)
            m /= length[:, :, None]
            facing = m.sum(1)
            depth = np.linalg.norm(facing, axis=-1)
            axis = facing/depth[:, None]
            u, v = q[:, 1]-q[:, 0], q[:, 2]-q[:, 0]
            cross = np.cross(u, v)
            den = dot(u, u)+dot(v, v)-dot(u, v)+.36
            gain = np.sqrt(3.)/den
            quality = gain*dot(cross, axis)
            error = np.minimum(0., quality-limit)
            cost = .5*scale*dot(error, error)
            grad = scale*error
            # Pull both the area and the turning normal back through the
            # two helper transforms to obtain derivatives of the weights.
            du = (grad*gain)[:, None]*np.cross(v, axis)-(grad*quality/den)[:, None]*(2*u-v)
            dv = (grad*gain)[:, None]*np.cross(axis, u)-(grad*quality/den)[:, None]*(2*v-u)
            jac = np.stack([-du-dv, du, dv], axis=1)
            dn = (grad*gain/depth)[:, None]*(cross-axis*dot(cross, axis)[:, None])
            da = dot(jac, travel)
            db = dot(jac, spin)+(dot(dn[:, None], lift)-dot(lift, m)*dot(dn[:, None], m))/length
            g = np.stack([np.bincount(local.ravel(), k.ravel(), minlength=len(ids))
                          for k in [da, db]], axis=1)
            # Deviation from the existing fit, then its variation over a
            # connected edge. Roll cannot contribute more than advance.
            cost += 2.*np.sum(delta**2)
            g += 4.*delta
            diff = delta[i]-delta[j]
            cost += 10.5*np.sum(diff**2)
            for k in range(2):
                g[:, k] += 21.*(np.bincount(i, diff[:, k], minlength=len(ids))
                                -np.bincount(j, diff[:, k], minlength=len(ids)))
            excess = np.maximum(0., w[:, 1]-w[:, 0])
            cost += 35000.*np.sum(excess**2)
            g[:, 0] -= 70000.*excess
            g[:, 1] += 70000.*excess
            return cost, g.ravel()

        result = minimize(objective, current.ravel(), jac=True, bounds=bounds,
                          method='L-BFGS-B', options={'maxiter': 160, 'ftol': 1.e-9,
                                                       'maxcor': 20})
        current = result.x.reshape(-1, 2)
        current[:, 1] = np.minimum(current[:, 1], current[:, 0])

    if not np.isfinite(score).all() or np.any(score < 0.):
        raise ValueError('Unstable sleeve fit on '+side)
    return weights(current)


def fit(out, sleeves, cache):
    garment = Skinned(reader(out), 'Choli')
    p, n, tri = garment.mesh.p, garment.mesh.n, garment.mesh.tri
    for side, sign in [('Left', 1.), ('Right', -1.)]:
        ids = np.flatnonzero(sleeves & (p[:, 0]*sign > 0.))
        assert np.all(np.diff(ids) == 1) and len(ids) % 20 == 0
        bones = ['spine_03', 'Cuff'+side+'Travel', 'Cuff'+side+'Roll']
        links = np.array([garment.names.index(k) for k in bones])
        old = np.stack([np.sum(garment.weights[ids]*(garment.joints[ids] == b), axis=1)
                        for b in links], axis=1)
        assert np.max(np.abs(old.sum(1)-1.)) < .0001
        at = (tri.min(1) >= ids[0]) & (tri.max(1) <= ids[-1])
        shape = (1000.*p[ids], n[ids], tri[at]-ids[0], old)
        if side not in cache:
            cache[side] = shape, solve(*shape, side)
        original, weights = cache[side]
        assert all(np.array_equal(a, b) for a, b in zip(shape, original))
        width = len(ids)//20
        interior = slice(width, -width)
        chosen = ids[interior]
        garment.joints[chosen] = np.r_[links, 0]
        garment.weights[chosen, :3] = weights[interior]
        garment.weights[chosen, 3] = 0.

    return garment.joints, garment.weights
