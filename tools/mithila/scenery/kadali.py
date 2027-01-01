"""Kadali in two growth stages for the river landings.

The palm-sized blossom and open pods sit under the broad leaves. Paired
panels split at different intervals on either side of each midrib. Wind
uses the same slot on the veins, stem and fruit to keep them together.
"""
from math import cos, pi, sin, tau
from random import Random

from mesh import Part, add, mul, tint

STEM = ("909343", 8)
YOUNG = ("97aa3b", 8)
AXIS = ("bebc53", 8)
OLD = ("856033", 8)
PLUM = ("892542", 8)


def frond(m, rng, i, head, reach, up, drop, width):
    colour = rng.choice(("527c29","4d7426","557e35","387234","618531","46743b"))
    paint = YOUNG if i == 0 else (("8b8a33", 8) if i == 9 else (colour, 8))
    twist = rng.uniform(-.248,.248)
    curl = rng.uniform(-.13,.13)

    def centre(t):
        return (twist*t*t, head+up*t-drop*t**2.56, reach*t)

    def edge(t, side, fraction):
        # Keep a continuous spine. Rotate the dovetail cut out from the
        # edge, not the midrib, so even the torn panels stay attached.
        w = fraction * width * (.024+sin(pi*t)**.655) * (.917+.19*t)
        r = t*6.3+i+.817
        return add(centre(t), (w*side, w*(.034+side*curl-.49*fraction*t+
                          .141*sin(r*2.26)), .34*w))

    m.branch(tint(STEM,.93),(0,head-.352,-.018),centre(.0),.041,.026,6)
    divisions = 18 if m.scale > .7 else 10
    def rib(t, sign):
        return add(centre(t),(sign*(.015-.014*t),0.,0.))

    def ridge(t):
        return add(centre(t),(0.,.017-.016*t,.0))

    for j in range(divisions):
        u, v = j/divisions, (j+1)/divisions
        for side in [-1, 1]:
            m.face(AXIS,[ridge(u),ridge(v),rib(v,side),rib(u,side)],
                   reverse=side<0)
    # Parallel veins, with the older outside leaves split in the wind.
    for side in (-1,1):
        splits = set(rng.sample(range(3,divisions-1), 1+i//3))
        for j in range(divisions):
            a, b = j/divisions, (j+1)/divisions
            inner = [centre(a),centre(b)]
            outer = [edge(a+(.019 if j in splits else 0),side,1),
                     edge(b-(.009 if j+1 in splits else 0),side,1)]
            edge_col = .973+.048*cos(i+j*1.547)
            sheen = [.606+.34*a, .606+.34*b, edge_col, edge_col*.953]
            points = [inner[0],inner[1],outer[1],outer[0]]
            m.face(paint,points,shade=sheen,reverse=side<0)
            m.face(tint(paint,.84),points,shade=sheen,reverse=side>0)
            if j%2 or j==0:
                continue
            start = add(inner[0],(0,.003,0))
            end = add(outer[0],(0,.003,0))
            m.face(tint(paint,1.235),[start,end,add(start,(0.,.001,.014))],reverse=side>0)


def blossom(m):
    # Three tiers of young fruit turn up around the drooping stem.
    axis = (.0,1.441,.573)
    nodes = [(.0,1.297,.0),(.0,1.537,.276),axis,(.0,.917,.573)]
    for a,b in zip(nodes,nodes[1:]):
        m.branch(STEM,a,b,.024,.023,6)
    for row in range(3):
        for j in range(7):
            with m.place((0.,1.335-.084*row,.573),tau*j/7+.383*row):
                leaf = tint(("839823",8),1.062-.087*row+.066*sin(1.66*j))
                m.branch(leaf,(0,0,0),(0,.012,.081),.012,.034,5)
                m.branch(leaf,(0,.012,.081),(0,.062,.116),.034,.021,5)
                m.branch(OLD,(0,.062,.116),(0,.083,.118),.015,.003,5)
    m.profile(PLUM,.0,.573,[(.771,.005),(.869,.072),(.958,.088),
              (1.016,.061),(1.043,.013)],10,caps=True)
    for j in range(6):
        with m.place((0,1.014,.573),tau*j/6):
            lip = tint(("b53347",8),1.-.106*(j%2))
            m.branch(lip,(0,0,0),(0,-.033,.071),.009,.032,5)
            m.branch(lip,(0,-.033,.071),(0,-.068,.103),.032,.003,5)


def stem(m, rng, bloom):
    m.profile(STEM,0,0,[(-.153,.167),(.04,.129),(.462,.093),(.872,.082),
              (1.172,.063),(1.355,.024)],11,caps=True)
    for i in range(13):
        with m.place(yaw=i*2.4):
            h = rng.uniform(.254,.733)
            m.branch(rng.choice((OLD,AXIS,STEM)),(.0,-.061,.114),(.0,h,.071),
                     .034,.016,5)
            if i%3==2:
                m.branch(OLD,(.0,h,.071),(.0,h-.165,.155),.016,.003,5)
    for i in range(10):
        with m.place(yaw=i*2.399+.761+rng.uniform(-.173,.173)):
            t = i/9.
            frond(m,rng,i,1.24-.54*t,.379+.927*sin(2.16*t),
                  rng.uniform(.939,1.127)-.37*t,.132+.998*t,
                  .114+.145*sin(2.116*t))
    if bloom:
        blossom(m)


def plant(seed,bloom):
    rng = Random(seed)
    m = Part()
    stem(m,rng,bloom)
    with m.place((-.237,0,-.147),2.852,.417 if bloom else .504):
        stem(m,rng,False)
    return m


def parts():
    return {"KadaliFruit":plant(94695,True),"Kadali":plant(36511,False)}
