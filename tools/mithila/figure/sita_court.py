"""Sita's court and wedding portrait, including all 28 animated poses.

Run after finish_cast and lotus_portrait, before the Godot expression and
shadow bakes. Start from the unmodified output of those two generators.

    python sita_court.py --source ART --output WORK --poses SITA_POSES

SITA_POSES is the Sita JSON capture from cast/contact_poses.gd. This form
writes the three fitted GLBs into WORK, including light on the moving
cloth. Omit --poses to fit the portrait alone. Use the finished GLBs for
the cast/face_light.py and cast/body_light.py passes in check_silk.ps1.
"""
import argparse
from pathlib import Path

from study import (Source, Surface, copy_scene, gauss, np, save,
                   shape_quality, smooth, warp)
from drape_balance import retain_seams
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components


def portrait_form(p):
    """Work in the head's rest frame in mm. Include both sides of each lip."""
    x, y, z = p.T
    u = abs(x)
    side = np.tanh(x / 8.)
    def arc(cx, cy, rx, ry):
        return gauss((u-cx)/rx) * gauss((y-cy)/ry)

    # Carry the cheekbone into a taper, with the chin rounded under the
    # lower lip. Leave the underside of the neck exactly on the body seam.
    front = smooth(z, 23., 86.)
    mandible = arc(49., 30., 24., 23.) * smooth(z, 3., 61.)
    contour = arc(26., 13., 26., 19.) * front
    chin = arc(8., 6., 22., 14.) * front
    cheek = arc(42., 67., 21., 17.) * front
    smile_line = arc(29., 44., 12., 18.) * front
    dx = side*(-3.47*mandible-1.22*contour+.37*cheek)
    dy = 1.74*mandible+.83*contour+1.19*chin+1.96*cheek+.67*smile_line
    dz = -1.74*mandible-1.61*contour-.76*chin+1.12*cheek-.46*smile_line
    # Roll forwards beneath the lower lip. A little more projection in
    # the upper chin keeps the lower face rounded in three-quarter view.
    pad = arc(7., 14., 18., 9.) * front
    dz += 2.67*pad
    dy -= .51*pad

    # The socket turns into the bridge. Fan the outer canthus towards the
    # temple and lift its tip, leaving the pupil and the moving globe intact.
    lid = arc(32., 94., 24., 11.) * smooth(z, 61., 90.)
    tail = arc(47., 94., 13., 9.) * front
    orbit = arc(31., 81., 20., 10.) * front
    brow = arc(31., 115., 24., 12.) * front
    dx += side*(.82*tail+.027*(u-32.)*lid)
    dy += .054*(u-31.)*lid+.28*tail+.032*(y-93.)*lid
    dy += (-1.54+.053*(u-26.))*brow+.53*orbit
    dz += 1.87*orbit-.64*brow-.07*lid

    # Refine the turn from the bridge into the tip. The bridal catch sits
    # just outside the left ala, so taper the change away from that lug.
    bridge = arc(8., 78., 8.8, 18.) * smooth(z, 96., 112.)
    tip = arc(4., 61., 10., 11.) * smooth(z, 104., 119.)
    wing = arc(13., 57., 8., 9.) * smooth(z, 95., 108.)
    catch = arc(12., 61., 5., 5.) * smooth(z, 106., 117.)
    dx -= side*(1.21*bridge+1.09*tip+1.54*wing)*(1.-.85*catch)
    dy += (1.33*tip+.96*wing-.49*bridge)*(1.-.85*catch)
    dz -= (.94*bridge+1.26*tip+.84*wing)*(1.-.85*catch)

    # A shallow bow in the upper lip. The corners roll back as they rise,
    # and the lower lip carries a little more volume in the centre.
    corner = arc(19., 37., 13., 12.) * smooth(z, 79., 103.)
    upper = arc(7., 38., 7., 6.) * smooth(z, 92., 110.)
    lower = arc(6., 26., 12., 6.) * smooth(z, 81., 107.)
    muzzle = arc(6., 32., 19., 15.) * smooth(z, 73., 107.)
    dx += side*(1.37*corner+.56*lower)
    dy += -1.92*corner+.83*upper+.34*lower
    dz += .21*upper-.49*lower-.68*corner-3.19*muzzle
    falloff = smooth(y, -15., 1.)*(1.-smooth(y, 119., 141.))
    return p + np.column_stack((dx, dy, dz))*falloff[:, None]


