"""Measure Tara's covered shoulders, hands, and planted stance in the exported GLB."""

import argparse
import numpy as np
from deformation import models, pose, skin
from clipcheck import table
from posecheck import Body, angle
from tara_hand import stem, contact
from vanara_mala import closest


def fingers(body, matrix, mesh, faces, keys):
    """Measure the spiral cord in its own moving frame and the thumb against the nails."""
    wrist = body.names.index('hand_r')
    frame = matrix[wrist] @ body.bind[wrist] @ stem(body.model)
    q = (mesh - frame[:, 3]) @ frame[:, :3]
    gaps, thumb = [], []
    for sign, side in ((-1, 'r'), (1, 'l')):
        nails = []
        for digit in ('index', 'middle', 'ring', 'pinky'):
            ids = [body.names.index(digit + '_0' + i + '_' + side) for i in ('1', '2', '3')]
            p = q[np.isin(keys, ids)]
            gaps.append(contact(p, sign)[0].min() * 1000.)
            if digit in ('index', 'middle'):
                nails.extend(ids[1:])
        part = q[keys == body.names.index('thumb_03_' + side)]
        surface = q[faces[np.isin(keys, nails)[faces].all(1)]]
        thumb.append(np.linalg.norm(part - closest(surface, part), axis=1).min() * 1000.)
    return gaps, thumb


def crossing(tri, other):
    """Indices of triangles meeting the other surface away from parallel tangencies."""
    def strikes(a, b):
        def dot(x, y):
            return np.sum(x*y, axis=1)
        p, q, r = b.transpose(1, 0, 2)
        ab, ac = q-p, r-p
        n = np.cross(ab, ac)
        hits = np.zeros(len(a), bool)
        for u, v in ((0, 1), (1, 2), (2, 0)):
            ray = a[:, v] - a[:, u]
            den = dot(n, ray)
            mask = abs(den) > 1.e-13
            inv = np.where(mask, den, 1.)
            t = dot(n, p - a[:, u]) / inv
            origin = a[:, u] - p
            beta = dot(np.cross(origin, ac), ray) / inv
            gamma = dot(np.cross(ab, origin), ray) / inv
            hits |= mask & (t >= .0) & (t <= 1.) & (beta >= .0) & (gamma >= .0) & (beta + gamma <= 1.)
        return hits
    # Reject disjoint boxes before testing edges against opposing triangles.
    low, high = other.min(1), other.max(1)
    visible = (tri.max(1) >= low.min(0)).all(1) & (tri.min(1) <= high.max(0)).all(1)
    ids = np.flatnonzero(visible)
    a, b, c = tri[ids].min(1).T
    x, y, z = tri[ids].max(1).T
    ii, j = np.where((x[:, None] >= low[:, 0]) & (a[:, None] <= high[:, 0]))
    keep = (y[ii] >= low[j, 1]) & (b[ii] <= high[j, 1]) & (z[ii] >= low[j, 2]) & (c[ii] <= high[j, 2])
    i, j = ids[ii[keep]], j[keep]
    pairs = strikes(tri[i], other[j]) | strikes(other[j], tri[i])
    return np.unique(i[pairs])


def girdle(samples):
    """Test both rims, cord, pearls and stones against the three inner layers."""
    m = Body(models / 'Tara.glb').model
    parts = m.j['meshes'][0]['primitives']
    belt = [pr for pr in parts if pr.get('extras', {}).get('garment') == 'Woven girdle']
    if not belt:
        raise ValueError("Expected the skin-weighted waist ornament")
    panels = []
    for pr in parts[:3]:
        faces = m.arr(pr['indices']).reshape(-1, 3)
        y = m.arr(pr['attributes']['POSITION'])[faces, 1]
        panels.append((pr, faces[(y.max(1) > 1.) & (y.min(1) < 1.13)]))
    for t in np.linspace(0., 5.2, samples):
        mat = pose(m, t)
        surface = np.vstack([skin(m, pr, mat)[faces] for pr, faces in panels])
        for pr in belt:
            faces = m.arr(pr['indices']).reshape(-1, 3)
            hits = crossing(surface, skin(m, pr, mat)[faces])
            if len(hits):
                raise ValueError(f"Belt crossing at {t:.3f} s on {len(hits)} inner faces")
    print(samples, 'samples with no waist crossings')


