"""Processional approaches. Local origins match the palace and road arch kits."""
from math import cos, pi, sin, tau

from mesh import Part, tint
from palace import (BRONZE, CREAM, DARK, FRIEZE, GOLD, JADE, RED, ROSE,
                    SAND, SHADE, arch, audience, canopy, crest, flower, gallery,
                    hanging, molding, shaft, urn)

TURQUOISE = ("1b6671", 5)
INK = ("12313f", 0)
LAPIS = ("2251a1", 4)
COPPER = ("ac5628", 5)


def drop(m, x, y, z, length, size=.126):
    """Gilded ghanta with a dark throat and a visible clapper."""
    m.branch(BRONZE, (x, y, z), (x, y-length, z), size*.094, sides=5)
    with m.place((x, y-length, z), scale=size):
        m.profile(GOLD, 0, 0, [(-1.35, 1.), (-1.233, 1.046), (-1.1, .845),
                                (-.53, .577), (-.283, .566), (-.144, .262), (0, .111)], 10)
        m.profile(SHADE, 0, 0, [(-.48, .113), (-1.35, .943)], 10)
        m.profile(BRONZE, 0, 0, [(-1.614, .134), (-1.451, .24), (-1.231, .153), (-.43, .079)], 7)


def arch_band(m, path, width, depth, paint):
    # A bent scarf of stone with a raised ridge and both faces finished.
    for (x, y), (xx, yy) in zip(path, path[1:]):
        for side in (-1, 1):
            z = side*depth
            for a, b, za, zb, mat in [(0, .119, 1, 1.18, GOLD), (.119, .841, 1.18, 1., paint),
                                       (.841, 1, 1., 1.129, BRONZE)]:
                pts = [(x, y+a*width, za*z), (xx, yy+a*width, za*z),
                       (xx, yy+b*width, zb*z), (x, y+b*width, zb*z)]
                m.face(mat, pts, reverse=side < 0)
        for h, dz in ((0, depth), (width, depth*1.129)):
            m.face(paint, [(x, y+h, -dz), (xx, yy+h, -dz), (xx, yy+h, dz), (x, y+h, dz)],
                   reverse=h > 0)


def feather(m, angle, length, radius, sun):
    # Fold both halves towards a central raised spine. The enamel eye
    # and its slim gold surround sink into the blade of the feather.
    def pos(u, v, h):
        x, y = u*radius, v*length
        return (x*cos(angle)+y*sin(angle), y*cos(angle)-x*sin(angle), h*radius)
    for side in (1, -1):
        for a, b, wa, wb in [(0, .52, .054, .72), (.52, .768, .72, 1.), (.768, .927, 1., .61),
                               (.927, 1., .61, .011)]:
            mid = 1.024 if b < 1 else .51
            pts = [pos(0, a, 1.), pos(wa*side, a, .24), pos(wb*side, b, .24), pos(0, b, mid)]
            m.face(GOLD if sun else TURQUOISE, pts, reverse=side < 0)
            m.face(BRONZE, pts, reverse=side > 0)
    if not sun:
        for r, h, mat in [(1., 1.03, GOLD), (.7, 1.17, LAPIS), (.48, 1.26, INK)]:
            pts = [pos(.68*r*cos(i*pi/4), .775+.124*r*sin(i*pi/4), h-.19*r) for i in range(8)]
            for i in range(8):
                m.face(mat, [pts[i-1], pts[i], pos(0, .775, h+.093)])


def diadem(m, sun):
    # In the capital the rays are long, fine and graduated. The Mithila
    # emblem is a shorter peacock fan against a pair of arched ribs.
    count = 21 if sun else 13
    for i in range(count):
        a = (i/(count-1)-.5)*2.535
        radius = .105 if sun else .174
        length = 1.227+.37*cos(a*2.)
        if sun:
            length += .317*(i % 2)
        feather(m, a, length, radius, sun)
    m.branch(INK if not sun else RED, (0, 0, -.209), (0, 0, .106), .523, .5, 24, caps=True)
    flower(m, (0, 0, .168), .469, 14, sun)


