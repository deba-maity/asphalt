"""Run in Blender background. Bake only close contact occlusion on the assembled original costume."""
from pathlib import Path
import sys
import math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
from compile_performance_assets import Source,Builder

def bake(path):
    source=Source(path)
    b=Builder()
    b.doc=source.doc
    b.binary=bytearray(source.buffers[0])
    pieces=source.doc["meshes"][0]["primitives"]
    verts=[];triangles=[]
    for part in pieces:
        pos=source.array(part["attributes"]["POSITION"])
        idx=source.array(part["indices"]).reshape(-1,3)
        triangles.extend((idx+len(verts)).tolist());verts.extend(pos.tolist())
    tree=BVHTree.FromPolygons(verts,triangles,all_triangles=True)
    directions=[]
    for i in range(21):
        r=math.sqrt((i+.5)/21)
        theta=i*math.pi*(3-math.sqrt(5))
        directions.append((math.cos(theta)*r,math.sin(theta)*r,math.sqrt(1-r*r)))
    for part in pieces:
        pos=source.array(part["attributes"]["POSITION"])
        normals=source.array(part["attributes"]["NORMAL"])
        colors=[]
        for point,normal in zip(pos,normals):
            n=Vector(normal).normalized()
            x=n.cross(Vector((0,1,0)))
            if x.length<.08:x=n.cross(Vector((1,0,0)))
            x.normalize()
            y=n.cross(x).normalized()
            p=Vector(point)+n*.0025
            obscured=0.
            for a,c,d in directions:
                hit,_,_,dist=tree.ray_cast(p,x*a+y*c+n*d,.27)
                if hit is not None: obscured+=(1.-dist/.27)**1.5
            ao=max(.40,1.-obscured/len(directions)*.88)
            colors.append([ao,ao,ao,1.])
        part["attributes"]["COLOR_0"]=b.array(colors,"VEC4",5126)
    b.write(path)
if __name__=="__main__":
    names=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["rama"]
    for name in names:bake(ROOT/"ramayana/actors"/(name+".glb"))
