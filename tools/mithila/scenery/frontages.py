"""Fittings for the inhabited streets below the walls.

All positions are in the local space of the 6.49 m house fronts in
artisans.py. Keep the raised balcony and the lower doors distinct.
"""
from math import cos, pi, sin, tau
from random import Random

from coast import palm
from forestpass import sprout
from fortress import (BASALT, COAL, INDIGO, IRON, LAMP, PATINA, PLATE,
                      SLATE, cloth)
from mesh import Part, add, tint
from metalwork import facets
from palace import BRONZE, CREAM, GOLD, ROSE, SHADE, WOOD, FRIEZE
from woodland import ginger

RED = ("c55036", 12)
SAFFRON = ("ea974d", 12)
INDIGO_CLOTH = ("415a81", 12)
REED = ("cba362", 3)
TAN = ("ad6948", 14)
COPPER = ("a95432", 4)
SOIL = ("45272b", 0)


def courtyard_palm():
    rng = Random(4313)
    m = Part()
    m.profile(BASALT, .0, .0, [(-.11, .847), (.076, .859), (.151, .741),
                               (.512, .793), (.58, .876), (.611, .823)], 14, caps=True)
    m.profile(FRIEZE, .0, .0, [(.189, .759), (.507, .801)], 14, repeat=7)
    m.profile(GOLD, .0, .0, [(.517, .834), (.554, .866)], 14)
    m.profile(SOIL, .0, .0, [(.57, .768), (.631, .772)], 14, caps=True)
    palm(m, (-.156, .566, .017), 1.753, .0)
    for k in range(10):
        a = k*2.39
        root = (.569*cos(a), .624, .569*sin(a))
        if k%2:
            ginger(m, root, rng.uniform(.683, 1.117), a, True)
        else:
            sprout(m, rng, root, rng.uniform(.454, .634))
    return m


def lamp(m, x, z, y, fall):
    body = [(0., .034), (.069, .096), (.147, .139),
            (.262, .115), (.324, .081), (.341, .023)]
    with m.place((x, y-fall, z)):
        m.branch(IRON, (0., .289, 0.), (0., fall, .0), .014, sides=5)
        m.profile(LAMP, 0., 0., body, 10, caps=True)
        for h, r in ((.067, .101), (.142, .143), (.274, .117)):
            m.profile(PLATE, .0, .0, [(h-.011, r), (h+.017, r)], 10)
        for i in range(5):
            a = i*tau/5
            for (h, r), (k, s) in zip(body[1:4], body[2:]):
                m.branch(BRONZE, (r*cos(a), h, r*sin(a)), (s*cos(a), k, s*sin(a)), .01, sides=4)
        m.profile(BRONZE, 0., 0., [(-.088, .011), (-.031, .043), (.028, .036)], 7)


def pitcher(m, p, paint, size):
    with m.place(p, scale=size):
        m.profile(paint, 0., 0., [(-.012, .12), (.068, .161), (.167, .209),
                                  (.232, .218), (.327, .176), (.413, .087),
                                  (.507, .078), (.541, .111), (.552, .081),
                                  (.488, .063)], 13)
        m.profile(SHADE, 0., 0., [(.469, .082), (.491, .063)], 13, caps=True)
        m.profile(GOLD, 0., 0., [(.401, .105), (.433, .089)], 13)
        for y, r in ((.158, .213), (.226, .223)):
            m.profile(BRONZE, 0., 0., [(y, r), (y+.014, r+.002)], 13)


def hamper(m, p, size, fruit):
    rng = Random(272)
    with m.place(p, scale=size):
        m.profile(REED, 0., 0., [(-.01, .231), (.091, .265),
                                  (.33, .347), (.433, .349)], 14)
        for i in range(4):
            h = .039 + i*.116
            m.profile(WOOD, 0., 0., [(h, .256+i*.034), (h+.024, .261+i*.034)], 14)
        for i in range(14):
            c, s = cos(i*tau/14), sin(i*tau/14)
            m.branch(BRONZE, (.237*c, .016, .237*s), (.368*c, .411, .368*s), .011, sides=4)
        m.profile(TAN, 0., 0., [(.389, .339), (.401, .352)], 14, caps=True)
        for j in range(14):
            a = j*2.4
            r = .283*(j/14)**.5
            centre = (cos(a)*r, .558-.119*(r/.283)**2, sin(a)*r)
            facets(m, centre, (.085, .103, .082), tint(fruit, rng.uniform(.82, 1.11)), 7, 4)


