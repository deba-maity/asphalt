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


def lotus_planes(p):
    """Fit the moving lids, lips and jaw in the same coordinates as the eyes.

    Positions are millimetres. Smooth fields carry the shape through each
    vowel, blink and glance as well as the teeth and the moving tear line.
    """
    x, y, z = p.T
    a = abs(x)
    sign = np.tanh(x / 11.)
    front = smooth(z, 12., 80.)
    def area(cx, cy, rx, ry):
        return gauss((a-cx)/rx)*gauss((y-cy)/ry)

    # A longer curve from the zygoma into a short rounded chin. Keep the
    # ear roots and both neck rings on the existing attachment.
    border = smooth(z, -6., 48.) * smooth(y, -15., 0.)
    jaw = border*area(50., 34., 28., 33.)
    chin = front*area(29., 11., 20., 19.)
    point = front*area(4., .0, 23., 17.)
    cheek = front*area(36., 76., 25., 16.)
    hollow = front*area(35., 40., 24., 22.)
    dx = sign*(-6.41*jaw-1.5*chin-1.52*cheek)
    dy = 5.17*jaw+4.61*chin+3.6*point+.21*cheek
    dz = -1.8*jaw-.61*chin-8.9*point-4.19*cheek+.48*hollow
    # Roll the front of the chin into the shadow below the lip instead
    # of continuing a vertical edge down to the underside of the jaw.
    dz += front*(1.2*area(9., 8., 18., 9.)-1.5*area(6., 17., 15., 7.))
    dz -= 3.48*area(26., .0, 36., 9.)*front

    # The lip line lies behind the base of the nose. Reduce the permanent
    # lift at the commissures so the listening and smiling poses differ.
    lip = area(0., 35., 33., 23.)*smooth(z, 55., 102.)
    corner = area(24., 36., 16., 17.)*smooth(z, 72., 101.)
    lower = area(5., 22., 16., 8.)*smooth(z, 84., 104.)
    bow = area(6., 40., 6., 6.)*smooth(z, 93., 111.)
    dx += .95*sign*corner
    dy += -2.38*corner+2.02*lower+.13*bow
    dz += -5.26*lip-1.24*corner+.68*lower+.11*bow
    # Narrow the alae without shifting the point of the bridal ring.
    tip = area(5., 64., 9., 9.)*smooth(z, 104., 120.)
    ala = area(14., 56., 8., 8.)*smooth(z, 93., 114.)
    bridge = area(8., 82., 11., 15.)*smooth(z, 94., 113.)
    stay = area(13., 63., 5., 6.)*smooth(z, 109., 116.)
    dx -= sign*(1.1*tip+1.6*ala+1.08*bridge)*(1.-stay)
    dy -= (.66*tip+.48*ala)*(1.-stay)
    dz += (1.57*tip-.23*ala-.46*bridge)*(1.-stay)

    # Carry both eye caps through the orbital change. Keep a wide soft
    # transition to the brow and leave the temple hairline untouched.
    socket = area(31., 94., 29., 18.)*smooth(z, 55., 87.)
    brow = area(32., 115., 23., 10.)*front
    outer = area(49., 95., 13., 10.)*front
    dx += sign*((a-31.)*.085*socket+.54*outer)
    dy += (.137*(y-94.)+.011*(a-31.))*socket+.51*outer
    dy -= 3.21*brow
    dz += 2.06*socket-.7*brow+1.64*front*area(31., 85., 20., 12.)
    fall = smooth(y, -15., 0.)*(1.-smooth(y, 118., 139.))
    return p + np.column_stack((dx, dy, dz))*fall[:, None]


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
    # temple and lift its tip, before applying the new eye proportions.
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
    return lotus_planes(p + np.column_stack((dx, dy, dz))*falloff[:, None])


def portrait(source, output):
    name = 'sita-portrait.glb'
    src = Source(source / name)
    out = copy_scene(src)
    pr = out.doc['meshes'][0]['primitives'][0]
    g = Surface.read(src, pr)
    fixed = g.p[:, 1] < -.015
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
    from sita_adorn import finish
    from sita_silk_light import measure, apply
    if not poses.is_file():
        raise FileNotFoundError(poses)
    dress(source, output)
    finish(output, output)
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
