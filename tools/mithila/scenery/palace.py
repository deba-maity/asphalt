"""The sun court at Ayodhya and the lotus court of Mithila."""
from math import cos, sin, pi, tau

from mesh import Part, tint

# The slot is shared with the scenery shader. Sunstone, flower carving,
# pierced screen, wood, brass, copper, woven cloth and shaded plaster.
SAND = ('ca8759', 0)
CREAM = ('f3d6a5', 0)
ROSE = ('ae5c44', 0)
FRIEZE = ('e7b678', 1)
LATTICE = ('daaf6e', 2)
WOOD = ('613528', 3)
GOLD = ('eebc66', 4)
BRONZE = ('9d5c32', 4)
ROOF = ('ab543b', 5)
JADE = ('166067', 6)
RED = ('932e38', 6)
SHADE = ('38212a', 0)
DARK = ('241b24', 0)


def molding(m, y, width, depth, bands):
    for paint, height, offset in bands:
        m.box(paint, (0, y+height/2, 0), (width+offset, height, depth+offset),
              repeat=max(1, round(width/(height*3))) if paint == FRIEZE else None,
              lower=.62, bevel=.055 if height > .14 else 0)
        y += height


def flower(m, center, radius, count, sun=False):
    # Concave leaf bases, a central ridge and a banded seed pod. Closer
    # temples need a different relief from the ray motif on a sun gate.
    with m.place(center, scale=radius):
        m.branch(BRONZE, (0, 0, -.46), (0, 0, .022), .424, .675, count, caps=True)
        def polar(i, r, z):
            return sin(i*tau/count)*r, cos(i*tau/count)*r, z
        for i in range(count):
            left = polar(i, .566 if not sun else .476, .022)
            right = polar(i+1, .566 if not sun else .476, .022)
            ridge = polar(i+.5, .596, .194)
            tip = polar(i+.5, .853 if sun and i % 2 else 1., .082)
            base = polar(i+.5, .154, .124)
            edge = GOLD if sun else CREAM
            for a, b in ((left, base), (base, right), (right, tip), (tip, left)):
                m.face(edge, [a, b, ridge], shade=(.72, .89, 1.))
        m.branch(BRONZE if sun else GOLD, (0, 0, .095), (0, 0, .166), .313, .289, count)
        m.branch(GOLD if sun else ROSE, (0, 0, .166), (0, 0, .251), .286, .149, count, caps=True)


def urn(m, x, y, z, size, simple=False):
    form = [(0, .25), (.12, .28), (.24, .18), (.52, .245), (.68, .12), (1., .017)]
    with m.place((x, y, z), scale=size):
        m.profile(GOLD, 0, 0, form[::2]+[form[-1]] if simple else form, 6 if simple else 10)


def bracket(m, x, bottom, z, rise, span, paint):
    # Stepped corbel. The underside is a concave quarter curve.
    curve = [(0, 0), (.22, 0), (.3, .25), (.46, .58), (.7, .79), (1., .87), (1., 1.)]
    with m.place((x, bottom, z)):
        for a, b in zip(curve, curve[1:]):
            p = (a[1]*rise, a[0]*span)
            q = (b[1]*rise, b[0]*span)
            m.face(paint, [(-.09, *p), (.09, *p), (.09, *q), (-.09, *q)])
            for side in (-1, 1):
                k = .09*side
                m.face(paint, [(k, *p), (k, *q), (k, rise, 0)], reverse=side == 1)


def arch(m, width, spring, rise, depth, paint, teeth=5):
    # Open three-dimensional scalloped spandrel with a separate gilded edge.
    y = spring+rise+.16
    def point(t):
        h = max(0., sin(pi*t))
        return width*(t-.5), spring+rise*(.9*h**.52+.1*abs(sin(teeth*pi*t))*h**.27)
    n = teeth*4
    for i in range(n):
        x, a = point(i/n)
        xx, b = point((i+1)/n)
        for sign in (1, -1):
            z = depth*.5*sign
            m.face(paint, [(x, a, z), (xx, b, z), (xx, y, z), (x, y, z)],
                   shade=(.64, .64, 1., 1.), reverse=sign < 0)
            z += sign*.016
            m.face(GOLD, [(x, a, z), (xx, b, z), (xx, b+.067, z), (x, a+.067, z)], reverse=sign < 0)
        z = depth*.5
        m.face(BRONZE, [(x, a, -z), (xx, b, -z), (xx, b, z), (x, a, z)])


