"""The sage's walking staff on the road to Mithila. One vertex-colour surface."""
from collections import defaultdict
from math import sin, cos, tau, pi
import numpy as np
from compile_performance_assets import Builder, ROOT
from forge_trial_costumes import Part

def build():
    parts=defaultdict(Part)
    bark=(.20,.095,.045);wood=(.39,.20,.073);cord=(.72,.39,.11)
    brass=(.64,.41,.13);ivory=(.85,.72,.54);cloth=(.81,.27,.066)
    def axis(y):
        return np.array([.0036*sin(y*6.1)+.005*max(0.,y-1.28),y,.0042*sin(y*4.4)])
    def ring(y,r):
        return [axis(y)+np.array([r*cos(t),0,r*sin(t)]) for t in np.linspace(0,tau,13)]
    heights=np.linspace(.011,1.517,27)
    parts[wood].grid([ring(y,.0155+.0032*(y/1.52)+.002*sin(y*21.)**4) for y in heights],0,closed=True)
    for a in np.linspace(0,tau,7)[:-1]:
        parts[bark].tube([axis(y)+np.array([.0155*cos(a+.065*sin(y*4)),0,.0155*sin(a+.065*sin(y*4))]) for y in heights],.0015,0,sides=4)
    for y in [.025,.051,1.092,1.203,1.45,1.505]:
        parts[brass].grid([ring(y-.005,.018),ring(y-.002,.020),ring(y+.003,.020),ring(y+.005,.018)],0,closed=True)
    for k in range(15):
        y=1.105+.0063*k
        points=[axis(y+.005*t/tau)+np.array([.0206*cos(t),0,.0206*sin(t)]) for t in np.linspace(0,tau,14)]
        parts[cord].tube(points,.002,0,sides=5)
    parts[ivory].stud(axis(1.524),(.021,.025,.021))
    for sign in [-1,1]:
        points=[axis(1.389)+np.array([sign*(.015+.035*sin(u*pi)),u*-.141,.034*sin(u*pi)+.028*u]) for u in np.linspace(0,1,15)]
        parts[cloth].tube(points,.004,0,sides=5)
    b=Builder();b.doc.update(nodes=[{"name":"VishvamitraStaff","mesh":0}],scenes=[{"nodes":[0]}],scene=0)
    pos=[];normal=[];rgb=[];indices=[]
    for color,p in parts.items():
        index=len(pos);pos.extend(p.verts);normal.extend(p.normals)
        rgb.extend([(*color,1.)]*len(p.verts));indices.extend(i+index for i in p.indices)
    b.doc["materials"]=[{"name":"RiverCane","doubleSided":True,"pbrMetallicRoughness":{"roughnessFactor":.73}}]
    a={"POSITION":b.array(pos),"NORMAL":b.array(normal),"COLOR_0":b.array(rgb,"VEC4")}
    b.doc["meshes"]=[{"name":"BoundRiverCane","primitives":[{"attributes":a,"material":0,"indices":b.array(indices,"SCALAR",5123)}]}]
    b.write(ROOT/"ramayana/actors/river-cane.glb")
if __name__=="__main__":build()
