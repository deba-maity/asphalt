"""Refit the cast in bind space, in millimetres, before skinning or LOD reduction.

Work from the last published figures to avoid accumulating deformations on
a second bake. Each garment shares a continuous field with the body below it.
This tool runs offline. No additional skinning pass is needed by the game.
"""
import argparse
from functools import partial
import subprocess

from study import (ART, ROOT, WORK, Source, Surface, np, body_name, copy_scene,
                   gauss, parts, reader, save, shape_quality, smooth, warp)

BASE = '0ebe9ff5bb2e0f362b19b61148191e84d3cd8421'
ROLES = ('rama', 'lakshmana', 'videha', 'bride', 'ketu', 'malini',
         'janaka', 'dasharatha', 'vishvamitra')
# Back allowance, leg fullness, upper torso, shoulder slope, calf.
MEASURE = {
    'rama':        (1., 1., 1., 1., 1.),
    'lakshmana':   (.95, .88, .86, .88, .94),
    'ketu':        (.75, .59, .72, .93, .94),
    'janaka':      (.68, .51, .61, .74, .83),
    'dasharatha':  (.66, .54, .59, .72, .87),
    'vishvamitra': (.71, .48, .54, .56, .76),
}


def dhoti(p, role):
    x, y, z = p.T
    u = np.abs(x)
    sign = np.tanh(x / 22.)
    rear, ease, power, slope, calf = MEASURE[role]
    # The animated pelvis angles the belt backwards. Remove the shelf at
    # the lower edge and graduate into the back of the thighs. The upper
    # end of the quiver and the high shoulder sling retain their anchors.
    fall = smooth(y, 354., 593.) * (1. - smooth(y, 782., 1120.))
    waist = gauss((y - 967.) / 91.)
    back = smooth(-z, -30., 154.)
    front = smooth(z, 10., 155.)
    mid = smooth(y, 355., 566.) * (1. - smooth(y, 825., 1160.))
    dz = rear * (12. * mid + back * (44. * fall + 32. * waist))
    dz += rear * (17. * gauss((y - 657.) / 179.) - 9. * gauss((y - 875.) / 78.)) * back
    dz -= (21. * fall + 6. * waist) * front * ease
    # Reduce the low balloon of fabric around the knee. Retain the gap
    # between the legs, the centre pleat and room for a bent knee.
    outside = smooth(u, 80., 324.)
    hem = smooth(y, 326., 519.) * (1. - smooth(y, 652., 991.))
    draw = (19. * mid + 48. * hem + 9. * waist) * ease
    dx = -sign * outside * draw
    dx -= sign * smooth(u, 105., 237.) * (11. * waist + 7. * fall) * rear
    dy = (3. * fall + 6. * waist) * back * rear
    # Support the ankle and calf without moving the planted sole or the
    # outside of the cuff. Neither leg crosses the centre in this region.
    lower = gauss((y - 283.) / 93.) * (1. - smooth(y, 303., 384.))
    dx += np.tanh((u - 146.) / 43.) * sign * calf * 4.2 * lower
    dz += np.tanh((z + 10.) / 56.) * 5.1 * calf * lower
    # Smooth the slope between sternum, collarbone and sash. The rib wall
    # continues into the arm pit instead of ending at a narrow crease.
    trunk = 1. - smooth(u, 142., 240.)
    chest = gauss((y - 1481.) / 48.) * trunk
    belly = gauss((y - 1183.) / 161.) * trunk
    chest_face = smooth(z, 19., 124.)
    dz += power * chest_face * (4.9 * belly - 10.4 * chest)
    dz -= 6.1 * chest * smooth(z, 116., 171.)
    dz += 3.1 * gauss((y - 1379.) / 82.) * chest_face * trunk
    dz += power * 3.4 * belly
    dx += sign * smooth(u, 60., 164.) * trunk * (
        5.8 * gauss((y - 1169.) / 130.) + 6.4 * gauss((y - 1338.) / 81.))
    # Sculpt a round transition into the deltoid and carry some mass
    # down the arm. Preserve the original radius at the elbow crease.
    arm = smooth(y, 1220., 1358.)
    shoulder = gauss((u - 205.) / 83.) * arm
    cap = gauss((u - 292.) / 61.) * arm
    elbow = gauss((u - 475.) / 68.) * arm
    dy += slope * (6.1 * shoulder - 4.6 * cap) * smooth(y, 1400., 1520.)
    dy += 7.5 * slope * gauss((u - 126.) / 58.) * gauss((y - 1531.) / 58.)
    dy -= 6. * shoulder * smooth(1420. - y, 5., 74.)
    dz -= 4.1 * cap * np.tanh((z + 10.) / 70.)
    dz += 4.4 * shoulder * np.tanh(z / 85.) * slope
    dy += 4.1 * elbow * np.tanh((y - 1444.) / 44.)
    dz += 3.9 * elbow * np.tanh((z + 15.) / 54.)
    # Exclude face, hair and all hand and finger contact surfaces.
    keep = (1. - smooth(y, 1545., 1594.)) * (1. - smooth(u, 630., 706.))
    keep *= smooth(y, 92., 184.)
    return p + np.stack((dx, dy, dz), 1) * keep[:, None]