def globes(surface):
    # The two detached eye caps have duplicate UV vertices at their seams.
    # Preserve the calibrated centres, radii and rotations in every pose.
    p, remap = np.unique(surface.p.round(6), axis=0, return_inverse=True)
    t = remap[surface.tri]
    edges = coo_matrix((np.ones(t.size), (t.ravel(), t[:, [1, 2, 0]].ravel())),
                       shape=(len(p), len(p)))
    _, islands = connected_components(edges, directed=False)
    found = []
    for k in np.unique(islands):
        q = p[islands == k]
        if q[:, 2].min() > .08 and q[:, 1].min() > .065 and np.ptp(q[:, 1]) > .03:
            found.append(k)
    if len(found) != 2:
        raise ValueError('Missing separate eye caps')
    return np.isin(islands[remap], found)


def portrait(source, output):
    name = 'sita-portrait.glb'
    src = Source(source / name)
    out = copy_scene(src)
    pr = out.doc['meshes'][0]['primitives'][0]
    g = Surface.read(src, pr)
    fixed = globes(g) | (g.p[:, 1] < -.015)
    def project(p, normals):
        q, n = warp(portrait_form, p, normals)
        q[fixed], n[fixed] = p[fixed], normals[fixed]
        return q, n

    p, n = project(g.p, g.n)
    seam = p.copy()
    retain_seams(g, g.p, g.n, p, n)
    seam = p-seam
    channels = src.doc['meshes'][0]['extras']['targetNames']
    assert len(channels) == len(pr['targets']) == 28
    keys = []
    for label, target in zip(channels, pr['targets']):
        dp, dn = (src.array(target[k]) for k in ('POSITION', 'NORMAL'))
        q, m = project(g.p+dp, g.n+dn)
        q += seam
        still = (dp == 0.).all(1) & (dn == 0.).all(1)
        q[still], m[still] = p[still], n[still]
        # A straight interpolation between two bent eyelids can reverse a
        # narrow edge halfway through a blink. Correct the moving key only.
        for amount in (.5, 1.):
            sample = p+(q-p)*amount
            before = sample.copy()
            retain_seams(g, g.p+dp*amount, g.n+dn*amount, sample, n+(m-n)*amount)
            q += (sample-before)/amount
        keys.append((q-p, m-n))
        for amount in (.5, 1.):
            before = shape_quality(g.p+dp*amount, g.n+dn*amount, g.tri)
            after = shape_quality(p+(q-p)*amount, n+(m-n)*amount, g.tri)
            if np.any((before > .001) & (after < -.001)):
                raise ValueError('Face inversion in '+label)
    pr['attributes']['POSITION'] = out.array(p)
    pr['attributes']['NORMAL'] = out.array(n)
    for target, (dp, dn) in zip(pr['targets'], keys):
        target['POSITION'] = out.array(dp)
        target['NORMAL'] = out.array(dn)
    save(out, output / name)
    print(name, len(p), 'vertices,', len(keys), 'poses, maximum sculpt displacement',
          round(1000*np.linalg.norm(p-g.p, axis=1).max(), 2), 'mm')


def collection(source, output, poses, rays):
    from sita_dress import dress
    from sita_silk_light import measure, apply
    if not poses.is_file():
        raise FileNotFoundError(poses)
    dress(source, output)
    portrait(source, output)
    fields = measure(output, poses, rays)
    apply(output, output, fields)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--poses', type=Path)
    parser.add_argument('--rays', type=int, default=512)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error('Choose a separate output directory')
    args.output.mkdir(exist_ok=True, parents=True)
    if args.poses:
        collection(args.source, args.output, args.poses, args.rays)
    else:
        portrait(args.source, args.output)
