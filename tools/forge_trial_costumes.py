"""Geometry building blocks for fitted clothing and ornaments."""
from math import cos, pi, sin
import numpy as np



TAU = 2*pi
WOOL, HIDE, IRON, BRONZE = .05, .36, .66, .98


def unit(vector):
    return vector / max(np.linalg.norm(vector), 1e-10)


class Part:
    def __init__(self):
        self.verts = []
        self.normals = []
        self.uv = []
        self.finish = []
        self.indices = []

    def grid(self, rows, kind, sheen=.47, along=1, across=1, closed=False, outward=None):
        points = np.asarray(rows)
        height, width = points.shape[:2]
        start = len(self.verts)
        # Find winding once. Keep sculpted folds continuous across the UV seam.
        i, j = min(1, height-2), 0
        n = np.cross(points[i,j+1]-points[i,j], points[i+1,j]-points[i,j])
        if outward is None:
            outward = points[i,j] - points[i,:-1].mean(axis=0)
        reverse = np.dot(n, outward) < 0
        for r in range(height):
            for c in range(width):
                u, v = c/(width-1), r/(height-1)
                a, b = max(0,c-1), min(width-1,c+1)
                if closed and c in (0,width-1):
                    a,b = width-2,1
                tangent = points[r,b] - points[r,a]
                vertical = points[min(height-1,r+1),c] - points[max(0,r-1),c]
                self.verts.append(points[r,c])
                normal = unit(np.cross(tangent, vertical))
                self.normals.append(-normal if reverse else normal)
                self.uv.append((u*along,v*across))
                shine = sheen(r,c,u,v) if callable(sheen) else sheen
                self.finish.append((kind,shine,.52+.11*sin(u*17+v*2.3),1))
        for r in range(height-1):
            for c in range(width-1):
                a = start+r*width+c
                for tri in [(a,a+1,a+width), (a+1,a+width+1,a+width)]:
                    self.indices.extend(reversed(tri) if reverse else tri)

    def tube(self, path, radius, kind, sheen=.65, sides=6):
        pts = np.asarray(path)
        rows = []
        basis = np.array((0.,0.,1.))
        for i, p in enumerate(pts):
            tangent = unit(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)])
            if abs(np.dot(basis,tangent)) > .95:
                basis = np.array((0.,1.,0.))
            basis = unit(basis-tangent*np.dot(basis,tangent))
            other = unit(np.cross(tangent,basis))
            rows.append([p+radius*(cos(TAU*j/sides)*basis+sin(TAU*j/sides)*other) for j in range(sides+1)])
        self.grid(rows,kind,sheen,across=4,closed=True)

    def stud(self, center, radii, finish=BRONZE):
        x,y,z = center
        rx,ry,rz = radii
        rows=[]
        for j in range(6):
            pitch=-pi*.497+pi*.994*j/5
            rows.append([(x+rx*cos(pitch)*sin(TAU*k/9),y+ry*sin(pitch),z+rz*cos(pitch)*cos(TAU*k/9)) for k in range(10)])
        self.grid(rows,finish,.8,closed=True)

    def emit(self,b,name):
        mesh = {"name":name,"primitives":[{"attributes":{
            "POSITION":b.array(self.verts),"NORMAL":b.array(self.normals),
            "TEXCOORD_0":b.array(self.uv),"COLOR_0":b.array(self.finish)},
            "indices":b.array(self.indices,"SCALAR",5123)}]}
        b.doc["nodes"].append({"name":name,"mesh":len(b.doc["meshes"])})
        b.doc["meshes"].append(mesh)
