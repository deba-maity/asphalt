"""Rest-space surface sampling and soft directional visibility for Mithila.

Run with NumPy, SciPy, Pillow and embreex 4.4. The ray tracer is only an
offline art tool. The player reads a small texture, including on WebGL.
"""
from pathlib import Path
from dataclasses import dataclass
from hashlib import sha256
from copy import deepcopy
import sys
import os

TOOLS = Path(__file__).resolve().parents[2]
CACHE = TOOLS / 'cache/cast16'
CACHE.mkdir(parents=True, exist_ok=True)
sys.path[:0] = [str(TOOLS), str(TOOLS/'mithila'), str(TOOLS/'mithila/river'),
                str(TOOLS/'cache/ch123-numerics'), str(CACHE/'python')]

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image
from compile_performance_assets import Source, Builder, ROOT
from bake_ramayana_court_fit import compact_body

ART = ROOT / 'ramayana/mithila/space/art'
ACTORS = ROOT / 'ramayana/actors'
PIVOT = np.array([0.0, 1.64, -0.01], np.float32)


def smooth(x, a, b):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def unit(x):
    return x / np.maximum(np.linalg.norm(x, axis=-1, keepdims=True), 1e-12)


def dot(a, b):
    return (a*b).sum(axis=-1)


def mix(a, b, t):
    return a + (b-a) * np.asarray(t)[..., None]


def norm_bytes(a):
    return np.ascontiguousarray(a, dtype='<f4').tobytes()


def copy_scene(src):
    b = Builder()
    b.doc = deepcopy(src.doc)
    b.binary = bytearray(src.buffers[0])
    return b


def reader(builder):
    obj = object.__new__(Source)
    obj.doc, obj.buffers = builder.doc, [builder.binary]
    return obj


def save(b, path):
    compact_body(b)
    b.doc['asset']['generator'] = 'Mithila portrait atelier'
    b.write(path)


def parts(source):
    for mesh in source.doc['meshes']:
        for pr in mesh['primitives']:
            label = source.doc['materials'][pr['material']]['name'] if 'material' in pr else 'Portrait'
            yield label, pr


@dataclass
class Surface:
    p: np.ndarray
    n: np.ndarray
    uv: np.ndarray
    tri: np.ndarray

    @classmethod
    def read(cls, src, primitive):
        attr = primitive['attributes']
        p = src.array(attr['POSITION'])
        n = src.array(attr['NORMAL'])
        uv = src.array(attr['TEXCOORD_0']) if 'TEXCOORD_0' in attr else np.zeros((len(p),2))
        return cls(p, n, uv, src.array(primitive['indices']).reshape(-1,3).astype(np.int32))

    def cloud(self, shift=0.):
        return np.ascontiguousarray((self.p + shift)[self.tri], dtype='f')


class Atlas:
    """Rasterize an attribute once, use its barycentric coordinates for all bakes."""
    def __init__(self, surface, size, keep=None):
        w, h = (size, size) if isinstance(size,int) else size
        self.shape = h, w
        self.surface = surface
        field = np.full(self.shape, -1, dtype=np.int32)
        fractions = np.zeros((*self.shape, 3), dtype=np.float32)
        uv = surface.uv.astype(np.float64) * [w,h] - .5
        for i, ids in enumerate(surface.tri):
            if keep is not None and not keep[i]:
                continue
            tri = uv[ids]
            x0, y0 = np.maximum(np.ceil(tri.min(0)).astype(int), 0)
            x1, y1 = np.minimum(np.floor(tri.max(0)).astype(int)+1, [w,h])
            if x0 >= x1 or y0 >= y1:
                continue
            (ax, ay), (bx, by) = tri[1:] - tri[0]
            det = ax*by - bx*ay
            if abs(det)<1.e-10:
                continue
            y, x = np.ogrid[y0:y1,x0:x1]
            dx, dy = x-tri[0,0], y-tri[0,1]
            u, v = (by*dx-bx*dy)/det, (ax*dy-ay*dx)/det
            inside = (u>=-1e-6)&(v>=-1e-6)&(u+v<=1.000001)
            weights = fractions[y0:y1,x0:x1]
            weights[inside] = np.stack((1.-u-v,u,v),axis=-1)[inside]
            field[y0:y1,x0:x1][inside] = i
        self.used = field>=0
        self.index = np.where(self.used)
        self.ids = surface.tri[field[self.used]]
        self.w = fractions[self.used]
        self.p = self.interpolate(surface.p)
        self.n = unit(self.interpolate(surface.n))
        a,b,c = surface.p[self.ids].transpose(1,0,2)
        self.geometric = unit(np.cross(b-a,c-a))
        self.geometric[dot(self.n,self.geometric)<0] *= -1.
        self._distance = None

    def interpolate(self, data):
        return np.einsum('ij,ij...->i...',self.w,data[self.ids])

    def raster(self, data, padding=12, background=0.):
        out = np.full((*self.shape, *data.shape[1:]), background, dtype=data.dtype)
        out[self.used] = data
        if padding:
            if self._distance is None:
                self._distance = distance_transform_edt(~self.used,return_indices=True)
            dist, nearby = self._distance
            gutter = (~self.used) & (dist<=padding)
            out[gutter] = out[nearby[0,gutter],nearby[1,gutter]]
        return out

    def blur(self, samples, sigma):
        radius = (sigma,sigma) + (0,)*(samples.ndim-1)
        return gaussian_filter(self.raster(samples, int(3*sigma+2)), radius)[self.used]


