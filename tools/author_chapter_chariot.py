"""Make the flying court chariot appearing above Panchavati, in metres (+Z forward)."""
from collections import defaultdict
from math import cos, sin, pi
import numpy as np
from compile_performance_assets import Builder, ROOT
from forge_trial_costumes import Part

TAU=2*pi
b=Builder()
b.doc.update(nodes=[{"name":"Chariot","children":[]}],meshes=[],scenes=[{"nodes":[0]}],scene=0)
# Each moving part has one pigment surface and uses its own local pivot.
b.doc["materials"]=[{"name":"PaintedWood","doubleSided":True,"pbrMetallicRoughness":{
    "baseColorFactor":[1,1,1,1],"roughnessFactor":.58,"metallicFactor":.19}},
    {"name":"CanopySilk","doubleSided":True,"pbrMetallicRoughness":{
    "baseColorFactor":[1,1,1,1],"roughnessFactor":.83,"metallicFactor":.04}}]
parts=defaultdict(lambda:defaultdict(Part))
teak=(.27,.083,.029); amber=(.48,.172,.040); gold=(.87,.47,.096)
lemon=(.96,.65,.245); jade=(.032,.273,.226); vermilion=(.60,.061,.098)
indigo=(.105,.033,.20); dark=(.083,.031,.028); pearl=(.86,.72,.50)
def tube(node,color,pts,r,sides=6):
    parts[node][color].tube(pts,r,0,sides=sides)
def grid(node,color,rows,out):
    parts[node][color].grid(rows,0,outward=out)
def stud(node,color,point,r):
    parts[node][color].stud(point,r,0)
def box(node,color,a,c):
    x,y,z=a; X,Y,Z=c
    grid(node,color,[[(x,y,z),(X,y,z)],[(x,Y,z),(X,Y,z)]],(0,0,-1))
    grid(node,color,[[(x,y,Z),(X,y,Z)],[(x,Y,Z),(X,Y,Z)]],(0,0,1))
    grid(node,color,[[(x,Y,z),(X,Y,z)],[(x,Y,Z),(X,Y,Z)]],(0,1,0))
    grid(node,color,[[(x,y,z),(X,y,z)],[(x,y,Z),(X,y,Z)]],(0,-1,0))
    for xx,normal in [(x,-1),(X,1)]:
        grid(node,color,[[(xx,y,z),(xx,y,Z)],[(xx,Y,z),(xx,Y,Z)]],(normal,0,0))
def ring(node,color,radius,thick,x=0.,y=0.,z=0.,count=55):
    tube(node,color,[(x,y+radius*sin(a),z+radius*cos(a)) for a in np.linspace(0,TAU,count)],thick,8)

hull="Carriage"
for i in range(6):
    z=-.92+i*.295
    box(hull,teak if i%2 else amber,(-.70,-.105,z),(.70,0.,z+.285))
for side in [-1,1]:
    x=side*.72
    # Interior rails give each passenger a continuous grip while the chassis rolls.
    rail_x=.61*side
    tube(hull,teak,[(rail_x,.79,-.61),(rail_x,1.0,-.55),(rail_x,1.02,-.48),
                    (rail_x,1.02,.50),(rail_x,1.0,.57),(rail_x,.79,.64)],.024,10)
    for rail_z in [-.61,.64]:
        tube(hull,gold,[(rail_x,.805,rail_z),(x*.97,.49,rail_z),(x,.35,rail_z)],.016,8)
    for rail_z in [-.47,.49]:
        tube(hull,gold,[(rail_x,1.02,rail_z-.016),(rail_x,1.02,rail_z+.016)],.028,10)
    # Sides are kept low around the passengers. Higher curled ends frame the railing.
    for material,h,depth in [(teak,-.066,.062),(gold,-.035,.010),(amber,.285,.042),(lemon,.304,.010)]:
        tube(hull,material,[(x,h+.16*(abs(z)/.89)**2,z) for z in np.linspace(-.93,.93,19)],depth,8)
    for z in np.linspace(-.82,.82,9):
        y=.285+.16*(abs(z)/.89)**2
        tube(hull,gold,[(x,-.015,z),(x+.018*side,y*.57,z),(x,y,z)],.015)
        stud(hull,jade,(x+.021*side,y*.55,z),(.018,.040,.023))
    # The front sweeps upward into a carved makara head with a pair of scrolls.
    for color,dy,thickness in [(teak,0,.072),(gold,.047,.017)]:
        tube(hull,color,[(x,.32+dy,.83),(x,.49+dy,1.04),(x-side*.06,.625+dy,1.25),
                         (x-side*.16,.62+dy,1.355),(x-side*.22,.53+dy,1.305)],thickness,8)
    stud(hull,jade,(x+side*.047,.605,1.221),(.017,.022,.025))
    for z in [-.82,.82]:
        # Reed fluting on four posts keeps the silhouettes slender.
        tube(hull,teak,[(x*.94,.0,z),(x*.96,1.37,z),(x*.89,1.94,z)],.029,8)
        tube(hull,gold,[(x*.94+.015*side,.03,z),(x*.96+.015*side,1.37,z),(x*.89+.015*side,1.94,z)],.008)
        for y in [.39,1.53,1.87]:
            stud(hull,gold,(x*.94,y,z),(.042,.029,.042))