def shaft(m, x, z, h, r, detail=True):
    with m.place((x, 0, z)):
        m.box(ROSE, (0, .08*h, 0), (2.36*r, .16*h, 2.36*r), bevel=.07)
        m.profile(CREAM, 0, 0, [(h*y, k*r) for y, k in
                  [(.15, 1.12), (.21, 1.09), (.25, .82), (.77, .66), (.84, 1.), (.9, 1.13)]],
                  10 if detail else 6, flutes=.087)
        m.box(FRIEZE, (0, h*.95, 0), (2.64*r, .12*h, 2.64*r), repeat=1)
        if detail:
            for y, k in ((.225, 1.04), (.76, .78), (.865, 1.19)):
                m.profile(GOLD, 0, 0, [(y*h-.028, k*r), (y*h+.028, k*r)], 10)


def canopy(m, radius, rise, paint, petals=16, low=False):
    # Ribs rise over a flared rim. They are silhouettes even at a grazing angle.
    form = [(0, 1.01, .36), (.072, 1., .81), (.235, .918, .88),
            (.452, .793, .91), (.647, .59, 1.), (.786, .337, 1.), (.94, .19, .79)]
    with m.place(scale=radius):
        y = rise/radius
        m.profile(paint, 0, 0, [(h*y, r, ao) for h, r, ao in form], petals*2,
                  flutes=.025, repeat=petals)
        m.profile(GOLD, 0, 0, [(.041*y, 1.007), (.077*y, 1.008)], petals)
        if not low:
            for i in range(petals):
                with m.place(yaw=tau*i/petals):
                    for a, b in zip(form[1:], form[2:]):
                        m.face(GOLD if i % 2 == 0 else BRONZE,
                               [(-.015, a[0]*y, a[1]+.007), (.015, a[0]*y, a[1]+.007),
                                (.015, b[0]*y, b[1]+.007), (-.015, b[0]*y, b[1]+.007)])
        m.profile(CREAM, 0, 0, [(.82*y, .323), (.956*y, .238), (y, .163)], petals, flutes=.12)
        urn(m, 0, y*.974, 0, .664, low)


def gallery(m, width, depth, h, bays, paint, detail, entrance=False):
    span = width/bays
    for i in range(bays+1):
        x = -width*.5+i*span
        shaft(m, x, depth*.5, h, .087*span, detail)
        if i < bays:
            # Buttresses behind the front row read as deep recesses.
            with m.place((x+span*.5, 0, depth*.5)):
                arch(m, span, h*.66, h*.34-.1, .38, paint, 5 if detail else 3)
        if detail:
            bracket(m, x, h-.91, depth*.5, .9, .67, BRONZE)
    with m.place((0, h+.08, depth*.5)):
        m.box(FRIEZE, (0, 0, 0), (width+.49, .22, .59), repeat=bays*4)
        m.box(CREAM, (0, .16, 0), (width+.83, .121, .95))
    # Low balustrade leaves the air and sky visible through the bays.
    # At the head of the stairs the central bay opens onto the landing.
    for side in ((-1, 1) if entrance else (0,)):
        size = (width-span)*.5 if entrance else width
        x = side*(width-size)*.5
        for h0 in (.1, .61):
            m.box(CREAM, (x, h0, depth*.5), (size, .11, .3))
        m.box(paint, (x, .35, depth*.5), (size, .44, .23), repeat=round(bays*3*size/width))


