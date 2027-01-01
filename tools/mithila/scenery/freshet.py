"""Wet margins around the messenger's turns in the Ganga and the farm river.

Place growth on the actual clipped waterline of the terrace. The flight
shader draws two sides of a leaf, so reeds share one set of triangles.
The dock faces, footsteps, low glide and six fishing circles stay clear.
"""
from math import atan2, cos, hypot, sin, tau
from random import Random

from mesh import Part, add, mul, sub, cross
from rivers import ROCKS, tuft, rush


class Reeds(Part):
    def face(self, paint, points, *args, reverse=False, **kwargs):
        if not reverse:
            super().face(paint, points, *args, **kwargs)


def waterline(terrace, level=.018):
    vertices = list(terrace.vertices)
    indices = terrace.triangles
    for i in range(0, len(indices), 3):
        a, b, c = (vertices[j][:3] for j in indices[i:i+3])
        if min(a[1], b[1], c[1]) > level or max(a[1], b[1], c[1]) < level:
            continue
        ends = []
        for p, q in ((a, b), (b, c), (c, a)):
            if (p[1] < level) != (q[1] < level):
                ends.append(add(p, mul(sub(q, p), (level-p[1])/(q[1]-p[1]))))
        if len(ends) != 2:
            continue
        u, v = ends
        x, y, z = cross(sub(b, a), sub(c, a))
        length = hypot(u[0]-v[0], u[2]-v[2])
        if length > .036 and hypot(x, z) > 1e-5:
            # +Z points into the channel.
            yield u, v, length, atan2(x, z)


def clear(x, z, inland):
    if inland:
        if abs(x+8.344+.394*(z-4.78)) < 2.193 and abs(z-4.78) < 7.47:
            return False
        return abs(x) < 33.5 and abs(z) < 31.
    if abs(x) > 16. or z < -32.6 or z > 31.:
        return False
    if x > 3.18 and z < -28.71:
        return False
    if ((x < -8.71 and 3.81 < z < 14.61) or (x > 10. and -13.7 < z < -5.)
            or (x > 9.1 and 14.24 < z < 23.6) or (z < -30.5 and x < -2.)):
        return False
    boats = ((3.,16.),(-8.,8.),(-2.,-2.),(8.,-6.),(5.,-16.),(-7.,-23.))
    return all((x-u)**2+(z-v)**2 > 4.55**2 for u, v in boats)


def shoal(m, rng, size):
    """Low overlapping shards on the warm side of the wet rim."""
    for j in range(rng.randrange(5, 13)):
        paint = rng.choice(ROCKS), 7
        x, z = rng.uniform(-.74, .74), rng.uniform(-.11, .531)
        r = size*rng.uniform(.092, .336)
        angle = j*1.867
        p = x, -.031+.249*r, z
        crown = add(p, (.131*r, r*rng.uniform(.451, 1.214), .326*r))
        side = rng.uniform(.61, 1.292)
        lip, base = [], []
        for k in range(5):
            a = angle+tau*k/5.
            width = r*rng.uniform(.714, 1.218)
            offset = (width*sin(a), r*rng.uniform(-.081, .151), width*side*cos(a))
            top = add(p, offset)
            lip.append(top)
            base.append((top[0]+.18*r, -.283-r, top[2]))
        for k in range(5):
            prev = (k+4) % 5
            m.face(paint, (base[prev],base[k],lip[k],lip[prev]), shade=(.27,.31,.872,.941))
            m.face(paint, (lip[prev],lip[k],crown), shade=(.941,.872,1.087))


def exposed_root(m, rng):
    bark = ('784425', 3)
    grain = ('b37546', 3)
    a = (-.936,-.073,-.097)
    b = (-.174,.338,.083)
    c = (.319,.189,.291)
    d = (.914,-.117,.911)
    for i, (p, q) in enumerate(((a,b),(b,c),(c,d))):
        m.branch(bark, p, q, .156-.037*i, .129-.037*i, 6)
        if i == 2:
            continue
        for j in range(4):
            angle = .927*i+1.75*j
            tip = add(q, (.23*sin(angle), .146*rng.uniform(-.4,.94), .21*cos(angle)))
            end = add(tip, (.224*sin(angle),-.663,.316*cos(angle)))
            m.branch(bark, q, tip, .062, .048, 5)
            m.branch(grain, tip, end, .05, .019, 5)


def lotus(m, rng, size):
    """Pads, a small number of upward flowers and their stems."""
    for j in range(rng.randrange(4, 9)):
        p = rng.uniform(-.913,.831), rng.uniform(.029,.103), rng.uniform(.297,1.221)
        r = size*rng.uniform(.126,.439)
        ink = rng.choice(('629147','8ca953','4f8248','a3ae48')), 9
        petals = []
        for k in range(9):
            a = j*1.812+k*.742
            petals.append(add(p,(r*sin(a),.046+.067*sin(a+1.2*j),r*cos(a))))
        for k in range(8):
            m.face(ink,(p,petals[k],petals[k+1]),shade=(.597,1.,1.))
        if j % 3:
            continue
        colour = rng.choice(('ff8d9f','ffb2b3','fff2cd','eb777a')), 2
        h = .139+.638*r
        stem = add(p, (.17*r,h,.228*r))
        m.branch(('63904a',9),add(p,(.0,-.331,.0)),stem,.026,.016,4)
        for k in range(8):
            a = k*tau/8.
            outer = (.089+.192*r)*(.916 if k%2 else 1.193)
            offset = (sin(a)*outer,.091+.342*r,cos(a)*outer)
            joint = add(stem, mul(offset,.592))
            edge = (.046*cos(a),.0,-.046*sin(a))
            m.face(colour,(stem,sub(joint,edge),add(stem,offset),add(joint,edge)),shade=(.611,.931,1.22,1.041))


def reeds(m, rng, r, deep):
    for j in range(3):
        angle = 2.43*j+.34
        p = ((.371+.064*j)*sin(angle),-.179,.193*cos(angle))
        tuft(m,rng,p,r*rng.uniform(.63,1.19),7)
    if deep:
        rush(m,(.241,-.154,.137),min(r*1.431,1.377),.391,True)


def margins(terrace, inland):
    rng = Random(12931 if inland else 13721)
    m, spots = Reeds(), []
    for u, v, length, yaw in waterline(terrace):
        if rng.random() > .873*length:
            continue
        p = add(u, mul(sub(v,u),rng.uniform(.13,.87)))
        x, y, z = p
        if clear(x,z,inland) and all((x-t[0])**2+(z-t[2])**2 > .927**2 for t in spots):
            spots.append(p)
            r = rng.uniform(.68,1.214)
            with m.place(p, yaw):
                choice = rng.random()+.151*sin(.476*x+.337*z)
                if choice < .093:
                    exposed_root(m,rng)
                elif choice < .413:
                    shoal(m,rng,r)
                elif choice < .612:
                    lotus(m,rng,r)
                else:
                    reeds(m,rng,r,choice>.818)
    return m
