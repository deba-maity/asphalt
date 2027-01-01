"""Trade-specific displays, inhabited terraces and projecting upper-storey windows.

The craftworks stall already owns its counter and stock. Use the exposed
ends of the frame and the space below the awning. Nothing on the walkways.
"""
from math import cos, pi, sin, tau

from mesh import Part, tint
from palace import (BRONZE, CREAM, DARK, FRIEZE, GOLD, JADE, RED, ROOF, ROSE,
                    SAND, WOOD, arch, bracket, flower, urn)

INDIGO = ("434275", 6)
SAFFRON = ("f0a52a", 6)
LEAF = ("517039", 0)
COPPER = ("be704b", 4)
RUSH = ("c59154", 0)


def weave(m, paint, width, length, loops, far):
    """A gathered, double-sided hanging sari. The gold border follows the folds."""
    cols = 6 if far else loops*5
    heights = [0, .92, 1] if far else [0, .09, .52, .86, .89, .952, .97, 1]
    def point(i, v):
        u = i/cols
        a = tau*(u*loops+.09*v)
        return ((u-.5)*width*(.87+.13*v)+.027*sin(v*4),
                -length*v+.043*v*sin(2.9*pi*u),
                .063*cos(a)+.095*sin(pi*v)+.016*v*sin(2*a))
    for i in range(cols):
        for a, b in zip(heights, heights[1:]):
            fabric = GOLD if a in (.86, .92, .952) or (not far and i in (0, cols-1)) else paint
            uv = [(i/cols, b), ((i+1)/cols, b), ((i+1)/cols, a), (i/cols, a)]
            pts = [point(i, b), point(i+1, b), point(i+1, a), point(i, a)]
            for reverse in (False, True):
                m.face(fabric, pts, uv, shade=(.88, .88, .72, .72), reverse=reverse)
        if not far and i % 2 == 0:
            x, y, z = point(i, 1.)
            m.branch(GOLD, (x, y, z), (x+.009, y-.073, z), .009, .018, 4)


def pan(m, x, y, z, radius, length, paint):
    with m.place((x, y, z), scale=radius):
        m.profile(paint, 0, 0, [(-.5, .36), (-.31, .82), (.023, 1.), (.09, .91),
                                (-.245, .65), (-.28, .09)], 10, caps=True)
        for i in range(3):
            a = tau*i/3+.6
            m.branch(GOLD, (.91*cos(a), .03, .91*sin(a)), (0, length/radius, 0), .035, sides=4)


def measure(m):
    # A jewelled balance behind the fruit trays. The pans stay horizontal
    # and hang just clear of the wrapped provisions on the rear shelf.
    m.branch(BRONZE, (0, 2.45, -.85), (0, 2.129, -.85), .018)
    m.branch(WOOD, (-.67, 2.16, -.85), (.67, 2.1, -.85), .033)
    for side in (-1, 1):
        pan(m, side*.606, 1.621-side*.027, -.85, .209, .509, GOLD)
    flower(m, (0, 2.127, -.793), .116, 8, True)
    for x, colour in [(-1.18, RED), (1.18, SAFFRON)]:
        m.box(WOOD, (x, 1.4, -.826), (.807, .061, .486))
        for dx in (-.31, .31):
            m.box(WOOD, (x+dx, 1.12, -.958), (.051, .587, .051))
        for i in (-1, 0, 1):
            cx = x+.233*i
            m.profile(RUSH, cx, -.82, [(1.426, .077), (1.56, .117), (1.66, .11), (1.68, .093)], 8)
            m.profile(colour if i else SAFFRON, cx, -.82,
                      [(1.657, .104), (1.696, .098), (1.763-.02*i, .012)], 8, caps=True)


def brassware(m, side):
    # Suspended brass offering vessels, carried on a rope between the posts.
    x = side*1.834
    for i in range(3):
        z = (i-1)*.644
        y = 1.604+.235*cos(2.06*i+side)
        r = .143 if i else .19
        m.branch(RUSH, (x, 2.425, z), (x, y+.405, z), .014, sides=5)
        pan(m, x, y, z, r, .405, COPPER if i else GOLD)
        m.profile(BRONZE, x, z, [(y-.134, .059), (y-.093, .031), (y-.05, .08)], 8)


