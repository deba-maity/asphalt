"""Swept and embossed relief on ornamental metalwork."""
from math import cos, pi, sin, tau

from mesh import add, cross, mul, sub, unit
from palace import BRONZE


def facets(m, center, size, paint, sides=12, stacks=8):
    """Elliptical repoussé work, heavily tapered towards the plate."""
    def point(i, j):
        a, b = tau*i/sides, pi*j/stacks
        return (center[0]+size[0]*sin(a)*sin(b), center[1]-size[1]*cos(b),
                center[2]+size[2]*cos(a)*sin(b))
    def normal(i, j):
        return unit(tuple((v-c)/s**2 for v, c, s in zip(point(i, j), center, size)))
    for i in range(sides):
        for j in range(stacks):
            uv = [(i, j), (i+1, j), (i+1, j+1), (i, j+1)]
            if j == 0:
                uv.pop(1)
            if j == stacks-1:
                uv.pop()
            m.face(paint, [point(*p) for p in uv], normals=[normal(*p) for p in uv],
                   shade=[.691+.309*p[1]/stacks for p in uv])


def sweep(m, path, paint, sides=12, stripes=False):
    """Continuous, parallel sections along a curved, tapered relief."""
    rows = []
    for i, p in enumerate(path):
        lo, hi = path[max(0, i-1)], path[min(len(path)-1, i+1)]
        along = unit(sub(hi[:3], lo[:3]))
        axis = unit(cross(along, (0, 0, 1)))
        forward = cross(axis, along)
        row = []
        for j in range(sides):
            a = tau*j/sides
            radial = add(mul(axis, sin(a)), mul(forward, cos(a)))
            row.append((add(p[:3], mul(radial, p[3])), radial))
        rows.append(row)
    for i, (low, high) in enumerate(zip(rows, rows[1:])):
        for j in range(sides):
            cells = [low[j-1], low[j], high[j], high[j-1]]
            key = BRONZE if stripes and j % 3 == 0 else paint
            m.face(key, [v for v, n in cells], normals=[n for v, n in cells],
                   shade=(.76, .791, 1., .97))
