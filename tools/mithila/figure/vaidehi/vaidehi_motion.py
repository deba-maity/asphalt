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
    'Mouth01': ( 0.0,  0.0, 0.0, -1.3,  0.40, .00),   # p b m
    'Mouth02': ( 1.1,  0.6, 2.5,  0.5, -0.55, .10),   # f v
    'Mouth03': ( 3.2,  3.4, 2.3,  1.1,  0.20, .20),   # th
    'Mouth04': ( 6.9,  7.2, 2.0,  1.2, -0.25, .20),   # t d
    'Mouth05': ( 5.7,  5.7, 1.3,  0.6, -0.15, .00),   # k g ng
    'Mouth06': ( 3.9,  4.2, 1.8, -4.4,  3.00, .10),   # sh ch j
    'Mouth07': ( 1.2,  1.9, 1.8,  3.6, -0.55, .60),   # s z
    'Mouth08': ( 4.2,  4.5, 1.9,  1.0,  0.10, .30),   # n l
    'Mouth09': ( 3.6,  3.8, 1.1, -2.8,  1.85, .00),   # r
    'Mouth10': (13.6, 16.5, 2.6,  0.5, -0.30, .00),   # a
    'Mouth11': ( 6.2,  6.7, 2.1,  2.7, -0.55, .60),   # e
    'Mouth12': ( 3.4,  3.9, 2.6,  4.1, -0.85, .90),   # i
    'Mouth13': ( 9.1, 10.9, 1.4, -6.3,  3.75, .00),   # o
    'Mouth14': ( 2.4,  3.0, 0.8, -7.6,  4.25, .00),   # u w
    'Breath':  ( 1.8,  1.9, 0.1,  0.0,  0.00, .00),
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

    # Lower jaw under the chin turns back toward the joint. The maxilla
    # stays fixed. Let both corners follow the nearby cheek continuously,
    # moving the middle of the lower lip with the teeth underneath.
    distance = q+61.
    top = (distance > 0.) | ((distance == 0.) & upper)
    radius = 53.24762718*longitude
    u = radius/25.25
    split = front*np.maximum(1.-u*u, 0.)**1.35
    oral = split*_ramp(abs(distance), 19., 1.)
    hinge = _ramp(d, -41., 83.)*_ramp(z, -34., -77.)
    vertical = hinge*(1.-oral)
    setback = hinge*np.clip((20.+z)/145., -.55, 0.)*(1.-oral)
    spread = front*_bell(distance, 13.)*_ramp(radius, 52., 25.)
    lateral = spread*np.sin(np.minimum(1., radius/22.)*np.pi*.5)*np.sign(theta)
    barrel = front*_bell(distance, 11.)*_bell(radius, 24.)
    corner = front*_bell(radius-25., 14.)*_bell(distance, 13.)
    for key, (drop, part, lift, width, pout, rise) in _MOUTH.items():
        dz = -drop*vertical+oral*np.where(top, lift, -part)+rise*corner
        dd = drop*(setback-.267*oral*(~top))+pout*barrel
        if key == 'Mouth01':
            # A bilabial contact slightly compresses both lip rolls.
            dz -= .90*np.tanh(distance/4.)*barrel
            dd -= .45*barrel
        if key == 'Mouth02':
            # The lower lip tucks under the upper incisors.
            dd -= 2.2*oral*(~top)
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

    # Cheek lift continues down into the corner of the lip. Use the grid
    # coordinate at the oral seam so upper and lower rolls move together.
    cheek = front*_bell(a-40., 17.)*_bell(z+26., 18.)*_ramp(z, -6., -15.)
    crease = front*_bell(radius-24., 5.)*_bell(distance-6., 9.)
    chin = front*_bell(radius, 21.)*_bell(distance+18., 9.)
    for key, pull, lift, pad in (
        ('Smile',    3.7,  5.4, 1.),
        ('Welcome',  1.9,  2.6, .52),
        ('Concern', -.53, -1.8, .09),
        ('Loss',    -.98, -3.5, .14),
        ('Steady',  -.43,  -.8, .04),
        ('Squint',   .11,   .2, .52),
    ):
        draw = corner*(1.-.13*side)
        dx = np.tanh(x/13.)*(pull*draw+.93*pad*cheek)
        dd = -.49*pull*draw+pad*(1.5*cheek-.81*crease)
        dz = lift*draw+pad*(2.65*cheek+.33*chin)
        add(key, dx, dd, dz)
    add('Loss', dd=.88*chin+.49*barrel, dz=.93*chin)
    add('Concern', dd=.34*chin, dz=.41*chin)
    add('Steady', dd=-.66*barrel, dz=-.50*np.tanh(distance/4.)*barrel)
    return np.stack([targets[k] for k in names])
