"""Sita's performance on the Vaidehi head, in (x, forward, elevation) mm.

Use the original sculpt's row and longitude for both moving seams. The two
sides share these coordinates even where lower and upper points nearly touch.
No basis positions or expression deltas from a previous head are required.
"""
import numpy as np


def _ramp(x, low, high):
    u = np.clip((x-low)/(high-low), 0., 1.)
    return u*u*(3.-2.*u)


def _bell(x, width):
    return np.exp(-np.square(x/width))


# Order follows PHONEME_GROUPS in author_ramayana_dialogue.py.
# Columns give mandibular drop, separation below the lip line, upper lip
# lift, lateral stretch (negative for rounding), projection and corner lift.
_MOUTH = {
    'Mouth01': ( 0.0,  0.0, 0.0, -0.8,  0.55, .00),   # p b m
    'Mouth02': ( 1.1,  0.5, 1.9,  0.4, -0.24, .08),   # f v
    'Mouth03': ( 3.2,  3.0, 1.8,  0.6,  0.34, .08),   # th
    'Mouth04': ( 6.9,  6.2, 1.5,  0.7,  0.10, .10),   # t d
    'Mouth05': ( 5.7,  5.1, 1.1,  0.4,  0.12, .00),   # k g ng
    'Mouth06': ( 3.9,  3.6, 1.3, -3.6,  2.80, .06),   # sh ch j
    'Mouth07': ( 1.2,  1.5, 1.4,  2.3, -0.20, .24),   # s z
    'Mouth08': ( 4.2,  4.0, 1.4,  0.8,  0.23, .14),   # n l
    'Mouth09': ( 3.6,  3.4, 0.9, -2.3,  1.86, .00),   # r
    'Mouth10': (13.6, 13.3, 1.7,  0.2,  0.32, .00),   # a
    'Mouth11': ( 6.2,  5.8, 1.5,  1.7, -0.12, .22),   # e
    'Mouth12': ( 3.4,  3.4, 1.9,  2.7, -0.40, .38),   # i
    'Mouth13': ( 9.1,  9.1, 1.2, -5.9,  3.65, -.42),   # o
    'Mouth14': ( 2.4,  2.6, 0.8, -6.8,  4.10, -.24),   # u w
    'Breath':  ( 1.8,  0.2, 0.0,  0.0,  0.00, .00),
}


def jaw(names):
    """Translations for the lower incisors, ordered as the supplied keys."""
    drop = np.array([_MOUTH[k][0] if k in _MOUTH else 0. for k in names])
    return np.stack((drop*0., -.267*drop, -drop), axis=1)