def stall(kind, far):
    m = Part()
    for side in (-1, 1):
        x = side*1.838
        m.box(WOOD, (x, 2.411, 0), (.084, .076, 2.136))
        # End boards and contrasting inlaid rails face along the street.
        with m.place((side*1.929, .42, 0), yaw=pi*.5*side):
            m.box(FRIEZE, (0, 0, 0), (1.827, .415, .043), repeat=3)
            for h in (-.217, .217):
                m.box(BRONZE, (0, h, 0), (1.857, .044, .066))
            if not far:
                for j in (-1, 1):
                    flower(m, (j*.654, 0, .054), .153, 7)
        if kind == "Dyer":
            for j in (-1, 1):
                paint = (JADE if j == 1 else SAFFRON) if side == 1 else (RED if j == 1 else INDIGO)
                with m.place((side*1.899, 2.433, j*.413), yaw=pi*.5*side):
                    weave(m, paint, .791, 1.256+.164*j*side, 3, far)
        elif kind == "Copper" and not far:
            brassware(m, side)
        if far:
            continue
        with m.place((side*1.838, 2.367, 1.383)):
            for j in range(5):
                y = -.113*j
                m.profile([GOLD, SAFFRON, RED, CREAM, SAFFRON][j], 0, 0,
                          [(y-.112, .047), (y-.051, .097), (y, .054)], 7)
            m.profile(BRONZE, 0, 0, [(-.703, .078), (-.675, .083), (-.595, .051), (-.56, .011)], 8)
    if kind == "Spice" and not far:
        measure(m)
    return m


def terrace(far):
    # One open-sided workroom recessed behind the existing parapet.
    m = Part()
    with m.place((-.37, 3.768, -.847), yaw=.095):
        for s in (-1, 1):
            for x in (-1.714, 1.714):
                m.box(WOOD, (x, .92, s*1.29), (.121, 1.906, .121))
                if not far:
                    bracket(m, x, 1.35, s*1.29, .47, .441, SAND)
            m.box(WOOD, (0, 1.854, s*1.29), (4.043, .19, .146))
        m.box(WOOD, (0, 2.499, 0), (4.249, .12, .119))
        for side in (-1, 1):
            count = 4 if far else 18
            for i in range(count):
                def pt(k, t):
                    return (4.284*(k/count-.5), 2.621-.771*t-.09*sin(pi*t)+.071*cos(tau*k/count),
                            side*t*1.82)
                for a, b in ((0, .54), (.54, .955), (.955, 1.)):
                    pts = [pt(i, b), pt(i+1, b), pt(i+1, a), pt(i, a)]
                    colour = BRONZE if b == 1 else tint(ROOF, .88+.12*(i % 2))
                    m.face(colour, pts, reverse=side < 0)
                    m.face(WOOD, pts, reverse=side > 0)
        for i, mat in enumerate((INDIGO, RED, SAFFRON)):
            with m.place((i*1.04-1.11, 1.846, 1.371)):
                weave(m, mat, .922, 1.337-.273*(i % 2), 3, far)
    return m


def oriel(far):
    m = Part()
    # Built around the manor's three existing upper windows. The balcony
    # is an open loggia, so the old stone lattice remains visible inside.
    with m.place((0, 3.81, 3.139)):
        m.box(ROSE, (0, .071, 0), (5.357, .171, 1.264), bevel=.074)
        m.box(CREAM, (0, .169, .02), (5.446, .077, 1.316))
        m.box(SAND, (0, 2.49, 0), (5.453, .157, 1.363))
        m.box(ROOF, (0, 2.62, .053), (5.699, .136, 1.626), bevel=.085)
        for i in (-1.5, -.5, .5, 1.5):
            x = i*1.628
            m.profile(CREAM, x, .437, [(.29, .136), (.6, .081), (1.91, .083), (2.49, .154)],
                      5 if far else 10)
            if not far:
                m.profile(BRONZE, x, .437, [(1.966, .112), (2.048, .123), (2.141, .151)], 8)
                urn(m, x, 2.669, .588, .346, True)
        for j in (-1, 0, 1):
            with m.place((j*1.628, 0, .44)):
                arch(m, 1.61, 1.847, .415, .221, SAND, 1 if far else 5)
                m.box(FRIEZE, (0, .589, .055), (1.49, .289, .107), repeat=2)
                if not far:
                    flower(m, (0, .587, .146), .18, 8)
        m.box(CREAM, (0, .768, .472), (5.122, .072, .242))
    return m


def parts():
    shapes = {"Dyer": lambda far: stall("Dyer", far),
              "Copper": lambda far: stall("Copper", far),
              "Spice": lambda far: stall("Spice", far),
              "Loggia": oriel, "Loom": terrace}
    return {key+("Far" if far else ""): make(far)
            for key, make in shapes.items() for far in (False, True)}
