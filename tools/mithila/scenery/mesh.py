"""Small offline mesh workshop. Metres, Y up, front towards positive Z.

Every named part is a single indexed surface. Colour carries local pigment
and a material number, so a whole balcony can share a draw with its inlay.
"""
from contextlib import contextmanager
from functools import lru_cache
from math import cos, sin, sqrt, tau
import json
import struct


def add(a, b):
    return a[0]+b[0], a[1]+b[1], a[2]+b[2]


def sub(a, b):
    return a[0]-b[0], a[1]-b[1], a[2]-b[2]


def mul(v, k):
    return v[0]*k, v[1]*k, v[2]*k


def cross(a, b):
    x, y, z = a
    u, v, w = b
    return y*w-z*v, z*u-x*w, x*v-y*u


def unit(v):
    # Keep the order of operations identical in Blender and Python 3.12+.
    # Different floating-point sum() implementations change vertex welding.
    x, y, z = v
    size = sqrt(x*x+y*y+z*z)
    if size < 1e-9:
        raise ValueError(f'Zero length vector {v}')
    return mul(v, 1/size)


@lru_cache(None)
def pigment(paint):
    # The tree atlas uses its own four channels for light, wind and species.
    if len(paint) == 4:
        return paint
    # Match the unshaded street meshes. The colour attribute is data,
    # sampled directly by the scenery shader at each vertex.
    rgb, slot = paint
    return *(n/255 for n in bytes.fromhex(rgb)), (slot*16+6)/255


def tint(paint, value):
    return (''.join(f'{min(255, round(n*value)):02x}' for n in bytes.fromhex(paint[0])), paint[1])


class Part:
    def __init__(self):
        self.origin = (0, 0, 0)
        self.yaw = 0
        self.scale = 1
        self.vertices = {}
        self.triangles = []

    def turn(self, p):
        c, s = cos(self.yaw), sin(self.yaw)
        x, y, z = p
        return c*x+s*z, y, c*z-s*x

    def transform(self, p):
        return add(self.origin, mul(self.turn(p), self.scale))

    @contextmanager
    def place(self, origin=(0, 0, 0), yaw=0, scale=1):
        saved = self.origin, self.yaw, self.scale
        self.origin = self.transform(origin)
        self.yaw += yaw
        self.scale *= scale
        try:
            yield self
        finally:
            self.origin, self.yaw, self.scale = saved

    def face(self, paint, points, uv=None, normals=None, shade=None, reverse=False):
        # Reject degenerate faces during authoring, before the engine importer.
        normal = unit(cross(sub(points[1], points[0]), sub(points[2], points[0])))
        if len(points) == 4:
            unit(cross(sub(points[2], points[0]), sub(points[3], points[0])))
        base = pigment(paint)
        polygon = []
        for j, point in enumerate(points):
            n = self.turn(normals[j] if normals else normal)
            pos = self.transform(point)
            if uv:
                tex = uv[j]
            elif abs(n[1]) > .68:
                tex = (pos[0], pos[2])
            else:
                tex = (pos[0] if abs(n[2]) > abs(n[0]) else pos[2], -pos[1])
            colour = base
            if shade:
                colour = *(min(1., k*shade[j]) for k in base[:3]), base[3]
            v = (*pos, *mul(n, -1 if reverse else 1), *tex, *colour)
            polygon.append(self.vertices.setdefault(v, len(self.vertices)))
        if reverse:
            polygon.reverse()
        for i in range(1, len(polygon)-1):
            self.triangles.extend((polygon[0], polygon[i], polygon[i+1]))

    def box(self, paint, p, size, *, repeat=None, upper=1., lower=.76, bevel=0):
        x, y, z = p
        w, h, d = (i*.5 for i in size)
        ring = [(-w, d), (w, d), (w, -d), (-w, -d)]
        if bevel:
            r = min(w*.84, d*.84, bevel)
            ring = [(-w+r, d), (w-r, d), (w, d-r), (w, -d+r),
                    (w-r, -d), (-w+r, -d), (-w, -d+r), (-w, d-r)]
        a = [(x+i, y-h, z+j) for i, j in ring]
        b = [(x+i, y+h, z+j) for i, j in ring]
        for i in range(len(a)):
            j = (i+1) % len(a)
            uv = None
            if repeat and (not bevel or i % 2 == 0):
                k = repeat if i % (4 if bevel else 2) == 0 else repeat*d/w
                uv = [(0, 1), (k, 1), (k, 0), (0, 0)]
            self.face(paint, [a[i], a[j], b[j], b[i]], uv, shade=(lower, lower, upper, upper))
        if bevel:
            for i in range(len(a)):
                j = (i+1) % len(a)
                self.face(paint, [(x, y+h, z), b[i], b[j]])
                self.face(paint, [(x, y-h, z), a[j], a[i]])
        else:
            self.face(paint, b)
            self.face(paint, a, reverse=True)

    def profile(self, paint, x, z, rings, count=12, *, repeat=1, flutes=0, phase=0, caps=False):
        # Rings are (height, radius[, exposure]). A change in the profile
        # leaves a crisp lip, while normals flow around the circumference.
        def radial(i):
            a = i*tau/count + phase
            return sin(a), 0, cos(a)

        axis = [radial(i) for i in range(count)]
        points = [[add((x, row[0], z), mul(ray, row[1]*(1-flutes*(j % 2))))
                   for j, ray in enumerate(axis)] for row in rings]
        for step, (low, high) in enumerate(zip(rings, rings[1:])):
            rise = high[0]-low[0]
            run = high[1]-low[1]
            normals = [unit((ray[0]*rise, -run, ray[2]*rise)) for ray in axis]
            a, b = points[step:step+2]
            lo = low[2] if len(low) > 2 else .84
            hi = high[2] if len(high) > 2 else 1.
            for i in range(count):
                j = (i+1) % count
                u, v = i*repeat/count, (i+1)*repeat/count
                uv = ((u, 1), (v, 1), (v, 0), (u, 0))
                ns = None if flutes else (normals[i], normals[j], normals[j], normals[i])
                self.face(paint, (a[i], a[j], b[j], b[i]), uv, ns, (lo, lo, hi, hi))
        if caps:
            for end in (0, -1):
                for i in range(count):
                    j = (i+1) % count
                    self.face(paint, [(x, rings[end][0], z), points[end][i], points[end][j]], reverse=end == 0)

    def branch(self, paint, a, b, r, r2=None, sides=6, *, caps=False):
        # A timber, rope or stalk between arbitrary points.
        axis = unit(sub(b, a))
        ex = unit(cross((1, 0, 0) if abs(axis[0]) < .9 else (0, 1, 0), axis))
        ez = cross(ex, axis)
        rad = [add(mul(ex, sin(tau*i/sides)), mul(ez, cos(tau*i/sides))) for i in range(sides)]
        lo = [add(a, mul(v, r)) for v in rad]
        hi = [add(b, mul(v, r2 if r2 is not None else r)) for v in rad]
        for i in range(sides):
            j = (i+1) % sides
            self.face(paint, (lo[i], lo[j], hi[j], hi[i]), normals=(rad[i], rad[j], rad[j], rad[i]))
            if caps:
                self.face(paint, (a, lo[j], lo[i]))
                self.face(paint, (b, hi[i], hi[j]))


