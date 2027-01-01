"""The broken escarpment climbs between Pampa, Mahendra and Arishta.

The rim stays at true scale around each landing. Only the undercliff and
saddle stretch, keeping the vegetation, contact lip and grip depth constant.
"""
from math import cos, sin, tau
from random import Random

from coast import spur
from mesh import Part, tint
from rivers import tuft
from woodland import ledge


RADIUS = 1.729
ROCK = ('a67356', 14)
SHALE = ('706e6b', 14)
TALUS = ('795c48', 14)
HIGH = 6.


def band(m, colour, a, b, low, high, phase=0):
    for j in range(len(a)):
        k = (j+1) % len(a)
        strata = .953+.073*sin(j*2.36+phase)+.056*cos(j*.731+phase)
        m.face(tint(colour, strata), [a[j], a[k], b[k], b[j]], shade=(low, low, high, high))


def cliff(sheltered):
    """Root buttresses blend into the saddle. Recesses follow the same
    tilted folds from face to face. The collar tucks up under the cap."""
    rng = Random(252+int(sheltered))
    m = Part()
    paint = SHALE if sheltered else ROCK
    outline = []
    for j in range(24):
        a = tau*(j+rng.uniform(-.21,.21))/24
        groove = .129*sin(5*a)+.094*cos(3*a)+rng.uniform(-.16,.15)
        fold = .319*sin(a*1.+.481)+.224*sin(a*3.71+1.7)+.108*cos(9*a+.2)
        outline.append((a, groove, fold))
    # Height, radius, break-up, light. A narrow recessed band under each bedding plane.
    rings = [(0.,2.59,1.58,.55), (1.27,2.15,1.13,.74),
             (2.48,1.87,1.04,.79), (2.62,1.73,.74,.52), (2.75,1.86,.86,.7),
             (3.81,1.69,.61,.82), (4.37,1.56,.46,.63), (4.48,1.68,.54,.91),
             (5.71,1.54,.31,.82), (HIGH,1.52,.24,.52)]
    last = []
    for y, r, strength, light in rings:
        row = []
        for a, groove, fold in outline:
            swell = .068*sin(a*2.13+y*.768)+.04*cos(a*4.11-y*.22)
            w = r+strength*(groove+swell)
            h = y+fold*min(y*.68, 1., (HIGH-y)*.883)
            row.append((w*sin(a), h, w*cos(a)))
        if last:
            band(m, paint, last, row, prev_light, light)
        last, prev_light = row, light
    for i in range(7):
        ang = (i+rng.uniform(-.23,.21))*tau/7
        size = rng.uniform(.61,1.14)
        with m.place(yaw=ang):
            height = 2.9+1.191*cos(ang)+rng.uniform(-.57,.891)
            spur(m, rng, (0, -.24, 1.596), (size, .91), height,
                 tint(paint,.96), top=tint(paint,1.126))
            ledge(m, rng, (.29, -.17, 2.42), (.58, rng.uniform(.54,1.33), .624), TALUS, 6, True)
    return m


def rim(sheltered):
    """The flat disk contains the whole playable radius in every direction,
    including the catch just inboard of the outer bevel."""
    m = Part()
    rng = Random(93+int(sheltered))
    rock = SHALE if sheltered else ROCK
    light = ('a59d8c', 14) if sheltered else ('d69768', 14)
    n = 32
    angles = [tau*(i+rng.uniform(-.12,.12))/n for i in range(n)]
    last = []
    for y, radius, variation, shade in [(-.58,1.39,.139,.44), (-.34,1.67,.146,.71),
            (-.278,1.59,.123,.64), (-.225,1.71,.087,.92), (-.082,1.814,.074,.97),
            (0.,RADIUS+.017,.022,1.)]:
        row = []
        for a in angles:
            # The lip projects over occasional voids in the weaker layer beneath.
            r = radius+variation*(.45+.29*sin(a*5)+.24*sin(a*8.63))
            h = y+min(-y*.52,.12)*(.54*cos(3*a+.64)+.24*sin(7*a))
            row.append((r*sin(a),h,r*cos(a)))
        if last:
            band(m, rock if y<-.26 else light, last, row, old, shade)
        last, old = row, shade
    # Distinct slate and ochre caps identify the lee side of a fork.
    # Continuous coordinates keep the flat edge free of radial texture seams.
    cap = ('928e7f', 7) if sheltered else ('c98d67', 7)
    core = [(x*.647,0,z*.647) for x,_,z in row]
    def flat(points):
        uv = [(.317*x+.126*z,.196*x-.358*z) for x,_,z in points]
        shade = [1.072-.064*(x*x+z*z)+.079*cos(4*x+3*z)+.059*cos(11*z) for x,_,z in points]
        m.face(cap, points, uv=uv, shade=shade)
    for i in range(n):
        k = (i+1)%n
        flat([(0, 0, 0), core[i], core[k]])
        flat([core[i], row[i], row[k], core[k]])
    for a in (.31, 1.78, 2.98, 4.57, 5.77):
        with m.place(yaw=a):
            for j in range(rng.randint(2,4)):
                with m.place(yaw=.117*j):
                    ledge(m, rng, (0, -.19, 1.796), (.232, .168, .137), rock, 7, True)
    # Keep an open ring for hand placement at radius 1.599.
    for a in (.43, 2.91, 4.65):
        with m.place(yaw=a):
            for j in range(4):
                tuft(m, rng, (.115*(j-1.5), -.027, 1.712), rng.uniform(.152,.293), 6)
    return m


def saddle():
    """Shattered wall in the drop between ledges. Span in the local X axis."""
    m = Part()
    rng = Random(193)
    n = 20
    outline = []
    for j in range(n):
        a = tau*(j+rng.uniform(-.215,.215))/n
        u = sin(a)
        v = cos(a)
        spill = .293*u*u+.138*cos(5*a)+rng.uniform(-.09,.08)
        outline.append((u,v,.684+spill))
    last = []
    for y, w, light in [(0.,2.42,.37),(.49,1.6,.63),(.71,1.22,.73),(.818,1.33,.82),(1.,.881,.917)]:
        row = []
        for u,v,h in outline:
            row.append((2.26*u, y*h*4., (v+.093*sin(7*u+y))*w))
        if last:
            band(m, TALUS, last, row, old, light)
        last, old = row, light
    for i in range(n):
        m.face(TALUS, [(0., 2.77, .0), row[i], row[(i+1)%n]], shade=(.89, .85, .82))
    for j in range(5):
        ledge(m, rng, (-1.68+j*.81,1.42,rng.uniform(-.37,.37)),
              (.556, rng.uniform(1.1,1.78),.681), TALUS, 7)
    return m


def parts():
    return {'PassFace': cliff(False), 'PassShade': cliff(True),
            'PassLip': rim(False), 'ShadeLip': rim(True), 'PassSaddle': saddle()}