def portal(m, w, h, emblem, sun):
    m.box(SHADE, (0, h*.5, 0), (w, h, .24))
    for s in (-1, 1):
        x = s*w*.247
        m.box(WOOD, (x, h*.5, .128), (w*.472, h-.12, .096), bevel=.03)
        for y in (.245, .74):
            m.box(emblem, (x, h*y, .19), (w*.394, h*.41, .06), bevel=.026)
            flower(m, (x, h*y, .234), w*.166, 12, sun)
        for y in (.06, .49, .94):
            m.box(GOLD, (x, h*y, .236), (w*.46, .09, .062))
        for dx in (-1, 1):
            m.box(BRONZE, (x+dx*.219*w, h*.5, .239), (.064, h, .069))
        m.box(FRIEZE, (s*w*.525, h*.5, .119), (w*.09, h, .45))
    m.box(FRIEZE, (0, h+.15, .15), (w*1.28, .31, .69), repeat=6)
    m.box(GOLD, (0, h+.33, .2), (w*1.32, .058, .82))


def hanging(m, cloth, width, length):
    # Small overlapping folds, a gold selvage and a pointed centre.
    def at(i, y):
        x = i/12
        z = .032*sin(tau*x*3)+.033*sin(tau*x*5+y*.7)+.146*y*y
        return (x-.5)*width, -length*(y+max(0., y-.65)*.59*(1-abs(2*x-1))), z

    for i in range(12):
        for lo, hi in [(0, .064), (.064, .62), (.62, .914), (.914, .95), (.95, 1)]:
            paint = GOLD if lo in (0, .914) or i in (0, 11) else cloth
            points = [at(i, hi), at(i+1, hi), at(i+1, lo), at(i, lo)]
            uv = [(i/12, hi), ((i+1)/12, hi), ((i+1)/12, lo), (i/12, lo)]
            m.face(paint, points, uv)
            m.face(paint, points, uv, reverse=True)
    flower(m, (0, -length*.53, .111), width*.264, 8, True)