class Tracer:
    """Trace stratified rays against an assembly of skinned meshes in one fixed pose."""
    def __init__(self, triangles):
        from embreex.rtcore_scene import EmbreeScene
        from embreex.mesh_construction import TriangleMesh
        self.scene = EmbreeScene()
        self.soups = np.ascontiguousarray(triangles, dtype='f')
        self.mesh = TriangleMesh(self.scene, self.soups)

    def first(self, origins, directions, limit=.24):
        return self.scene.run(np.ascontiguousarray(origins,dtype='f'),
                              np.ascontiguousarray(directions,dtype='f'),
                              dists=float(limit),query='DISTANCE')

    def irradiance(self, p, n, count, reach=.18, seed=541, cache=True, lift=.00020):
        """Cosine-weighted accessibility, first angular moment and short-range cavity.

        Neutral form only. Return directional visibility relative to the unoccluded
        normal, so animated normals are still free to deform in the engine.
        """
        name = sha256(str((count,reach,seed,lift,'transfer-2')).encode())
        if cache:
            for arr in (self.soups,p,n):
                name.update(norm_bytes(arr))
            path = CACHE / ('transfer-'+name.hexdigest()[:25]+'.npy')
            if path.exists():
                return np.load(path)
        result = np.empty((len(p),5), np.float32)
        rng = np.random.default_rng(seed)
        i = np.arange(count,dtype='f')
        phi = np.remainder(i*.61803398875,1.)*np.float32(2*np.pi)
        q = (i+.5)/count
        u, v, z = np.cos(phi)*np.sqrt(q), np.sin(phi)*np.sqrt(q), np.sqrt(1.-q)
        batch = max(1, 196608//count)
        for lo in range(0,len(p),batch):
            hi = min(lo+batch,len(p))
            a = np.asarray(n[lo:hi],dtype='f')
            direction = np.zeros_like(a)
            direction[:,1] = 1.
            direction[np.abs(a[:,1])>.9] = (1.,0.,0.)
            x = unit(np.cross(a,direction))
            y = np.cross(a,x)
            twist = rng.uniform(0.,2*np.pi,(len(a),1)).astype('f')
            c,s = np.cos(twist),np.sin(twist)
            t,b = x*c+y*s, y*c-x*s
            rays = t[:,None]*u[None,:,None]+b[:,None]*v[None,:,None]+a[:,None]*z[None,:,None]
            origins = np.repeat(p[lo:hi]+lift*a,count,axis=0)
            dist = self.first(origins,rays.reshape(-1,3),reach).reshape(-1,count)
            # Treat distant geometry as a soft occluder rather than discolouring a
            # whole cheek when a lock or shoulder moves a few centimetres.
            access = smooth(dist,0.,reach)
            moment = np.einsum('ij,ijk->ik',access,rays) / count
            result[lo:hi,0] = access.mean(1)
            result[lo:hi,1:4] = moment - (2./3.)*a * result[lo:hi,:1]
            result[lo:hi,4] = smooth(dist,0.,reach*.155).mean(1)
        if cache:
            np.save(path,result)
        return result
