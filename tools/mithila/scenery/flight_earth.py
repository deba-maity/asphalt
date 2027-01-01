"""Continuous relief and rooted vegetation for the five high return views.

The grid follows the actual landing and observation coordinates. The same
mathematical terraces carry both the paths and their architectural anchors.
UVs store a footpath mask and the distance to the nearest shadow caster.
"""
from math import sin, cos, tau
from random import Random

from mesh import Part, add, sub, mul, unit


MOSS = ('4f7043', 11)
TIMBER = ('6f482e', 3)


def band(x, a, b):
    u = max(0., min(1., (x-a)/(b-a)))
    return u*u*(3.-2.*u)


def cap(x, z, u, v, w, h, fade=.53):
    """An oval terrace with a flat interior and a sloping skirt."""
    r = ((x-u)/w)**2+((z-v)/h)**2
    return band(r, 1., fade*fade)


def strata(x, z):
    s = .54*sin(.481*x+.12*z)+.39*cos(.441*z+.215*x)
    return s+.22*cos(x+.93*z)+.127*sin(1.39*z-2.37*x)+.087*cos(3.42*z+.871*x)


def vertices(x0, x1, z0, z1, nx, nz, seed, height, masks=None):
    rng = Random(seed)
    dx, dz = (x1-x0)/nx, (z1-z0)/nz
    rows = []
    for j in range(nz+1):
        row = []
        for i in range(nx+1):
            x = x0+dx*(i+(rng.uniform(-.21, .21) if 0 < i < nx else 0))
            z = z1-dz*(j+(rng.uniform(-.21, .21) if 0 < j < nz else 0))
            y = height(x, z)
            if i in (0, nx) or j in (0, nz):
                y = -1.4
            p = x, y, z
            v = .318*min(dx, dz)
            n = unit((height(x-v, z)-height(x+v, z), 2*v, height(x, z-v)-height(x, z+v)))
            mask = masks(x, z) if masks else (.0, 1.)
            row.append((p, n, mask))
        rows.append(row)
    return rows


def mesh(rows):
    out = Part()
    for row, edge in zip(rows, rows[1:]):
        for a, b, d, c in zip(row, row[1:], edge, edge[1:]):
            diag = (a[0][1]-c[0][1])**2 < (b[0][1]-d[0][1])**2
            for tri in ((a, b, c), (a, c, d)) if diag else ((a, b, d), (b, c, d)):
                if max(v[0][1] for v in tri) < -.815:
                    continue
                points, normals, uv = zip(*tri)
                # Keep all terrain on one material. The fragment stage can
                # interpolate roughness, wetness and worn paths continuously.
                shade = [min(1., .807+.157*n[1]+.053*sin(.95*p[0]-.61*p[2])) for p, n in zip(points, normals)]
                out.face(('efdcbf', 0), points, normals=normals, shade=shade, uv=uv)
    return out


def shade(rows, spots):
    """Soften the footprints on an uneven surface. Project the crown a
    little north of the root, and the roof past the wall of a pavilion."""
    bins = {}
    for x, z, w, d, strength in spots:
        for i in range(int((x-w)//4), int((x+w)//4)+1):
            for j in range(int((z-d)//4), int((z+d)//4)+1):
                bins.setdefault((i, j), []).append((x, z, w, d, strength))
    for row in rows:
        for j, (p, n, (path, light)) in enumerate(row):
            x, y, z = p
            for u, v, w, d, strength in bins.get((int(x//4), int(z//4)), ()):
                r = ((x-u)/w)**2+((z-v)/d)**2
                if r < 1.:
                    light = min(light, 1.-strength*(1.-r)**2)
            row[j] = p, n, (path, light)


def stand(stems, fronds, p, radius, seed):
    """Broad crowns from overlapping leaf fans. The root penetrates the
    terrain and the first branches divide below the visible canopy."""
    x, y, z = p
    bend = .271*sin(seed*1.65)
    trunk = x+bend*radius, y+radius*(1.173+.427*cos(seed*2.149)), z+.196*radius*cos(seed*1.93)
    stems.branch(TIMBER, (x, y-.61*radius, z), trunk, .124*radius, .051*radius, 4)
    origin = add(trunk, (0, -.273*radius, 0))
    for k in range(12):
        a = k*2.401+seed*2.49
        if k % 3 == 0:
            end = add(trunk, mul((.661*sin(a), .219, .649*cos(a)), radius))
            stems.branch(TIMBER, origin, end, .064*radius, .027*radius, 3)
        spread = 1. if k < 7 else .641
        length = (1.151+.273*sin(seed*3.71+k*2.69))*radius*spread
        out = sin(a), 0, cos(a)
        side = mul((cos(a), .383*sin(k*2.1), -sin(a)), .963*radius)
        root = add(origin, mul(out, -.386*radius))
        rise = (.338 if k < 7 else 1.171)+.436*cos(k+seed*2.16)
        tip = add(add(trunk, mul(out, length)), (0, rise*radius, 0))
        half = mul(side, .591)
        normal = unit((out[0], .793, out[2]))
        paint = (.604+.156*cos(seed*.31), .723+.137*sin(2.21*k), .702, (32+(k+seed)%3)/255.)
        fronds.face(paint, (sub(root, half), add(root, half), add(tip, side), sub(tip, side)),
                    uv=((.017, .981), (.982, .981), (.982, .017), (.017, .017)),
                    normals=(normal,)*4, shade=(.478, .478, 1., 1.))


def woods(rows, seed, weight, limit):
    """Sample the authored terrain, not an independent flat plane."""
    rng = Random(seed)
    trees = [q for row in rows[1:-1] for q in row[1:-1]
             if q[0][1] > .263 and q[1][1] > .611 and q[2][0] < .21]
    rng.shuffle(trees)
    stems, fronds = Part(), Part()
    occupied = {}
    spots = []
    count = 0
    for (x, h, z), n, uv in trees:
        value = weight(x, z)
        if rng.random() > value:
            continue
        radius = rng.uniform(.573, 1.229)*min(1.74, .861+.48*value)
        cell = round(.82*x), round(.82*z)
        if cell in occupied:
            continue
        occupied[cell] = radius
        stand(stems, fronds, (x, h, z), radius, count)
        spots.append((x, z, 1.51*radius, 1.41*radius, .879))
        spots.append((x+.716*radius, z-1.167*radius, 2.11*radius, 2.69*radius, .707))
        count += 1
        if count == limit:
            break
    shade(rows, spots)
    return stems, fronds