def audience(sun):
    m = Part()
    accent = RED if sun else JADE
    wall = SAND if sun else CREAM
    roof = ROOF if sun else ('386f74', 5)
    molding(m, -.33, 15., 8.4, [(ROSE, .9, 1.22), (CREAM, .19, .87), (FRIEZE, .65, .56),
                                (GOLD, .09, .59), (SAND, .15, .33)])
    m.box(tint(wall, .76), (0, 4.45, -.88), (14.12, 5.95, 5.79), bevel=.24)
    for j in (-2, -1, 1, 2):
        x = 2.83*j
        m.box(DARK, (x, 3.99, 2.052), (1.96, 3.99, .22), bevel=.109)
        m.box(tint(LATTICE, .74), (x, 4.047, 2.184), (1.71, 3.56, .143), repeat=1)
    with m.place((0, 1.65, 2.089)):
        portal(m, 2.67, 4.05, accent, sun)
    with m.place((0, 1.61, 0)):
        gallery(m, 13.86, 7.7, 5.246, 5, wall, True, entrance=True)
    molding(m, 7., 14.3, 8., [(ROSE, .26, .62), (GOLD, .11, .85), (FRIEZE, .48, 1.12),
                              (CREAM, .17, 1.37), (BRONZE, .11, 1.5)])
    # Processional doorway and the high, dark opening around it.
    for i in range(6):
        m.box(CREAM if i % 2 == 0 else SAND, (0, .155+i*.262, 5.16-.25*i),
              (6.13-.232*i, .274, .51), lower=.45)
    for side in (-1, 1):
        with m.place((side*5.674, 8.14, 1.66), scale=.89):
            pavilion(m, wall, roof, True)
        for i in range(4):
            urn(m, side*(3.86+i*.98), 8.14, 4.46, .61, True)
    with m.place((0, 8.117, -.01)):
        m.box(SHADE, (0, 2., -1.51), (6.87, 4., 3.8), bevel=.18)
        for column in (-1, 0, 1):
            x = column*2.21
            m.box(('dfaa74', 9), (x, 2.14, .454), (1.75, 3.07, .226), repeat=1)
            m.box(BRONZE, (x, 3.71, .499), (1.93, .161, .47))
            for sign in (-1, 1):
                m.box(GOLD, (x+sign*.879, 2.19, .521), (.052, 3., .172))
        # Carved shallow balcony with an open row of miniature posts.
        m.box(ROSE, (0, .08, 3.52), (7.458, .29, 1.26), bevel=.15)
        m.box(CREAM, (0, .83, 3.93), (7.38, .134, .35), bevel=.083)
        for j in range(-10, 11):
            x = j*.341
            m.profile(GOLD if j % 3 == 0 else wall, x, 3.928,
                      [(.19, .107), (.44, .07), (.6, .097), (.79, .064)], 6)
        for i in (-1, 1):
            with m.place((i*2.33, .79, 4.131)):
                hanging(m, accent, 1.265, 1.811)
        gallery(m, 6.94, 6.22, 4.12, 3, wall, True)
        for side in (-1, 1):
            with m.place(yaw=side*pi/2):
                gallery(m, 5.81, 6.94, 4.12, 2, wall, False)
        molding(m, 4.36, 7., 6.36, [(FRIEZE, .45, .81), (CREAM, .19, 1.), (GOLD, .08, 1.2)])
    with m.place((0, 13.177, 0)):
        if sun:
            # A rising stack of set-back stone courses with a gilded shoulder.
            for j in range(4):
                w = 6.93-j*1.154
                molding(m, 1.109*j, w, w, [(wall, .743, 0), (ROSE, .239, .48), (GOLD, .13, .55)])
                for i in (-1, 1):
                    for k in (-1, 1):
                        urn(m, i*(w*.5-.09), 1.109*(j+1), k*(w*.5-.09), 1.09, True)
            with m.place((0, 4.43, 0)):
                canopy(m, 2.05, 2.21, roof)
        else:
            canopy(m, 3.913, 4.56, roof, 24)
    for j in range(-5, 6):
        flower(m, (j*1.32, 7.607, 4.585), .498 if j else .741, 12, sun)
    return m


def flank():
    m = Part()
    molding(m, -.3, 7.39, 7.39, [(ROSE, 1., .52), (CREAM, .19, .67), (FRIEZE, .48, .32)])
    m.box(SAND, (0, 4.39, 0), (7., 6.32, 7.), bevel=.22, lower=.51)
    for j in range(4):
        with m.place(yaw=pi*.5*j):
            for i in (-1, 0, 1):
                x = i*2.11
                m.box(SHADE, (x, 4.47, 3.58), (1.481, 3.94, .29))
                m.box(LATTICE, (x, 4.56, 3.736), (1.26, 3.36, .061), repeat=1)
                m.box(CREAM, (x, 2.62, 3.76), (1.68, .19, .58))
                bracket(m, x, 6.17, 3.54, 1., .82, ROSE)
    molding(m, 7.17, 7., 7., [(FRIEZE, .52, .67), (GOLD, .11, 1.), (CREAM, .18, 1.34)])
    for i in range(4):
        with m.place((0, 7.95, 0), yaw=pi*.5*i):
            gallery(m, 5.9, 5.9, 3.35, 2, SAND, False)
    molding(m, 11.49, 6.35, 6.35, [(FRIEZE, .41, .28), (BRONZE, .19, .58), (CREAM, .17, .83)])
    with m.place((0, 12.24, 0)):
        canopy(m, 3.51, 3.53, ROOF)
    return m