def measure(samples):
    body = Body(models / 'Tara.glb')
    m = body.model
    root = m.j['nodes'][m.j['scenes'][0]['nodes'][0]]
    scale = np.array(root.get('scale', [1., 1., 1.]))
    origin = np.array(root.get('translation', [.0, .0, .0]))
    parts = m.j['meshes'][0]['primitives'][:4]
    data = []
    lower, clearance, cuts = {}, [], []
    for i, pr in enumerate(parts):
        a = pr['attributes']
        p, n, j, w = (m.arr(a[k]) for k in ('POSITION', 'NORMAL', 'JOINTS_0', 'WEIGHTS_0'))
        f = m.arr(pr['indices']).reshape(-1, 3)
        if i in (0, 2):
            lower[i] = f[p[f, 1].min(1) < .355]
        mid = p[f].mean(1)
        if i:
            area = (mid[:, 1] > 1.294) & (abs(mid[:, 0]) > .074)
        else:
            arms = (mid[:, 1] > 1.28) & (abs(mid[:, 0]) > .378)
            neck = (mid[:, 1] > 1.478) & (abs(mid[:, 0]) < .134)
            area = arms | neck
            keys = j[np.arange(len(w)), np.argmax(w, axis=1)]
            feet = [(p[:, 0]*d > .05) & (p[:, 1] < .108) & region
                    for d in (-1., 1.) for region in
                    (p[:, 2] < .0, (p[:, 2] > .034) & (p[:, 2] < .109), p[:, 2] > .114)]
        data.append((p, n, j, w, f[area]))
    wrist = [[body.names.index(k + '_' + s) for k in ('lowerarm', 'hand', 'middle_01')] for s in 'rl']
    spine = body.names.index('spine_03')
    angles, widths, soles, reversed_faces, first, loop = [], [], [], [], [], []
    for i, transforms in enumerate(table(m, np.linspace(.0, 5.2, samples))):
        state = (transforms @ body.bind)[:, :, 3]
        angles.append([angle(state[b] - state[a], state[c] - state[b]) for a, b, c in wrist])
        flipped = []
        for k, (p, n, j, w, area) in enumerate(data):
            weights = (transforms[j]*w[:, :, None, None]).sum(1)
            q = (weights[:, :, :3] @ p[:, :, None])[:, :, 0] + weights[:, :, 3]
            if i == 0:
                first.append(q)
            if i == samples - 1:
                loop.append(np.linalg.norm(q - first[k], axis=1).max() * 1000.)
            normals = (weights[:, :, :3] @ n[:, :, None])[:, :, 0]
            a, b, c = q[area].transpose(1, 0, 2)
            surface = np.cross(b - a, c - a)
            dot = (surface * normals[area].mean(1)).sum(1)
            flipped.append(np.count_nonzero(dot < -.01*np.linalg.norm(surface, axis=1)))
            if k == 0:
                world = ((q - origin)*scale + origin)*1000.
                soles.append([world[region, 1].min() for region in feet])
                legs = q[lower[k]]
            if k == 2:
                hem = q[lower[k]]
                cuts.append(len(crossing(legs, hem)))
                clearance.append(((hem[:, :, 1].min() - origin[1])*scale[1] + origin[1])*1000.)
            if k == 1:
                # The blouse supplies the waist and both deltoid surfaces.
                # A height cut excludes the hanging sleeves below the armholes.
                x, y, _ = ((q - transforms[spine, :, 3]) @ transforms[spine, :, :3]).T
                span = np.ptp(x[(y > 1.412) & (abs(x) < .296)])
                waist = np.ptp(x[(abs(y - 1.151) < .016) & (abs(x) < .161)])
                widths.append([span*1000., waist*1000., span/waist])
        reversed_faces.append(flipped)
    print(samples, 'samples, R then L')
    print('  peak wrist angles (degrees)', np.round(np.max(angles, 0), 3))
    print('  blouse shoulder, waist (mm) and ratio', np.round(np.min(widths, 0), 3),
          np.round(np.max(widths, 0), 3))
    print('  opposing faces, skin and three fabric layers', np.max(reversed_faces, 0))
    print('  maximum loop displacement (mm)', np.round(loop, 5))
    print('  lowest heel, ball and toes (mm)', np.round(np.min(soles, 0), 3), np.round(np.max(soles, 0), 3))
    print('  lowest hem (mm)', np.round([min(clearance), max(clearance)], 3),
          'peak lower leg and skirt intersections', max(cuts))
    faces = m.arr(body.prim['indices']).reshape(-1, 3)
    grips = []
    for t in (.0, .91, 1.34, 2.517, 3.43, 4.81):
        transforms = pose(m, t)
        grips.append(fingers(body, transforms, skin(m, body.prim, transforms), faces, keys))
    gaps, thumbs = zip(*grips)
    print('  signed finger gaps at cord (mm)', np.round(np.min(gaps, 0), 3), np.round(np.max(gaps, 0), 3))
    print('  thumb to finger (mm)', np.round(np.min(thumbs, 0), 3), np.round(np.max(thumbs, 0), 3))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--samples', type=int, default=81)
    parser.add_argument('--girdle', action='store_true', help='Also check the layers at the waist')
    args = parser.parse_args()
    if args.samples < 2:
        parser.error('At least two samples are needed to check the loop.')
    measure(args.samples)
    if args.girdle:
        girdle(args.samples)
