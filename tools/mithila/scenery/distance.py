"""Landmarks behind the playable district. The skyline shader reads material
and lamp intensity from the fourth colour channel. All walls, ledges and roof
profiles are geometry so the tower groups can be seen from above or below.
"""
from math import pi, sin, cos

from contact import contact
from mesh import Part

STONE = (.85, .61, .39, 0)
BRICK = (.61, .31, .19, 0)
WHITE = (.98, .85, .66, 0)
TILE = (.73, .27, .14, 0)
GOLD = (.99, .66, .22, 0)
MALACHITE = (.13, .38, .34, 0)
SLATE = (.24, .19, .23, 0)
SHADOW = (.129, .087, .077, 0)
TIMBER = (.326, .166, .092, 0)
VERMILION = (.647, .154, .068, 0)
# Carved courses, arcades, upper-storey shutters, clay tiles and dyed textiles.
CARVED, ARCADE, TOWN, CERAMIC, CLOTH = 2/255, 9/255, 10/255, 11/255, 13/255
# The free end of each flag has a small, wind-driven displacement. The
# skyline shader identifies cloth by its alpha tag and takes reach from U.
SCARLET = (.83, .098, .061, 15/255)
LAMP = (.99, .66, .28, .83)


def banner(m, h, length):
    """A folded pennant with a visible reverse."""
    m.profile(GOLD, 0, 0, [(h-1.2, .131), (h+1.47, .078)], 5)
    edge = [(0, h+.13, 0), (.33*length, h-.25, .34), (.7*length, h-.03, -.16)]
    upper = [(x, y+1.19-i*.13, z) for i, (x, y, z) in enumerate(edge)]
    for j in range(2):
        corners = [edge[j], edge[j+1], upper[j+1], upper[j]]
        m.face(SCARLET, corners, uv=[(x/length, y-h) for x, y, _ in corners])
    m.face(SCARLET, [edge[2], (length, h-.65, .22), upper[2]], uv=[(.7, 0), (1., -.65), (.7, .93)])


