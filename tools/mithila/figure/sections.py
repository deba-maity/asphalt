"""Anatomical sections through the actual skinned triangles.

The model uses a horizontal arm rest pose. Intersect the surface, rather
than guessing size from the nearest convenient ring of vertices.
"""
from study import (np, Source, Surface, ART, original, parts, head_name, body_name,
                   wardrobe, unit, WORK)
import argparse
import json


def section(triangles, axis, level):
    # Half-open crossings avoid counting a section edge twice.
    d = triangles[:, :, axis] - level
    crossing = (d.min(1) <= 0.) & (d.max(1) > 0.)
    tri = triangles[crossing]
    a, b = tri, tri[:, [1, 2, 0]]
    da = d[crossing]
    db = da[:, [1, 2, 0]]
    intersects = (da > .0) != (db > .0)
    hit = a[intersects] + (b[intersects]-a[intersects]) * (
        da[intersects]/(da[intersects]-db[intersects]))[:, None]
    return hit.reshape(-1, 2, 3)


def measure(lines):
    a, b = lines.transpose(1, 0, 2)
    perimeter = np.linalg.norm(b-a, axis=1).sum()
    points = lines.reshape(-1, 3)
    return np.r_[perimeter, points.min(0), points.max(0)]


def study(geo, spec):
    tri = geo.p[geo.tri].astype(float)*1000.
    rows = {}
    for key, axis, height, mask in spec:
        lines = section(tri, axis, height)
        pick = mask(*lines.mean(1).T)
        if np.any(pick):
            rows[key] = measure(lines[pick])
    return rows


def arm(x, y, z):
    return y > 1295.


def leg(x, y, z):
    return (x > 0.) & (x < 287.)


def trunk(x, y, z):
    return abs(x) < 216.


def body_samples():
    return ([(f'arm{x}', 0, x, arm) for x in (296,320,350,375,400,425,450,480,512,
                                                550,570,600,640,670,700,719,736)] +
            [(f'trunk{y}', 1, y, trunk) for y in (1000,1080,1160,1210,1250,1300,1330,
                                                   1360,1430,1490,1520,1550,1590)] +
            [(f'leg{y}', 1, y, leg) for y in (896,740,600,555,470,420,360,295,238,186,148)])


def face_samples():
    return [(f'face{h}', 1, h, lambda x, y, z: (z > 25.) & (abs(x) < 74.))
            for h in range(-15, 101, 5)]


def measurements(role, before=True, face=False):
    name = head_name(role) if face else body_name(wardrobe(role)[0])
    src = Source(original(name) if before else ART/name)
    primitive = next(parts(src))[1] if face else dict(parts(src))['Skin']
    return study(Surface.read(src, primitive), face_samples() if face else body_samples())


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('role')
    parser.add_argument('--face', action='store_true')
    parser.add_argument('--compare', action='store_true')
    args = parser.parse_args()
    prior = measurements(args.role, True, args.face)
    current = measurements(args.role, False, args.face) if args.compare else {}
    for key, row in prior.items():
        if key in current:
            after = current[key]
            print('%-10s %5.1f %5.1f %+5.1f%%' % (key, row[0], after[0], (after[0]/row[0]-1)*100.),
                  np.rint(row[4:]-row[1:4]).astype(int), np.rint(after[4:]-after[1:4]).astype(int))
        else:
            print('%-10s' % key, np.rint(row).astype(int))
    if current:
        (WORK/(args.role+('-jaw' if args.face else '-body')+'.json')).write_text(
            json.dumps({k: [before.round(3).tolist(), current[k].round(3).tolist()]
                        for k, before in prior.items() if k in current}, indent=1))
