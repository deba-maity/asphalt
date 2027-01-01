"""The last two thresholds visible through the river gate in Mithila.

The shell and its reflection come from groves/videha.gd. Keep the
unchanged river skyline, adding depth at the head of the approach.
"""
from mesh import Part
import stone_walk
from palace import (BRONZE, CREAM, FRIEZE, GOLD, RED, ROSE, SHADE, WOOD,
                    arch, flower, hanging, shaft, urn)
from regalia import arch_band, drop

ENAMEL = ("17636b", 4)
LACQUER = ("80271e", 3)
CARVED = ("be7441", 1)


def inner(m):
    # An offset door remains visible even when looking through the right
    # opening. Each half swings back slightly into the dark inner porch.
    with m.place((.36, .0, -2.383)):
        m.box(SHADE, (0., 1.368, -.193), (3.241, 2.791, .13))
        m.box(ROSE, (0., .143, .034), (3.564, .332, 1.131), bevel=.051)
        m.box(CREAM, (0., .334, .021), (3.463, .117, .901), bevel=.037)
        for side in (-1, 1):
            x = side*1.459
            shaft(m, x, .178, 3.579, .216)
            with m.place((1.314*side, .384, .0), side*.344):
                m.box(LACQUER, (-.561*side, 1.197, .0), (1.181, 2.428, .164), bevel=.031)
                for j in range(3):
                    y = .396+j*.779
                    m.box(WOOD, (-.561*side, y, .079), (.954, .656, .063))
                    m.box(BRONZE, (-.561*side, y-.332, .123), (1.16, .046, .052))
                    flower(m, (-.561*side, y, .112), .249, 8, True)
                m.branch(GOLD, (-.878*side, 1.174, .134), (-.878*side, 1.174, .264),
                         .147, .079, 9, caps=True)
        with m.place((0., 0., .022)):
            arch(m, 2.934, 2.543, .86, .397, BRONZE, 7)
        m.box(FRIEZE, (0., 3.628, .167), (3.755, .216, .78), repeat=4)
        m.box(ENAMEL, (0., 3.804, .207), (4.126, .213, .931), bevel=.067)


def approach():
    m = Part()
    inner(m)
    # Continue the top step over the portico and return the jambs to
    # the masonry. The upper opening is backed by a recessed grille.
    m.box(ROSE, (.0, -.179, -.493), (6.167, .923, 4.203), bevel=.057)
    m.box(CREAM, (.0, .272, -.236), (5.987, .101, 3.619), bevel=.026)
    m.box(SHADE, (.36, 2.926, -2.594), (3.317, 1.542, .176))
    m.box(FRIEZE, (.36, 2.958, -2.49), (2.479, .413, .079), repeat=5)
    for side in (-1, 1):
        m.box(ROSE, (side*2.243, 1.606, -2.462), (1.932, 3.031, .338))
        m.box(ROSE, (side*2.873, 1.937, -1.084), (.441, 4.022, 2.856))
        m.box(FRIEZE, (side*2.499, .597, -2.21), (1.391, .407, .254))
        with m.place((side*2.452, .0, -1.524), scale=.697):
            urn(m, .0, .437, .0, 1.416)
    # Both sides of the original entrance have a 0.71 m jamb. Wrap
    # them without changing the width of the steps in front.
    for side in (-1, 1):
        x = side*2.97
        m.box(ROSE, (x, .657, 1.657), (1.046, .711, 2.659), bevel=.044)
        m.box(FRIEZE, (x, 1.12, 1.723), (1., .251, 2.679))
        shaft(m, x, 2.722, 4.396, .311)
        shaft(m, x, .267, 4.364, .294)
        for i in range(5):
            k = 4-i
            y = .197-.049*k
            z = 1.933+k*.68
            m.box(ROSE, (side*2.919, y+.163, z), (.503, .441, .691), bevel=.058)
            m.box(GOLD, (side*2.919, y+.392, z), (.572, .057, .701))
            if i in (0, 2):urn(m, side*2.919, y+.416, z, .578)
        with m.place((side*3.811, 3.116, 3.946)):
            hanging(m, RED, .767, 1.594)
        for j in range(7):
            col = side*(3.89+2.43*j)
            for h in (.66, 2.701):
                m.box(BRONZE, (col, h, 3.806), (1.512, .086, .143))
            m.box(CARVED, (col, 1.671, 3.836), (1.021, 1.677, .071))
            m.box(ENAMEL, (col, 1.699, 3.903), (.651, .873, .087), bevel=.093)
            flower(m, (col, 1.698, 3.984), .396, 8, True)
    # A dark reveal under the horizontal beam and a pierced upper rail.
    with m.place((0., 0., 2.316)):
        arch(m, 5.547, 3.176, 1.149, .698, ROSE, 9)
    for z in (2.718, .102):
        m.box(WOOD, (0., 4.442, z), (7.69, .189, .293))
        m.box(FRIEZE, (0., 4.637, z), (7.819, .242, .411), repeat=9)
        m.box(GOLD, (0., 4.766, z), (7.984, .091, .481))
    for j in range(-5, 6):
        drop(m, j*.643, 4.421, 2.953, .341+.038*j*j, .166 if j else .23)
    with m.place((0., 5.018, 1.649)):
        path = [(i*.241, 1.18*(1.-(i/12.)**2)**.68) for i in range(-12, 13)]
        arch_band(m, path, .164, .226, ENAMEL)
        for j in range(-5, 6):
            y = 1.196*(1.-(j/6.)**2)**.68
            m.profile(BRONZE, j*.482, .016, [(-.038, .077), (y, .07)], 8)
        flower(m, (.0, .68, .243), .598, 14, True)
    return m


def parts():
    return {"RiverEntry": approach(), "WaterElephant": stone_walk.statue(),
            "StoneApproach": stone_walk.walk(), "GateFlowers": stone_walk.basin()}