def podium(m, r, high, plaster, lip, shaft):
    """A two-level sandstone base with carved openings between buttresses."""
    bevel = .179*r
    y0, y1 = .746, high-.641
    step = .5*(y1-y0)
    v0, v1 = (-1.1-y0)/step, (high-y0)/step
    for i in range(4):
        with m.place(yaw=i*pi/2):
            e = r-bevel
            m.face((*plaster[:3], ARCADE),
                   [(-e, -1.1, r), (e, -1.1, r), (e, high, r), (-e, high, r)],
                   uv=[(0, v0), (4, v0), (4, v1), (0, v1)],
                   shade=(.487, .487, .897, .897))
            m.face(plaster, [(e, -1.1, r), (r, -1.1, e), (r, high, e), (e, high, r)],
                   shade=(.619, .619, .943, .943))
            for j in range(-2, 3):
                x = j*e*.5
                m.profile(shaft, x, r, [(y0-.113, .36), (y0+.421, .241),
                          (y1-.543, .212), (y1, .382)], 4, phase=pi/4)
            with m.place((r-bevel*.47, 0, r-bevel*.47), pi/4):
                m.face((*shaft[:3], CARVED),
                       [(-.39, y0, 0), (.39, y0, 0), (.39, y1, 0), (-.39, y1, 0)],
                       uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for y, margin, ht, tint in [(.034, .307, 1.408, plaster), (.749, .444, .204, lip),
                                (y0+step, .22, .212, lip), (high-.517, .25, .424, shaft),
                                (high-.179, .399, .38, lip)]:
        m.box(tint, (0, y, 0), (2*(r+margin), ht, 2*(r+margin)), bevel=bevel)


def shikhara():
    m = Part()
    # Raised sanctuary, with a dark ambulatory visible between the columns.
    podium(m, 6., 8.732, BRICK, STONE, WHITE)
    m.box(STONE, (0, 9, 0), (12.71, .87, 12.71))
    m.box(SHADOW, (0, 11.54, 0), (9.7, 4.28, 9.7))
    for k in range(4):
        with m.place(yaw=k*pi/2):
            for i in range(-2, 3):
                x = i*2.47
                m.profile(WHITE, x, 5.81, [(9.41, .48), (9.89, .498), (10.02, .334),
                          (12.76, .307), (13.27, .752), (13.63, .783)], 6, phase=pi/6)
                if i > -2:
                    m.profile(GOLD, x-1.235, 5.763, [(9.417, .168), (10.683, .081), (10.876, .376)], 5)
                    m.profile(LAMP, x-1.235, 5.763, [(10.869, .293), (11.158, .208), (11.57, .031)], 5)
    m.box(TILE, (0, 13.91, 0), (13.46, .62, 13.46))
    m.box(GOLD, (0, 14.29, 0), (13.03, .22, 13.03))
    # Bundled vertical ribs sweep up from the four corner sanctuaries.
    m.profile((*WHITE[:3], CARVED), 0, 0, [(14.34, 6.93), (20.1, 6.21), (26, 4.91),
              (30.5, 3.26), (33.84, 1.38)], 32, repeat=16, flutes=.152)
    for i in range(8):
        a = i*pi/4
        x, z = 5.12*sin(a), 5.12*cos(a)
        with m.place((x, 14.31, z), a, .83 if i % 2 else 1.):
            m.profile((*STONE[:3], CARVED), 0, 0, [(0, 2.25), (4.71, 1.91), (8.29, .83)], 8, repeat=8)
            m.profile(GOLD, 0, 0, [(8.23, 1.02), (8.74, 1.05), (10.66, .07)], 8)
    for y, rad in [(21.2, 6.14), (25.3, 5.19), (28.8, 4.06), (31.65, 2.83)]:
        m.profile(GOLD, 0, 0, [(y, rad), (y+.23, rad+.09), (y+.49, rad-.32)], 16)
    m.profile(TILE, 0, 0, [(32.97, 1.28), (33.39, 2.27), (34.42, 2.16), (35.28, .64)],
              24, flutes=.173)
    m.profile(GOLD, 0, 0, [(35.1, .57), (35.49, 1.03), (36.12, .97), (37.39, .131)], 10)
    banner(m, 37.57, 5.94)
    return m


def hip(m, roof, r, d, h):
    """Four planes meeting along a capped ridge. Two stepped inclinations
    retain a broad shade band under the eaves, even in the low aerial view.
    """
    cap = r*.446
    height = r*.617
    m.box(SHADOW, (0, h-.097, 0), (2*r+.71, .218, 2*d+.71))
    for side in range(4):
        with m.place(yaw=side*pi/2):
            a, b = (r, d) if not side % 2 else (d, r)
            lo = [(x*(a+.469), h-.071, b+.469) for x in (-1, 1)]
            cx, cz = (cap, 0) if not side % 2 else (0, cap)
            mid = [(x*(a*.91+.09*cx), h+.213, b*.91+.09*cz) for x in (-1, 1)]
            hi = [(x*cx, h+height, cz) for x in ((-1, 1) if cx else (0,))]
            for lower, upper in [(lo, mid), (mid, hi)]:
                points = lower+upper[::-1]
                m.face((*roof[:3], CERAMIC), points,
                       uv=[(x, y-h) for x, y, z in points],
                       shade=(.78, .78, 1., 1.))
                for sign in (-1, 1):
                    def seam(edge):
                        x, y, z = edge[0 if sign < 0 else -1]
                        return [(x, y+.092, z), (x-.137*sign, y+.003, z)]
                    m.face(roof, seam(lower)+seam(upper)[::-1])
    m.branch(STONE, (-cap-.23, h+height, 0), (cap+.23, h+height, 0), .13, sides=4, caps=True)


def stairs(m, r, d):
    """Raised threshold and two sandstone steps, front edge toward +Z."""
    width = r*.211
    profile = [(0, .842), (.153, .842), (.153, .527), (.318, .527), (.318, .142), (0, .142)]
    left = [(-width, y, z+d) for y, z in profile]
    right = [(width, y, z+d) for y, z in profile]
    for i in range(4):
        m.face(STONE if i % 2 else BRICK, [left[i], right[i], right[i+1], left[i+1]])
    # The corner below the threshold sees the entire two-step profile.
    m.face(BRICK, left[::-1])
    m.face(BRICK, right[-1:]+right[:-1])


def jharokha(m, r, d, sill, h, cover):
    """Bracketed balcony with a shallow hood and a length of dyed textile."""
    span = .831*r
    front = d+.718
    # Both ledge colours share the same run of stone. The back abuts the wall.
    for top, bottom, pigment in [(.158, .034, STONE), (.034, -.122, TIMBER)]:
        edge = [(-span-.201, d-.109), (-span-.201, front+.106),
                (span+.201, front+.106), (span+.201, d-.109)]
        a = [(x, sill+bottom, z) for x, z in edge]
        b = [(x, sill+top, z) for x, z in edge]
        for i in range(3):
            m.face(pigment, [a[i], a[i+1], b[i+1], b[i]])
        m.face(pigment, b if top > .1 else a[::-1])
    m.branch(VERMILION, (-span, sill+.913, front), (span, sill+.913, front), .093, sides=4)
    for side in (-1, 1):
        x = span*side
        m.profile(TIMBER, x, front, [(sill, .157), (h-.775, .094), (h-.472, .247)], 4, phase=pi/4)
        m.branch(TIMBER, (x, sill-.869, d-.127), (x, sill, front), .148, sides=3)
        m.branch(TIMBER, (x, sill+.918, d-.097), (x, sill+.918, front), .071, sides=3)
        m.branch(VERMILION, (.672*x, sill+.124, front), (.672*x, sill+.913, front), .073, sides=3)
    # Project the shade beyond the posts and reveal the top from the hill.
    width = span+.298
    m.face((*TILE[:3], CERAMIC),
           [(-width, h-.569, front+.277), (width, h-.569, front+.277),
            (width, h-.19, d-.087), (-width, h-.19, d-.087)],
           uv=[(-width, 0), (width, 0), (width, .531), (-width, .531)])
    m.branch(TIMBER, (-width, h-.599, front+.232), (width, h-.599, front+.232), .091, sides=4)
    for j in range(4):
        # Woven covers hang below the rail. The fold direction reverses
        # every other panel so the hem catches the sun at grazing angles.
        def edge(i):
            x = min(.481, .228*span)*(i-2)
            z = front+.153+.083*(i % 2)
            return [(x, sill-.344+.043*i, z), (x, sill+.994, z)]
        a, b = edge(j), edge(j+1)
        u, v = j*.25, (j+1)*.25
        m.face((*cover[:3], CLOTH), [a[0], b[0], b[1], a[1]],
               uv=[(u, 0), (v, 0), (v, 1), (u, 1)])
    m.profile(LAMP, span*.84, front-.175,
              [(h-1.066, .13), (h-.831, .193), (h-.567, .071)], 4)


def house(m, w, h, roof, ink, seed, balconies):
    r, d = w*.5, w*.427
    foundation = .431
    levels = 3 if h > 7.5 else 2
    story = (h-foundation)/levels
    m.box(BRICK, (0, -.821, 0), (2*r+.28, 2.434, 2*d+.28))
    m.box(STONE, (0, foundation-.064, 0), (2*r+.448, .194, 2*d+.448))
    for level in range(levels):
        y = foundation+level*story
        extension = .097*level
        if level:
            m.box(TIMBER, (0, y, 0), (2*r+.361+2*extension, .173, 2*d+.361+2*extension))
        for side in range(4):
            with m.place(yaw=side*pi/2):
                a, b = (r, d) if not side % 2 else (d, r)
                a += extension
                b += extension
                idx = 12*seed+side*3+(0 if side in balconies else 72)
                n = 3 if a > 1.92 or side in balconies else 2
                m.face((*ink[:3], TOWN),
                       [(-a, y, b), (a, y, b), (a, y+story, b), (-a, y+story, b)],
                       uv=[(idx, level), (idx+n, level), (idx+n, level+1), (idx, level+1)],
                       shade=(.852, .852, .728, .728))
                if level == levels-1 and side in balconies:
                    jharokha(m, a, b, y, h, (MALACHITE, VERMILION, (.216, .193, .429, 0))[(seed+side) % 3])
                if level == 0 and side in balconies:
                    stairs(m, a, b)
    hip(m, roof, r+.107*(levels-1), d+.107*(levels-1), h)


HOUSES = [
    (-10.11, 1.471, 5.848, 6.296, MALACHITE, STONE, (0, 3)),
    (-4.552, -4.594, 6.951, 8.131, TILE, WHITE, (2, 3)),
    (-3.712, 3.182, 5.648, 4.871, TILE, (.87, .573, .368, 0), (0,)),
    (3.36, .191, 5.874, 6.477, BRICK, WHITE, (0, 2)),
    (9.894, -3.174, 5.208, 5.487, MALACHITE, STONE, (1, 2)),
    (9.379, 3.279, 4.361, 4.611, TILE, (.848, .746, .638, 0), (0,))]


def ward():
    """Six houses, each with its balconies facing the street."""
    m = Part()
    for j, (x, z, w, h, roof, ink, balconies) in enumerate(HOUSES):
        with m.place((x, 0, z), .054*sin(3.91*j)):
            house(m, w, h, roof, ink, j, balconies)
    return m


def frontage():
    """Feet of the houses and individual approaches on the flat street."""
    m = Part()
    for j, (x, z, w, h, _, _, balconies) in enumerate(HOUSES):
        with m.place((x, 0, z), .054*sin(3.91*j)):
            contact(m, (0, 0, 0), (.843*w, .731*w), .642, solid=.747)
            contact(m, (0, h*.532, 0), (.802*w, .713*w), .423, solid=.547)
            for side in balconies:
                with m.place(yaw=side*pi/2):
                    d = (.5 if side % 2 else .427)*w
                    contact(m, (0, 0, d+.347), (w*.254, 1.054), .474, count=8, solid=.51)
    return m


def beacon():
    """A stepped, lantern-lit tower flanked by four smaller pinnacles."""
    m = Part()
    podium(m, 4.816, 6.953, SLATE, GOLD, BRICK)
    for i, (y, r) in enumerate([(7., 5.4), (11., 4.61), (15., 3.78), (19., 2.89)]):
        m.box(TILE, (0, y+.28, 0), (2*r+.64, .69, 2*r+.64), bevel=.64)
        m.box(GOLD, (0, y+.73, 0), (2*r+.84, .21, 2*r+.84))
        for k in range(4):
            with m.place(yaw=k*pi/2):
                depth = r*.796
                off = i+4*k
                m.face((*BRICK[:3], ARCADE),
                       [(-depth, y+.81, depth), (depth, y+.81, depth),
                        (depth, y+4.096, depth), (-depth, y+4.096, depth)],
                       uv=[(0, off), (2, off), (2, off+1), (0, off+1)],
                       shade=(.469, .469, .814, .814))
                for j in (-1, 0, 1):
                    m.profile(BRICK, j*r*.738, r*.815,
                              [(y+.787, .339), (y+3.426, .237), (y+4.107, .443)], 4, phase=pi/4)
                for side in (-1, 1):
                    x = side*.398*r
                    m.profile(LAMP, x, r*.843, [(y+1.432, .242), (y+2.159, .027)], 3)
                m.branch(GOLD, (-r*.759, y+1.397, r*.843), (r*.759, y+1.397, r*.843), .083, sides=4)
                if i == 0:
                    m.profile(GOLD, 4.84, 4.84, [(7.74, .76), (11., .46),
                              (11.37, .64), (14.71, .056)], 6)
    m.profile((*TILE[:3], CARVED), 0, 0, [(22.91, 4.83), (24.71, 2.7), (27.6, 1.21)],
              8, phase=pi/8, repeat=8)
    m.profile(GOLD, 0, 0, [(27.51, 1.22), (27.91, 1.85), (28.41, 1.85),
                            (29.1, .86), (31.67, .12)], 10)
    banner(m, 31.76, 4.14)
    return m


def parts():
    return {"TempleCrest": shikhara(), "OuterLane": ward(),
            "LaneShade": frontage(), "BeaconSpire": beacon()}