def rail():
    """Low, curved woven sunshade tied between balcony posts."""
    m = Part()
    for x in (-2.269, -.793, .793, 2.269):
        m.branch(WOOD, (x, 6.067, 2.471), (x, 5.578, 3.664), .057, .067, 6, caps=True)
    m.branch(BRONZE, (-2.444, 5.611, 3.57), (2.444, 5.611, 3.57), .04, sides=8, caps=True)
    for k in range(3):
        def cover(u, v):
            x = (k+u-1.5)*1.582
            return (x, 6.104-.45*v-.186*sin(pi*v)+.041*sin(u*7*pi), 2.386+1.233*v)
        def hem(u, v):
            return add(cover(u, 1.), (.0, -.353*v-.118*v*sin(u*pi)**.7, .056*v))
        cloth(m, RED if k!=1 else SAFFRON, 11, 4, cover)
        cloth(m, RED if k!=1 else SAFFRON, 11, 3, hem)
        cloth(m, GOLD, 11, 1, lambda u, v: add(hem(u, .786+.081*v), (0., 0., .009)))
    for s in (-1, 1):
        lamp(m, s*1.786, 3.501, 5.642, .871)
    with m.place((.313, 4.218, 3.291)):
        def panel(u, v):
            return ((u-.5)*1.297, -v*1.046, .044*sin(17.*u+.9*v)+.12*sin(2.76*v))
        cloth(m, INDIGO_CLOTH, 12, 4, panel)
        for h in (.08, .839, .916):
            cloth(m, GOLD, 12, 1, lambda u, v: add(panel(u,h+.027*v), (0., 0., .013)))
        m.branch(BRONZE, (-.814, -.03, -.103), (.814, -.03, -.103), .051, sides=8, caps=True)
    return m


def herb_jars():
    """Raised window troughs and trellises mounted to the stone sill."""
    m = Part()
    rng = Random(773)
    for sign in (-1, 1):
        with m.place((sign*2.182, .723, 2.73)):
            for side in (-1, 1):
                m.branch(WOOD, (side*.368, -.427, -.371), (side*.368, -.026, .306), .053, sides=5)
            m.box(PLATE, (.0, .0, .0), (1.193, .104, .694), bevel=.078)
            m.box(TAN, (.0, .157, .012), (1.091, .259, .513), bevel=.056)
            m.box(BRONZE, (.0, .286, .012), (1.141, .067, .562), bevel=.037)
            m.box(SOIL, (.0, .322, .012), (1.022, .013, .476))
            for k in range(3):
                ginger(m, ((k-1)*.316, .312, .02), rng.uniform(.547, .911), k*2.74, k!=1)
            for k in range(5):
                sprout(m, rng, ((k-2)*.184, .331, .169), .316, 7)
        with m.place((sign*1.937, .0, 3.391)):
            pitcher(m, (0., .0, .0), PATINA if sign<0 else TAN, 1.281)
            pitcher(m, (.465, .0, -.184), COPPER, .887)
    return m


def porch():
    """A post and beam verandah on the street of the potters."""
    m = Part()
    for s in (-1, 1):
        x = s*2.784
        m.profile(WOOD, x, 3.816, [(-.073, .117), (.211, .122), (.334, .085),
                                   (2.307, .068), (2.562, .081), (2.726, .13)], 8)
        m.profile(BASALT, x, 3.816, [(.0, .191), (.196, .176), (.391, .133)], 8, caps=True)
        for h in (.39, 2.351, 2.476):
            m.profile(BRONZE, x, 3.816, [(h, .104), (h+.048, .116)], 8, caps=True)
        m.branch(WOOD, (x, 2.094, 3.81), (x-.565*s, 2.678, 3.81), .047, .085, 6)
        m.branch(WOOD, (x, 2.109, 3.807), (x, 2.827, 2.573), .058, .078, 6)
    m.box(WOOD, (.0, 2.729, 3.773), (5.881, .168, .209), bevel=.032)
    m.box(CREAM, (.0, 2.629, 3.771), (5.846, .034, .213))
    def tiles(u, v):
        return ((u-.5)*6.084, 3.188-.458*v+.064*v*(2.*u-1.)**6, 2.441+1.656*v)
    cloth(m, INDIGO, 12, 3, tiles)
    for i in range(13):
        m.branch(PLATE, tiles(i/12, .0), tiles(i/12, 1.), .037, .031, 6, caps=True)
    for i in range(12):
        a, b = tiles(i/12, 1.), tiles((i+1)/12, 1.)
        m.branch(COAL, a, b, .044, .044, 6)
    for sign in (-1, 1):
        lamp(m, sign*2.279, 3.744, 2.681, .743)
    m.box(SLATE, (.0, .014, 3.356), (6.092, .142, 1.304), bevel=.117)
    m.box(ROSE, (.0, .026, 2.616), (6.043, .133, .301))
    hamper(m, (1.974, .085, 3.381), 1.138, ("d89237", 8))
    hamper(m, (1.118, .085, 3.466), .933, ("adc556", 8))
    hamper(m, (1.537, .085, 2.937), .782, ("b9372a", 8))
    for i in range(3):
        pitcher(m, (-2.11+.282*(i%2), .085, 2.908+.365*i), (TAN, COPPER, PATINA)[i], 1.061-.146*i)
    return m
