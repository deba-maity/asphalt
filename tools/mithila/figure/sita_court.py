"""Sita's court and wedding portrait, including all 28 animated poses.

Run after finish_cast and lotus_portrait, before the Godot expression and
shadow bakes. Start from the unmodified output of those two generators.

    python sita_court.py --source ART --output WORK --poses SITA_POSES

SITA_POSES is the Sita JSON capture from cast/contact_poses.gd. This form
writes the three fitted GLBs into WORK, including light on the moving
cloth. Omit --poses to fit the portrait alone. After installing the GLBs
in ART, use bake.ps1 -Roles @('sita') for the web blend shapes. Recreate
the directional map for this portrait with the following command.

    python ../cast/face_light.py --head sita-portrait.glb --body promise-videha.glb --size 1536 --rays 1024 --output sita-scatter.webp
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


def facial_contours(p):
    """Fit the orbit, malar fat pad and jaw after the head and nath fit.

    Use the same rest-frame millimetres for all moving tissue, including
    the lower lash, teeth and corneal caps. The neck pins remain fixed.
    """
    x, y, z = p.T
    a = abs(x)
    side = np.tanh(x/6.)

    def patch(cx, cy, sx, sy):
        return gauss((a-cx)/sx)*gauss((y-cy)/sy)

    # Preserve iris registration by carrying both corneas, tear ducts and
    # the lash rims through the same three-dimensional orbital field.
    face = smooth(z, 27., 82.)
    mask = smooth(y, -15., 0.)*(1.-smooth(y, 122., 139.))
    socket = patch(31., 94., 33., 17.)*smooth(z, 54., 84.)*smooth(a, 4., 13.)
    tail = patch(47., 95., 14., 10.)*smooth(z, 62., 83.)
    brow = patch(33., 113., 26., 12.)*face
    lower = patch(34., 84., 21., 9.)*face
    inner = patch(16., 95., 10., 12.)*face
    dx = side*(.27-.219*(a-31.))*socket
    dy = (-.167*(y-94.)-.013*(a-31.)+.67)*socket
    dy += .47*tail - .72*brow
    dy -= .53*patch(37., 116., 11., 12.)*face
    dz = (-1.39+.074*(98.-z))*socket
    dz += (.46*brow + .91*lower - .37*inner - .53*tail)

    # The round of the cheek is carried by the zygoma, with a separate
    # soft pad under the lid. Let the lower cheek recede at the mouth.
    support = patch(48., 68., 21., 18.)*smooth(z, 24., 68.)
    apple = patch(30., 61., 16., 17.)*face
    hollow = patch(43., 43., 22., 18.)*face
    jaw = patch(49., 34., 24., 25.)*smooth(z, 5., 61.)
    angle = patch(36., 21., 25., 23.)*smooth(z, 20., 75.)
    dx += side*(2.12*support+.09*hollow)
    dx += side*(1.25*jaw+1.55*angle)
    dy += .59*support-2.37*jaw-.64*angle
    dz += 2.04*support
    dz += 1.16*apple-2.55*hollow
    dz -= .63*jaw

    # A continuous bridge, a slightly lower tip and clearly turned alae.
    # Keep the fastening for the small nose flower and bridal nath.
    root = patch(0., 91., 10., 16.)*smooth(z, 89., 105.)
    bridge = patch(1., 76., 6.9, 15.)*smooth(z, 100., 115.)
    tip = patch(3., 62., 9., 10.)*smooth(z, 101., 117.)
    wing = patch(12., 59., 9., 8.)*smooth(z, 92., 107.)
    seat = patch(12., 62., 6., 7.)*smooth(z, 102., 115.)
    dx += side*(-.74*bridge-.96*wing-.76*tip)*(1.-seat)
    dy -= (1.77*tip+1.25*wing+.64*bridge)*(1.-seat)
    dz += (1.12*bridge-.93*root-.48*tip-.51*wing)*(1.-seat)

    # A soft bow at the philtrum. The mouth corners roll into the cheeks,
    # allowing an attentive rest face to read separately from a smile.
    lips = patch(4., 33., 26., 15.)*smooth(z, 71., 102.)
    corner = patch(21., 36., 11., 13.)*smooth(z, 71., 99.)
    lobe = patch(6., 39., 5.7, 6.)*smooth(z, 94., 110.)
    roll = patch(7., 28., 15., 6.)*smooth(z, 94., 108.)
    chin = patch(10., 10., 23., 17.)*face
    base = patch(19., 2., 29., 15.)*smooth(z, 27., 83.)
    groove = patch(3., 19., 14., 5.)*face
    dx += side*(1.16*corner+.42*chin)
    dy += .57*lobe-1.60*corner-.58*roll-1.36*lips
    dy -= 1.44*chin+1.65*base
    dz += 1.93*lips-.98*corner+.41*lobe+.59*roll
    dz += 3.62*chin+.64*base-1.43*groove

    # A slight asymmetry in the rising brow and the cheek under it.
    dy += .51*side*brow+.26*side*corner
    return p+np.column_stack((dx, dy, dz))*mask[:, None]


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
    rest = p + np.column_stack((dx, dy, dz))*falloff[:, None]
    return facial_contours(lotus_planes(rest))


def support_lining(p, n, triangles):
    """Leave room for the lip lining to roll under during consonants.

    The added vertices split long edges of the original 7,625-vertex
    expression mesh. Move the centre of a nearly straight split by a
    fraction of a millimetre. Its animation deltas and UV stay unchanged.
    """
    added = triangles >= 7625
    slim = (added.sum(1) == 1) & (shape_quality(p, n, triangles) < .018)
    adjusted = p.copy()
    for face in triangles[slim]:
        i, j, k = np.roll(face, -np.argmax(face >= 7625))
        a, b, c = p[[i, j, k]]
        axis = n[face].sum(0)
        axis /= np.linalg.norm(axis)
        u, v = b-a, c-a
        target = .019*(u@u+v@v-u@v)/np.sqrt(3.)
        force = np.cross(b-c, axis)
        if force@force < 1.e-15:
            raise ValueError('Degenerate lip split')
        move = (target-np.cross(u, v)@axis)*force/(force@force)
        if np.linalg.norm(move) > .00011:
            raise ValueError('Lining clearance exceeds the lip surface')
        adjusted[(p == a).all(1)] += move
    return adjusted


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
    # Apply to the common rest positions after solving all channel deltas.
    p = support_lining(p.astype('f'), n.astype('f'), g.tri)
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