def pavilion(m, stone, roof, low):
    molding(m, -.25, 3.57, 3.57, [(ROSE, .37, .31), (FRIEZE, .11, .39), (CREAM, .054, .44)])
    if not low:
        m.box(('9b6957', 10), (0, .285, 0), (3.89, .019, 3.89))
        for j in range(4):
            with m.place(yaw=pi*.5*j):
                x, z = 1.44, 1.44
                m.profile(GOLD, x, z, [(.291, .284), (.38, .241), (.44, .228)], 8)
                m.profile(FRIEZE, x, z, [(.432, .235), (.65, .224)], 8, repeat=3)
                m.profile(GOLD, x, z, [(.643, .247), (.687, .225), (.724, .151)], 8)
                for v in (-1, 1):
                    m.branch(GOLD, (v*.816, 2.364, 1.463), (v*.816, 2.18, 1.463), .018, sides=4)
                    m.profile(GOLD, v*.816, 1.463, [(2.05, .074), (2.135, .06), (2.196, .021)], 6)
    for i in range(4):
        with m.place((0, .283, 0), yaw=pi*.5*i):
            shaft(m, 1.44, 1.44, 2.17, .139, not low)
            with m.place((0, 0, 1.44)):
                arch(m, 2.88, 1.563, .555, .17, stone, 3 if low else 5)
            if not low:
                for s in (-1, 1):
                    bracket(m, s*1.44, 1.8, 1.44, .46, .49, BRONZE)
                flower(m, (0, 2.27, 1.831), .181, 8)
    molding(m, 2.51, 3.49, 3.49, [(FRIEZE, .17, .11), (CREAM, .086, .35), (GOLD, .042, .42)])
    with m.place((0, 2.791, 0)):
        canopy(m, 1.94, 1.419, roof, 12 if not low else 8, low)


def kiosk():
    m = Part()
    pavilion(m, CREAM, ROOF, False)
    return m


def crest(state_gate=False):
    # Sits on the existing beam, with no change to its walking clearance.
    m = Part()
    molding(m, 5.058, 7.21, .65, [(ROSE, .14, .19), (GOLD, .051, .27)])
    for sign in (-1, 1):
        x = sign*3.3
        urn(m, x, 5.18, 0, 1.16)
        for j in range(2 if state_gate else 3):
            urn(m, sign*(1.04+j*.739), 5.18, 0, .573, True)
        with m.place(yaw=pi if sign == -1 else 0):
            for i in (-1, 1):
                bracket(m, i*3.3, 3.64, .061, .977, .64, BRONZE)
                flower(m, (i*2.713, 4.313, .247), .276, 8)
                for j in range(3):
                    flower(m, (i*(.95+j*.728), 4.747, .322), .122, 6)
            if not state_gate:
                flower(m, (0, 4.977, .539), .591, 12)
    return m


def lookout():
    """Open balustrade and cusped lintels on a garden watchtower."""
    m = Part()
    for sign in (-1, 1):
        with m.place((0, 3.618, 0), yaw=pi if sign < 0 else 0):
            for i in (-1, 1):
                with m.place((1.03*i, 0, 1.318)):
                    arch(m, 2.06, 1.077, .472, .146, SAND, 3)
                    flower(m, (0, 1.741, .332), .118, 8)
            for yaw, height, width in ((0., 1.31, 4.12), (pi*.5, 2.06, 2.62)):
                with m.place(yaw=yaw):
                    m.box(GOLD, (0, .489, height), (width, .058, .131))
                    m.box(FRIEZE, (0, .124, height), (width, .26, .163), repeat=5)
                    for j in range(9):
                        m.box(CREAM, (width*(j-4)*.098, .357, height), (.052, .213, .062))
                    if yaw:
                        with m.place((0, 0, height)):
                            arch(m, width, 1.078, .468, .151, CREAM, 3)
        urn(m, 2.04*sign, 5.919, 0, .642, True)
        # Separate rain spouts break up the edge of the coping.
        for i in (-1, 0, 1):
            x = i*2.058
            m.box(BRONZE, (x, 3.336, 1.867*sign), (.198, .191, .55), bevel=.041)
            m.branch(GOLD, (x, 3.25, 2.061*sign), (x, 3.03, 2.173*sign), .089, .062, sides=7)
    return m


def parts():
    return dict(BalconyTower=flank(), Chhatri=kiosk(), Torana=crest(), WatchBalcony=lookout())