def deltas(p, q, theta, upper, names):
    """Return Vaidehi skin displacements as [key, vertex, xyz], before fitting."""
    p, q, theta = (np.asarray(v, dtype=float) for v in (p, q, theta))
    upper = np.asarray(upper, dtype=bool)
    if p.shape != (len(q), 3) or q.shape != theta.shape or q.shape != upper.shape:
        raise ValueError('Expected matching Vaidehi positions and seam parameters')
    x, d, z = p.T
    a, side = np.abs(x), np.sign(x)
    front = _ramp(np.cos(theta), .15, .46)
    longitude = np.abs(np.sin(theta))
    targets = {}

    def add(key, dx=0., dd=0., dz=0.):
        if key not in targets:
            targets[key] = np.zeros_like(p)
        v = targets[key]
        v[:, 0] += dx
        v[:, 1] += dd
        v[:, 2] += dz

    # Keep the lip seal continuous at the corners. The inner aperture
    # follows the vowel. Tissues over the teeth follow a broader arc, so
    # the jaw can turn without dragging down the sides of the upper lip.
    distance = q+61.
    top = (distance > 0.) | ((distance == 0.) & upper)
    radius = 53.24762718*longitude
    u = radius/25.25
    split = front*np.maximum(1.-u**2.28, 0.)**2.12*_ramp(u, .995, .70)
    oral = split*_ramp(abs(distance), 20., 2.)
    seal = front*_ramp(radius, 33., 8.)*_ramp(abs(distance), 23., 1.)
    hinge = _ramp(d, -41., 83.)*_ramp(z, -34., -77.)
    vertical = hinge*(1.-seal)
    setback = vertical*np.clip((20.+z)/145., -.55, 0.)
    spread = front*_bell(distance, 14.)*_ramp(radius, 52., 23.)
    lateral = spread*np.sin(np.minimum(1., radius/22.)*np.pi*.5)*np.sign(theta)
    barrel = front*_bell(distance, 11.)*_bell(radius, 24.)
    corner = front*_bell(radius-24., 16.)*_bell(distance, 16.)

    # Roll the vermilion out from the contact line, retaining the upper
    # bow and the lower pad as she releases a syllable into a smile.
    volume = front*_bell(radius, 18.)*_bell(distance, 10.)
    roll = volume*distance/4.30
    curl = volume*(.36+.40*_bell(abs(distance)-3.2, 2.8))
    for key, (drop, part, lift, width, pout, rise) in _MOUTH.items():
        dz = -drop*vertical+oral*np.where(top, lift, -part)+rise*corner
        dd = drop*(setback-.247*oral*(~top))+pout*barrel
        if key == 'Mouth01':
            # A bilabial contact compresses both rolls before release.
            dz -= .32*np.tanh(distance/4.)*barrel
            dd -= .28*barrel
        elif key == 'Mouth02':
            # The lower lip tucks under the upper incisors.
            dd -= 2.1*oral*(~top)
        else:
            strength = .28 if key == 'Breath' else .59
            dz += strength*roll
            dd += strength*curl
        add(key, width*lateral, dd, dz)
    ala = _bell(a-13., 6.)*_bell(z+31., 5.)*front
    add('Breath', .65*side*ala, .25*ala, .24*ala)

    # Optical surfaces use the same parabolic tangent as eye_fwd() in
    # Vaidehi.py. The moving margins must slide over that tangent during
    # gaze AND blink. Leave the canthi attached at both ends of the slit.
    high = (q > 0.) | ((q == 0.) & upper)
    t = np.clip((69.*longitude-31.5)/15.5, -1., 1.)
    arch = np.maximum(0., np.cos(t*np.pi*.5))
    opening = 4.43*arch**.59*(1.-.26*t)+4.53*arch**.73*(1.-.14*t)
    slit = front*_ramp(abs(q), 13.5, .1)
    lid = arch**.68*slit

    def lids(key, up, down, blink=False):
        if blink:
            # Share the travel near the canthi. At the centre the upper
            # lid covers three quarters of the arc before the seal.
            dz = slit*opening*np.where(high, -(.55+.31*arch), .59-.31*arch)
        else:
            dz = lid*np.where(high, up, down)
        dd = -.034*dz*(2.*(z-side*.30)+dz)*_ramp(abs(q), 12., 3.)
        if blink:
            # Roll the lash line forward over the compressing lower pad.
            dd += np.where(high, 1.40, -.33-.32*_bell(q+1.3, .82))*lid
        add(key, dd=dd, dz=dz)

    lids('Blink', 0., 0., blink=True)
    lids('LookUp', 1.40, 1.12)
    lids('LookDown', -1.88, -1.08)
    lids('LookLeft', .23*side, .20*side)
    lids('LookRight', -.23*side, -.20*side)
    lids('Squint', -1.45, 1.95)
    lids('Focus', -.63, .49)
    lids('Smile', -.28, .93)
    lids('Welcome', .26, .61)
    lids('Concern', .40, .32)
    lids('Loss', -.72, .19)
    lids('Steady', -.38, .21)
    lids('Notice', .96, .39)

    # Orbital muscles move the brows independently of the blink. A
    # slight difference between sides keeps the arch from looking frozen.
    brow = _ramp(z, 4., 15.)*_ramp(z, 40., 20.)*front
    inner = brow*_bell(a-18., 13.)
    outer = brow*_bell(a-40., 14.)
    full = brow*_bell(a-32., 24.)
    draw = np.tanh(x/12.)*inner
    add('Concern', -1.76*draw, .28*inner, 4.7*inner-.74*outer)
    add('Loss', -2.3*draw, .38*inner, 6.25*inner-1.6*outer)
    add('Steady', -1.24*draw, .31*inner, -1.95*inner+.54*outer)
    add('Focus', -1.48*draw, .36*inner, -2.3*inner-.34*outer)
    add('Squint', -.45*draw, .16*full, -1.24*full)
    add('Notice', .31*draw, -.22*full, (4.58+.39*side)*full+.34*outer)
    add('Welcome', .38*draw, -.09*full, 1.35*outer+.69*inner)
    add('Smile', .14*draw, -.05*full, .81*outer)
    add('LookUp', dz=.56*full)
    add('LookDown', dz=-.39*full)

    # Let the cheek carry the smile while the lip seal keeps its shape.
    # The sculpt already has a slight lift. In the vow both Welcome and
    # Smile act at once, and Squint adds a smaller malar movement.
    cheek = front*_bell(a-37., 18.)*_bell(z+28., 18.)*_ramp(z, -6., -15.)
    crease = front*_bell(radius-26., 7.)*_bell(distance-5., 11.)
    chin = front*_bell(radius, 21.)*_bell(distance+18., 10.)
    asymmetry = np.tanh(x/15.)
    arch = _ramp(radius, 2., 26.)
    lift_field = (.37+.63*arch)*front*_bell(distance, 16.)*_ramp(radius, 46., 25.)
    for key, pull, lift, pad, fullness in (
        ('Smile',    1.62,  2.72, 1.00, .93),
        ('Welcome',   .74,  1.04,  .59, .84),
        ('Concern',  -.40, -1.37,  .10, .27),
        ('Loss',     -.79, -3.30,  .14, .23),
        ('Steady',   -.34,  -.77,  .05, .24),
        ('Squint',    .07,   .12,  .38, .09),
    ):
        draw = corner*(1.-.052*asymmetry)
        dx = asymmetry*(pull*draw+.77*pad*cheek)
        dd = -.31*pull*draw+pad*(1.21*cheek-.38*crease)+fullness*curl
        dz = lift*lift_field*(1.-.074*asymmetry)+pad*(2.51*cheek+.28*chin)
        add(key, dx, dd, dz+fullness*roll)
    add('Loss', dd=.88*chin+.49*barrel, dz=.93*chin)
    add('Concern', dd=.34*chin, dz=.41*chin)
    add('Steady', dd=-.66*barrel, dz=-.50*np.tanh(distance/4.)*barrel)
    return np.stack([targets[k] for k in names])