def lintel(sun):
    m = crest(True)
    tile = COPPER if sun else TURQUOISE
    arc = [(i*.137, 5.158+1.039*(1-abs(i/16))**1.93+.093*sin(pi*abs(i/8))) for i in range(-16, 17)]
    arch_band(m, arc, .303, .316, tile)
    # Fan in front of the stone arch on both approaches. Each side
    # has a separate seat over the lintel rather than piercing the crest.
    for side in (-1, 1):
        with m.place((0, 5.065, side*.523), yaw=pi if side < 0 else 0, scale=1.216):
            diadem(m, sun)
    for side in (-1, 1):
        # Lateral ornamental uprights stop short of the existing flags.
        m.profile(ROSE, side*3.3, 0, [(1.219, .292), (2.931, .282)], 10, caps=True)
        for y in (1.217, 2.81):
            m.profile(BRONZE, side*3.3, 0, [(y, .302), (y+.029, .357), (y+.137, .314)], 10)
            m.profile(GOLD, side*3.3, 0, [(y+.039, .354), (y+.071, .347)], 10)
        for face in (-1, 1):
            with m.place((side*3.3, 2.012, face*.281), yaw=pi if face < 0 else 0):
                m.box(RED if sun else JADE, (0, .081, 0), (.258, 1.496, .033))
                for j in (-1, 1):
                    m.box(GOLD, (j*.14, .081, .018), (.024, 1.507, .047))
                flower(m, (0, .089, .057), .236, 9, sun)
            for i in range(3):
                x = side*(1.619+.358*i)
                # Both strings terminate beneath the *solid* spandrel.
                drop(m, x, 4.543-.084*i, face*.178, .464+.109*i, .093)
    return m


def peristyle(sun):
    """One wing, from the old balcony tower to the octagonal outer watch."""
    m = Part()
    wall = SAND if sun else CREAM
    tile = COPPER if sun else TURQUOISE
    molding(m, -.318, 11.97, 6.84, [(ROSE, 1., .43), (CREAM, .19, .59), (FRIEZE, .48, .33),
                                    (GOLD, .061, .4), (wall, .286, .63)])
    m.box(tint(ROSE, .64), (0, 3.984, -.778), (11.84, 5.22, 4.56), bevel=.079)
    for j in range(-2, 3):
        x = j*2.316
        m.box(DARK, (x, 3.958, 1.531), (1.978, 3.483, .22), bevel=.086)
        m.box(("c7884b", 9), (x, 3.997, 1.659), (1.662, 3.182, .068), repeat=1)
        m.box(BRONZE, (x, 2.472, 1.743), (1.947, .179, .286))
        drop(m, x, 6.076, 3.24, .739+.152*(j % 2), .161)
    with m.place((0, 1.62, 0)):
        gallery(m, 11.522, 6.157, 4.757, 5, wall, True)
    molding(m, 6.58, 11.87, 6.49, [(ROSE, .168, .18), (FRIEZE, .38, .58), (GOLD, .098, .852),
                                     (wall, .185, .945)])
    for i in range(-2, 3):
        with m.place((i*2.314, 7.421, 3.209)):
            if i != 0:
                urn(m, 0, 0, 0, .799, True)
                with m.place((0, -.196, .549)):
                    hanging(m, RED if sun else JADE, .988, 1.55)
    # An octagonal drum behind the parapet, with real intervening space
    # beneath the upper eaves. Scale differs from the round flanking domes.
    with m.place((1.115, 7.382, -.167)):
        m.profile(ROSE, 0, 0, [(0, 3.037), (.382, 3.194), (.582, 2.924)], 8, phase=pi/8, caps=True)
        m.profile(tint(wall, .59), 0, 0, [(.58, 2.352), (5.364, 2.352)], 8, phase=pi/8)
        for i in range(8):
            with m.place(yaw=tau*i/8):
                m.box(DARK, (0, 2.983, 2.17), (1.361, 3.719, .151))
                m.box(("f4bb61", 9), (0, 2.979, 2.253), (1.174, 3.279, .094), repeat=1)
                with m.place((0, .578, 2.696)):
                    shaft(m, -1.118, 0, 4.896, .179, False)
                    arch(m, 2.242, 3.484, 1.269, .306, wall, 3)
        m.profile(wall, 0, 0, [(5.462, 2.947), (5.629, 3.39), (5.791, 3.39)], 8, phase=pi/8, caps=True)
        m.profile(GOLD, 0, 0, [(5.714, 3.408), (5.817, 3.409)], 8, phase=pi/8)
        with m.place((0, 5.787, 0)):
            if sun:
                for i in range(5):
                    r = 3.168-i*.514
                    m.profile(tile, 0, 0, [(i*.756, r), (i*.756+.61, r-.705),
                                            (i*.756+.662, r-.479), (i*.756+.756, r-.47)], 8, phase=pi/8)
            else:
                canopy(m, 3.18, 4.917, tile, 16)
            if sun:
                urn(m, 0, 3.769, 0, 2.242)
    return m