def write_glb(parts):
    import illumination
    data = bytearray()
    views, access, meshes, nodes = [], [], [], []

    def stream(records, fmt, kind, component):
        columns = struct.Struct('<'+fmt)
        offset = len(data)
        for row in records:
            data.extend(columns.pack(*row))
        views.append(dict(buffer=0, byteOffset=offset, byteLength=len(data)-offset))
        data.extend(bytes(-len(data) % 4))
        item = dict(bufferView=len(views)-1, count=len(records), type=kind, componentType=component)
        if kind == 'VEC3' and fmt == '3f' and len(access) % 5 == 0:
            # Bounds rounded to the actual float32 payload.
            coords = list(columns.iter_unpack(data[offset:]))
            item.update(min=list(map(min, zip(*coords))), max=list(map(max, zip(*coords))))
        access.append(item)
        return len(access)-1

    for name, part in parts.items():
        if not part.triangles or len(part.vertices) > 65535:
            raise ValueError(f'{name} needs 1..65535 vertices, got {len(part.vertices)}')
        light = illumination.load(name, part)
        attrs = {}
        for attr, start, n in [('POSITION', 0, 3), ('NORMAL', 3, 3), ('TEXCOORD_0', 6, 2), ('COLOR_0', 8, 4)]:
            if attr == 'COLOR_0' and light is not None:
                values = list(illumination.colours(part, light))
            else:
                values = [v[start:start+n] for v in part.vertices]
            attrs[attr] = stream(values, f'{n}f', f'VEC{n}', 5126)
        indices = stream([(i,) for i in part.triangles], 'H', 'SCALAR', 5123)
        nodes.append(dict(name=name, mesh=len(meshes)))
        meshes.append(dict(name=name, primitives=[dict(attributes=attrs, indices=indices)]))
    meta = dict(asset=dict(version='2.0', generator='Ramayana scenery'),
                scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes,
                buffers=[dict(byteLength=len(data))], bufferViews=views, accessors=access)
    header = json.dumps(meta, allow_nan=False, separators=(',', ':')).encode()
    header += b' '*(-len(header) % 4)
    return (struct.pack('<4sIII4s', b'glTF', 2, 28+len(header)+len(data), len(header), b'JSON') +
            header + struct.pack('<I4s', len(data), b'BIN') + data)
