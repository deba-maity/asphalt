"""Small glTF writer for Dandaka's articulated animals and hand-held props.

Positions use +Y up, +Z forward in metres. Surface colours are artist sRGB
converted to linear on export. UV0 is available to the surface shader.
"""
from __future__ import annotations
import json
import math
import struct
from pathlib import Path

import numpy as np

ART = Path(__file__).resolve().parents[3] / "ramayana/mithila/space/dandaka"
TAU = math.tau
V = lambda x, y, z: np.array([x, y, z], dtype=float)
X, Y, Z = np.eye(3)
O = V(0, 0, 0)


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1.e-11)


def rgb(value):
    if isinstance(value, str):
        return np.array([int(value[i:i+2], 16) for i in (0, 2, 4)]) / 255.
    return np.array(value, dtype=float)


def frame(axis, hint=Y):
    normal = unit(axis)
    if abs(normal @ hint) > .965:
        hint = X if abs(normal @ X) < .96 else Z
    side = unit(np.cross(hint, normal))
    return side, np.cross(normal, side)


def curve(points, steps=6):
    """Cubic interpolation passing through every sculpted ring."""
    points = np.array(points)
    support = np.vstack((points[0], points, points[-1]))
    p, q, r, s = [support[i:i + len(points)-1, None] for i in range(4)]
    u = np.linspace(0., 1., steps, endpoint=False)[None, :, None]
    surface = q + .5*u*(r-p + u*(2*p-5*q+4*r-s + u*(3*(q-r)+s-p)))
    return np.vstack((surface.reshape((-1, points.shape[-1])), points[-1]))


class Mesh:
    def __init__(self, name, relative=O, parent=None, morph=""):
        self.name, self.parent, self.relative, self.morph = name, parent, relative, morph
        self.verts, self.colors, self.uv, self.indices, self.alternative = [], [], [], [], []

    def sheet(self, pos, color, uv=(2., 0.), alternate=None, reverse=False, wrap=False):
        base = len(self.verts)
        pos = np.asarray(pos)
        m, n = pos.shape[:2]
        self.verts.extend(pos.reshape(-1, 3))
        if self.morph:
            self.alternative.extend((pos if alternate is None else alternate).reshape(-1, 3))
        self.colors.extend(np.broadcast_to(rgb(color), pos.shape).reshape(-1, 3))
        self.uv.extend(np.broadcast_to(uv, (m, n, 2)).reshape(-1, 2))
        for y in range(m-1):
            for x in range(n if wrap else n-1):
                a = base+y*n+x
                b = base+y*n+(x+1) % n
                if reverse:
                    self.indices.extend(((a,b,b+n), (a,b+n,a+n)))
                else:
                    self.indices.extend(((a,b+n,b), (a,a+n,b+n)))

    def oval(self, center, radius, color, segments=12, axis=Z, hint=Y, uv=(2.,0.)):
        across, up = frame(axis, hint)
        lon = np.linspace(0.,TAU,segments*2, endpoint=False)[None,:,None]
        lat = np.linspace(-1.57,1.57,segments+1)[:,None,None]
        p = (np.cos(lon)*across*radius[0] + np.sin(lon)*up*radius[1])*np.cos(lat)
        self.sheet(center+p+np.sin(lat)*unit(axis)*radius[2],color,uv,reverse=True,wrap=True)

    def pipe(self, knots, color, steps=4, segments=12, hint=Y, uv=(2.,0.)):
        """Loft elliptical cross sections along a path."""
        spline = curve(knots, steps)
        p = spline[:,:3]
        tangent = unit(np.gradient(p, axis=0))
        across = unit(np.cross(hint, tangent))
        up = np.cross(tangent, across)
        lon = np.linspace(0., TAU, segments, endpoint=False)[None,:,None]
        surface = p[:,None] + (across*spline[:,3:4])[:,None]*np.cos(lon) + (up*spline[:,-1:])[:,None]*np.sin(lon)
        if callable(color):
            color = color(np.linspace(0.,1.,len(p))[:,None,None])
        self.sheet(surface, color, uv, wrap=True)


def normals(vertices, faces):
    a, b, c = vertices[faces].transpose(1,0,2)
    n = np.cross(b-a,c-a)
    answer = np.zeros_like(vertices)
    for j in range(3):
        np.add.at(answer, faces[:,j], n)
    answer[np.linalg.norm(answer,axis=1)<1e-11] = Y
    return unit(answer)


def write(name, parts):
    payload = bytearray()
    doc = dict(asset={"version":"2.0", "generator":"Dandaka"}, scenes=[{"nodes":[]}], scene=0,
               meshes=[], nodes=[], bufferViews=[], accessors=[], materials=[{"name":"Tint","doubleSided":True}])

    def accessor(array, kind, dtype="<f4", bounds=False):
        a = np.ascontiguousarray(array, dtype=dtype)
        view = dict(buffer=0, byteOffset=len(payload), byteLength=a.nbytes)
        acc = dict(bufferView=len(doc["bufferViews"]), componentType={"<f4":5126,"<u2":5123,"<u4":5125}[dtype],
                   count=len(a), type=kind)
        if bounds:
            acc.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
        payload.extend(a.tobytes())
        payload.extend(bytes(-len(payload)%4))
        doc["bufferViews"].append(view)
        doc["accessors"].append(acc)
        return len(doc["accessors"])-1

    faces = 0
    for index, item in enumerate(parts):
        node = {"name":item.name,"translation":item.relative.tolist()}
        if item.parent:
            doc["nodes"][parts.index(item.parent)].setdefault("children",[]).append(index)
        else:
            doc["scenes"][0]["nodes"].append(index)
        doc["nodes"].append(node)
        if not item.verts:
            continue
        points = np.array(item.verts)
        ids = np.array(item.indices)
        faces += len(ids)
        n = normals(points, ids)
        cols = ((np.clip(item.colors,0.,1.)+.055)/1.055)**2.4
        prim = {"attributes":{"POSITION":accessor(points,"VEC3",bounds=True),"NORMAL":accessor(n,"VEC3"),
                               "COLOR_0":accessor(cols,"VEC3"),"TEXCOORD_0":accessor(item.uv,"VEC2")},
                "indices":accessor(ids.ravel(),"SCALAR","<u2" if len(points)<65536 else "<u4"),"material":0}
        mesh = {"name":item.name,"primitives":[prim]}
        if item.morph:
            opened = np.array(item.alternative)
            mesh.update(weights=[0.],extras={"targetNames":[item.morph]})
            prim["targets"] = [{"POSITION":accessor(opened-points,"VEC3",bounds=True),
                                "NORMAL":accessor(normals(opened,ids)-n,"VEC3")}]
        node["mesh"] = len(doc["meshes"])
        doc["meshes"].append(mesh)
    doc["buffers"]=[{"byteLength":len(payload)}]
    header = json.dumps(doc, separators=(",",":")).encode()
    header += b" "*(-len(header)%4)
    with (ART / (name+".glb")).open("wb") as out:
        out.write(struct.pack("<4sIII4s", b"glTF", 2, 28+len(header)+len(payload),len(header),b"JSON"))
        out.write(header)
        out.write(struct.pack("<I4s",len(payload),b"BIN\x00"))
        out.write(payload)
    print(name,faces,"triangles",len(payload)//1024,"KiB")