def finials(sun):
    # A setback roof behind the court forms a crown above the front
    # silhouette. Shorter spires on each corner preserve a view of the sky.
    m = Part()
    tile = COPPER if sun else TURQUOISE
    wall = SAND if sun else CREAM
    m.box(ROSE, (0, 5.817, .0), (10.741, 12.221, 8.37), bevel=.36)
    # The front wings and rear block meet around a shaded gallery.
    # The sides are visible through the gaps behind the processional court.
    for side in (-1, 1):
        m.box(ROSE, (side*11.712, 3.497, 3.36), (13.105, 7., 3.982), bevel=.127)
        m.box(CREAM, (side*11.712, 7.002, 3.36), (13.362, .221, 4.17))
        m.box(BRONZE, (side*11.712, 7.173, 3.36), (13.469, .121, 4.25))
        for j in range(5):
            x = side*(6.707+j*2.412)
            m.box(SHADE, (x, 3.956, 5.372), (1.61, 3.601, .131))
            m.box(("bb854e", 9), (x, 3.96, 5.463), (1.393, 3.37, .093), repeat=1)
    for j in range(4):
        with m.place((0, 10.753, 0), yaw=j*pi*.5):
            m.box(wall, (0, -.41, 4.226), (9.962, 2.731, .313))
    molding(m, 11.86, 10.73, 8.523, [(wall, .39, .4), (FRIEZE, .61, .918), (BRONZE, .31, 1.21)])
    with m.place((0, 13.131, 0)):
        m.box(tint(wall, .718), (0, 2.073, 0), (7.835, 4.184, 5.3), bevel=.157)
        for j in range(4):
            with m.place(yaw=pi*.5*j):
                front = j % 2 == 0
                depth = 2.714 if front else 3.922
                for i in (-1, 0, 1):
                    x = i*(2.393 if front else 1.656)
                    m.box(DARK, (x, 1.912, depth), (1.421, 3.634, .178))
                    m.box(("ba722f", 9), (x, 1.94, depth+.106), (1.234, 3.221, .069), repeat=1)
                gallery(m, 8.538 if front else 6.44, 6.44 if front else 8.538, 4.02, 3, wall, False)
        molding(m, 4.357, 8.426, 6.403, [(FRIEZE, .544, .66), (CREAM, .121, 1.02), (GOLD, .127, 1.32)])
        for sign in (-1, 1):
            for end in (-1, 1):
                with m.place((sign*3.725, 5.106, end*2.641)):
                    m.profile(wall, 0, 0, [(0, .811), (1.411, .734), (1.74, .887)], 8)
                    with m.place((0, 1.731, 0)):
                        canopy(m, .857, 1.47, tile, 10, True)
    with m.place((0, 18.218, .0)):
        for j in range(7):
            r = 3.572-.419*j
            y = j*1.109
            m.profile(wall if sun else tile, 0, 0,
                      [(y, r, .62), (y+.207, r+.05, .957), (y+.863, r-.746, 1.),
                       (y+.953, r-.484, .43), (y+1.109, r-.415, .85)], 16, flutes=.091, phase=pi/8)
            m.profile(GOLD, 0, 0, [(y+.091, r+.061), (y+.226, r+.067)], 16, flutes=.091, phase=pi/8)
        with m.place((0, 7.719, 0)):
            canopy(m, 1.196, 2.161, COPPER if sun else GOLD)
    return m


def parts(sun):
    prefix = "Sun" if sun else "Lotus"
    return {prefix+"Court": audience(sun), prefix+"Gate": lintel(sun),
            prefix+"Wing": peristyle(sun), prefix+"Peak": finials(sun)}