for z in [-.89,.90]:
    for dy,r,color in [(0,.053,teak),(.024,.014,gold)]:
        tube(hull,color,[(x,.34+dy+.083*(x/.70)**2,z) for x in np.linspace(-.72,.72,17)],r)
    for x in np.linspace(-.59,.59,7):
        tube(hull,gold,[(x,-.01,z),(x,.35+.08*(x/.70)**2,z)],.013)
tube(hull,teak,[(-.94,-.21,-.10),(.94,-.21,-.10)],.078,8)
tube(hull,amber,[(0,-.074,.77),(0,-.040,1.32),(0,.11,1.78)],.051,8)
for node in ["WheelL","WheelR"]:
    ring(node,dark,.487,.045)
    ring(node,gold,.493,.019,x=.023)
    ring(node,amber,.449,.034)
    ring(node,lemon,.416,.014)
    ring(node,gold,.137,.014)
    for i in range(12):
        a=i*TAU/12
        tube(node,amber,[(.0,.077*sin(a),.077*cos(a)),(.0,.27*sin(a+.05),.27*cos(a+.05)),
                          (.0,.445*sin(a),.445*cos(a))],.022)
        stud(node,gold,(.018,.351*sin(a),.351*cos(a)),(.020,.026,.026))
    stud(node,gold,(0,0,0),(.10,.092,.092))
    stud(node,jade,(.087,0,0),(.035,.054,.054))
def canopy_point(side,u,v):
    x=side*.823*u
    return (x,.31*(1-u*u)+.035*(1-v*v)-.021*sin(v*pi*4)*u*u,1.034*v)
for node,side in [("CanopyL",-1),("CanopyR",1)]:
    for k in range(14):
        z0=-1+2*k/14;z1=z0+2/14
        color=vermilion if k%7 in [0,1,5,6] else indigo
        vs=np.linspace(z0,z1,5)
        grid(node,color,[[canopy_point(side,u,v) for u in np.linspace(0,1,16)] for v in vs],(0,1,0))
        if k%2==0:
            tube(node,gold,[canopy_point(side,u,z0) for u in np.linspace(.01,.993,13)],.007,5)
        # Fringed scallops alternate vermilion and saffron outside the eaves.
        pts=[canopy_point(side,1.,v) for v in vs]
        grid(node,color,[[p for p in pts],
            [(x,y-.062-.110*sin(pi*j/(len(pts)-1)),z) for j,(x,y,z) in enumerate(pts)]],(side,0,0))
        tube(node,lemon,[(x,y-.062-.110*sin(pi*j/(len(pts)-1)),z) for j,(x,y,z) in enumerate(pts)],.007,5)
    for v in [-.93,.91]:
        tube(node,gold,[canopy_point(side,u,v) for u in np.linspace(0,1,14)],.014,6)
    for j in [2,5,8,11]:
        v=-1+2*(j+.5)/14
        x,y,z=canopy_point(side,1.,v)
        tube(node,gold,[(x,y-.138,z),(x+side*.015,y-.230,z)],.005,4)
        stud(node,pearl,(x+side*.015,y-.236,z),(.013,.023,.013))
# Silk pennants trail behind the carriage, shaped with one cheap vertex bend at runtime.
for side,node in [(-1,"PennantL"),(1,"PennantR")]:
    for band,color in [(-1,gold),(0,vermilion),(1,gold)]:
        u0,u1=((-1,-.69) if band==-1 else ((-.69,.69) if not band else (.69,1.)))
        rows=[]
        for s in np.linspace(0,1,20):
            width=.107*(1-.86*s)
            rows.append([(side*(.05*s+.13*s*s),-.12*s+.065*sin(TAU*s+side)+u*width,-1.06*s) for u in [u0,u1]])
        grid(node,color,rows,(side,0,0))

anchors={"Carriage":(0,0,0),"WheelL":(-.79,-.21,-.10),"WheelR":(.79,-.21,-.10),
         "CanopyL":(0,1.937,0),"CanopyR":(0,1.937,0),"PennantL":(-.69,1.913,-.88),"PennantR":(.69,1.913,-.88)}
tris=0
for name,fields in parts.items():
    pos=[];norm=[];rgb=[];indices=[]
    for color,part in fields.items():
        start=len(pos);pos.extend(part.verts);norm.extend(part.normals)
        rgb.extend([(*color,1.)]*len(part.verts));indices.extend(i+start for i in part.indices)
    tris+=len(indices)//3
    attr={"POSITION":b.array(pos),"NORMAL":b.array(norm),"COLOR_0":b.array(rgb,"VEC4")}
    prim={"attributes":attr,"material":int(name.startswith(("Canopy","Pennant"))),"indices":b.array(indices,"SCALAR",5123)}
    n=len(b.doc["nodes"])
    b.doc["nodes"][0]["children"].append(n)
    b.doc["nodes"].append({"name":name,"mesh":len(b.doc["meshes"]),"translation":anchors[name]})
    b.doc["meshes"].append({"name":name,"primitives":[prim]})
b.write(ROOT/"ramayana/actors/panchavati-chariot.glb")
print("Seven rigid parts,",tris,"triangles")