def sari(p, role):
    x, y, z = p.T
    u = np.abs(x)
    back = smooth(-z, -38., 185.)
    front = smooth(z, 26., 164.)
    support = 1. if role != 'malini' else .83
    # Lift the fall of the silk from the small of the back. The train
    # opens gradually below the knee, with enough room around the toes.
    skirt = smooth(y, 69., 619.) * (1. - smooth(y, 814., 1117.))
    waist = gauss((y - 962.) / 110.)
    knee = gauss((y - 644.) / 198.)
    dz = support * ((42. * skirt + 29. * waist + 24. * knee) * back
                    + skirt * 7. + 4. * waist - 28. * skirt * front)
    dx = -x * support * (.108 * skirt + .091 * waist + .019 * knee)
    dy = back * waist * 5.3
    dz -= 11. * support * back * gauss((y - 922.) / 55.)
    # A firmer middle and less abrupt projection under the pallu.
    torso = 1. - smooth(u, 126., 197.)
    ribs = gauss((y - 1212.) / 103.) * torso
    bust = gauss((y - 1363.) / 69.) * torso
    dz += (1.8 * ribs - 4.3 * bust) * smooth(z, 29., 133.)
    dx += x * .012 * ribs
    # Keep the sleeve tight to the rounded shoulder. Avoid changing the
    # falling braid, the hair ornaments and the handoff at the wedding.
    shoulder = gauss((u - 224.) / 74.) * smooth(y, 1282., 1410.)
    elbow = gauss((u - 490.) / 96.) * smooth(y, 1290., 1391.)
    dy += shoulder * (1.1 - 2.3 * np.tanh((y - 1441.) / 84.))
    dz += 2.6 * shoulder * np.tanh((z + 10.) / 53.)
    dy += 2.9 * elbow * np.tanh((y - 1446.) / 37.)
    dz += 3. * elbow * np.tanh((z + 8.) / 50.)
    keep = smooth(y, 73., 252.) * (1. - smooth(y, 1500., 1570.))
    keep *= 1. - smooth(u, 596., 682.)
    # Leave the fitted crossing of the blouse and pallu unchanged.
    keep *= 1. - smooth(y, 1072., 1175.) * (1. - smooth(u, 239., 381.))
    return p + np.stack((dx, dy, dz), 1) * keep[:, None]


def field(mm, role):
    if role in ('videha', 'bride', 'sita', 'malini'):
        return sari(mm, role)
    return dhoti(mm, role)


def source_path(role):
    path = WORK / 'cast19' / BASE / body_name(role)
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        source = BASE + ':ramayana/mithila/space/art/' + path.name
        data = subprocess.check_output(['git', 'show', source], cwd=ROOT,
                                       creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        path.write_bytes(data)
    return path


def retain_seams(g, p, n, corrected, normals):
    """Keep a positive projected area on narrow, stitched triangles.

    Corrections use the *current* corners (including previous passes at a
    shared corner). Move coincident UV copies by exactly the same amount.
    """
    valid = g.tri[shape_quality(p, n, g.tri) > 0.]
    base = corrected.copy()
    for _ in range(64):
        bad = valid[shape_quality(corrected.astype('f'), normals.astype('f'), valid) <= 0.]
        if not len(bad):
            if np.max(np.linalg.norm(corrected - base, axis=1)) > .006:
                raise ValueError('Seam correction too large')
            return
        for face in bad:
            a, b, c = corrected[face]
            axis = normals[face].sum(0)
            axis /= max(np.linalg.norm(axis), 1.e-9)
            area = np.dot(np.cross(b - a, c - a), axis)
            if area > 1.e-10:
                continue
            gradient = np.cross(np.stack([b-c, c-a, a-b]), axis)
            epsilon = max(1.e-11, 7.e-7 * np.linalg.norm(gradient))
            delta = (epsilon - 1.17 * area) * gradient / max(1.e-13, np.sum(gradient**2))
            for j, move in zip(face, delta):
                corrected[(p == p[j]).all(1)] += move
    raise ValueError(('Unresolved seam', bad[0]))


def build(role, target):
    src = Source(source_path(role))
    out = copy_scene(src)
    for label, pr in parts(reader(out)):
        if label in ('Hair', 'SweptHair', 'Diadem', 'Fletching'):
            continue
        g = Surface.read(src, pr)
        p = g.p.astype(float)
        n = g.n.astype(float)
        corrected, normals = warp(partial(field, role=role), p, n)
        if label == 'Leather':
            weights = src.array(pr['attributes']['WEIGHTS_0'])
            joints = src.array(pr['attributes']['JOINTS_0']).astype(int)
            names = [src.doc['nodes'][i]['name'] for i in src.doc['skins'][0]['joints']]
            attached = np.array([name.startswith('Travel') for name in names])
            quiver = attached[joints[np.arange(len(p)), weights.argmax(1)]]
            corrected[quiver], normals[quiver] = p[quiver], n[quiver]
        if np.abs(corrected - p).max() < .00001:
            continue
        retain_seams(g, p, n, corrected, normals)
        before = shape_quality(p, n, g.tri)
        after = shape_quality(corrected.astype('f'), normals.astype('f'), g.tri)
        if np.any((before > 0.) & (after < 0.)):
            raise ValueError((role, label, 'surface inversion after quantization'))
        pr['attributes']['POSITION'] = out.array(corrected)
        pr['attributes']['NORMAL'] = out.array(normals)
    out.doc['asset']['extras']['balancedWardrobe'] = 1
    save(out, target)
    print(role, target.name, target.stat().st_size)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('roles', choices=ROLES, nargs='+')
    parser.add_argument('--preview', action='store_true')
    args = parser.parse_args()
    dest = WORK / 'cast19' if args.preview else ART
    dest.mkdir(parents=True, exist_ok=True)
    for role in args.roles:
        build(role, dest / body_name(role))
