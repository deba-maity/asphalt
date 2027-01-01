"""Tiered brick, copper and basalt watch houses around the roof course."""
from math import pi
from mesh import Part, tint
from palace import urn, flower, BRONZE, GOLD, DARK, FRIEZE, SHADE

BASALT = ('726076', 0)
BRICK = ('9a5643', 0)
WING = ('405561', 5)
ROOF = ('953e32', 5)
WINDOW = ('ffb65a', 9)


def slit(m, x, y, width, height, lit):
    # Recessed light and a tall pointed crown head, all in the tangent plane.
    with m.place((x, y, .021)):
        for r, h, z, colour in [(width*.67, 1., 0, BRONZE), (width*.5, .88, .019, WINDOW if lit else DARK)]:
            top = height*h
            p = [(-r, 0, z), (r, 0, z), (r, top*.68, z), (-r, top*.68, z)]
            m.face(colour, p, [(0, 1), (1, 1), (1, .25), (0, .25)])
            m.face(colour, [p[3], p[2], (0, top, z)], [(0, .25), (1, .25), (.5, 0)])
        m.box(SHADE, (0, -.031, .041), (width*1.72, .091, .214))


def eaves(m, y, r, rise, paint, gold=True):
    # Plan the four hips together. Both sides of a turned-up corner must
    # arrive at (1.066*r, .179*r, 1.066*r), even on the widest lantern hall.
    for side in range(4):
        with m.place((0, y, 0), side*pi/2):
            def profile(x):
                flare = abs(x)**5
                z = r*(1+.066*flare)
                return (x*z, .179*r*flare, z)
            def lower(p):
                return p[0],p[1]-.076,p[2]
            for k in range(6):
                u, v = k/3-1, (k+1)/3-1
                a, b = profile(u), profile(v)
                c, d = (.521*r*v, rise, .521*r), (.521*r*u, rise, .521*r)
                m.face(tint(paint, .92+.078*(k%2)), [a,b,c,d], shade=(.84,.892,1.,1.))
                m.face(BRONZE if not gold else GOLD, [lower(a),lower(b),b,a])
                # The soffit is visible from street height and in jumps
                # below the next gallery. Close the cavity behind each rib.
                m.face(DARK,[lower(b),lower(a),lower(d),lower(c)])
                if gold and k:
                    m.branch(BRONZE,lower(a),lower(d),.036,.017,5)
            m.branch(BRONZE, profile(1.), (.521*r, rise, .521*r), .059, .037, 5)
            if gold:
                urn(m, 1.066*r, .17*r, 1.066*r, .617, True)
    # A small lip under the next tier seals the square around the ridge.
    m.box(DARK, (0, rise-.038, 0), (1.042*r,.076,1.042*r))


def watch_house(tall):
    m = Part()
    body = BASALT if tall else BRICK
    roof = ROOF if tall else WING
    w = 2.146 if tall else 1.92
    top = 9.491 if tall else 6.01
    m.box(body, (0, top*.5, 0), (2*w, top, 2*w), lower=.251, upper=.841, bevel=.119)
    for i in range(4):
        with m.place(yaw=i*pi/2):
            for j in range(3 if tall else 2):
                y = top-2.079-j*2.662
                with m.place((0, y, w)):
                    for k in range(-1,2):
                        slit(m, k*1.044, 0, .369 if tall else .619, 1.145, (k+2*i+j*4)%5 in (0, 3))
                    if j==0:
                        m.box(FRIEZE, (0, -.244, 0), (w*2, .296, .464), repeat=6)
                    elif j==1:
                        m.box(DARK, (0, -.311, 0), (w*2, .193, .488))
            for s in (-1,1):
                m.box(BRONZE,(s*(w-.18),top*.5,w),(.12,top,.173))
    m.box(DARK,(0,top-.07,0),(2*w+.57,.343,2*w+.57))
    eaves(m, top, w+.59, 1.36, roof)
    y = top+1.117
    r = w*.631
    m.box(BASALT, (0,y+.884,0), (r*2,2.058,r*2))
    for i in range(4):
        with m.place(yaw=i*pi/2):
            with m.place((0,y+.166,r)):
                slit(m,0,0,.714,1.391,i!=1)
            m.branch(GOLD,(r,y,r),(r,y+2.,r),.119,.086,6)
    eaves(m, y+1.97, r+.467, 1.238, roof, False)
    y += 3.19
    if tall:
        m.box(BRICK, (0,y+.598,0), (1.636,1.238,1.636))
        for a in range(4):
            with m.place(yaw=a*pi/2):
                flower(m, (0,y+.459,.849), .347, 7, True)
        eaves(m, y+1.068, 1.19, .83, WING, False)
        y += 1.91
    m.profile(BRONZE,0,0,[(y-.148,.858),(y+.21,.629),(y+.727,.462),(y+1.246,.184)],12)
    urn(m,0,y+1.216,0,1.426)
    return m


def veranda():
    m = Part()
    m.box(BRICK, (0,2.299,0), (7.338,4.81,3.22), lower=.34, upper=.717)
    m.box(DARK, (0,4.681,0), (7.59,.373,4.148))
    m.box(FRIEZE, (0,4.926,0), (7.619,.254,4.231), repeat=14)
    m.box(BASALT,(0,5.907,0),(7.14,1.836,2.11))
    for side in (0, pi):
        with m.place((0,0,0), side):
            for i in range(6):
                x = (i-2.5)*1.227
                m.branch(BRONZE, (x,5.,1.777), (x,6.94,1.777), .104,.078)
                if i<5:
                    with m.place((x+.612,0,1.055)):
                        slit(m,0,5.211,.629,1.291,i%3!=1)
            m.face(WING,[(-3.96,6.85,2.396),(3.96,6.85,2.396),(3.17,8.49,0),(-3.17,8.49,0)])
            m.face(WING,[(3.96,6.85,2.396),(3.96,6.85,-2.396),(3.17,8.49,0)])
            m.box(GOLD,(0,6.851,2.394),(7.946,.124,.121))
            urn(m,3.137,8.426,0,1.321,True)
    m.branch(BRONZE,(-3.347,8.48,0),(3.347,8.48,0),.129,sides=7,caps=True)
    return m


def parts():
    return {"LankaCitadel":watch_house(True), "LankaWatch":watch_house(False), "LankaGallery":veranda()}
