"""Chapter I cloth patterns and wrist bindings fitted to the moving body's surface."""
import math
import numpy as np
from PIL import Image, ImageDraw
from rama_portrait import ART


def textiles():
    n=640
    y,x=np.mgrid[:n,:n]
    rng=np.random.default_rng(157)
    weave=1.7*np.sin(2*math.pi*x/3.1)+1.5*np.sin(2*math.pi*y/4.1)+rng.normal(0,1.3,(n,n))
    def cloth(rgb,shade):
        return Image.fromarray(np.uint8(np.clip(rgb+(weave+shade)[:,:,None],0,255)))
    teal=cloth([36,104,99],3.8*np.sin(2*math.pi*y/n)+2.*np.sin(4*math.pi*x/n))
    ink=ImageDraw.Draw(teal)
    # Longitudinal borders keep their scale as the fabric crosses the chest and turns behind it.
    for edge in [0,n-1]:
        sign=1 if edge==0 else -1
        for d,thick,color in [(7,4,(191,137,63)),(16,2,(225,176,92)),(49,2,(176,127,57))]:
            ink.line([(0,edge+sign*d),(n,edge+sign*d)],fill=color,width=thick)
        for cx in range(-16,n+40,64):
            cy=edge+sign*33
            for dx,dy in [(0,-10),(-8,-5),(8,-5)]:
                ink.polygon([(cx,cy+sign*5),(cx+dx-3,cy+sign*(dy+1)),(cx+dx,cy+sign*(dy-4)),(cx+dx+3,cy+sign*(dy+2))],fill=(210,157,72))
    # A broad inner lotus border reads at ordinary gameplay distance as it does in the painting.
    for edge,sign in [(0,1),(n-1,-1)]:
        for offset,size in [(62,4),(132,3),(139,2)]:
            ink.line((0,edge+sign*offset,n,edge+sign*offset),fill=(212,158,75),width=size)
        for cx in range(0,n+1,80):
            cy=edge+sign*98
            for dx,dy in [(-17,-5),(17,-5),(-10,-13),(10,-13),(0,-18)]:
                ink.polygon([(cx,cy+sign*10),(cx+dx-5,cy+sign*(dy+3)),(cx+dx,cy+sign*(dy-5)),(cx+dx+5,cy+sign*(dy+3))],fill=(219,165,81))
            ink.arc((cx-21,cy-11,cx+21,cy+13),0,180,fill=(231,185,100),width=3)
    teal.save(ART/'rama-teal-wrap.webp',quality=93,method=5)
    ochre=cloth([216,149,53],5.*np.cos(2*math.pi*(x/n*3.+.28*np.sin(y/n*4.0))))
    ink=ImageDraw.Draw(ochre)
    for distance,width,color in [(10,8,(159,73,39)),(20,3,(231,174,87)),(25,2,(151,80,43)),(44,2,(176,96,46))]:
        ink.line([(0,distance),(n,distance)],fill=color,width=width)
    for xx in range(-15,n,22):
        ink.line([(xx,35),(xx+6,30),(xx+12,35),(xx+6,40),(xx,35)],fill=(189,104,48),width=2)
    # The front pleats carry a narrow rust-and-gold selvedge down each leg.
    for xx in (int(n*.235),int(n*.755)):
        ink.rectangle((xx-10,0,xx+10,n),fill=(175,90,44))
        for off in (-8,8): ink.line([(xx+off,0),(xx+off,n)],fill=(249,196,105),width=2)
        for yy in range(-8,n,19):
            ink.polygon([(xx,yy-5),(xx+4,yy),(xx,yy+5),(xx-4,yy)],fill=(234,166,73))
    ochre.save(ART/'rama-ochre-dhoti.webp',quality=93,method=5)


def fitted_cords(builder, mesh, points, normals, tri, joints, weights, material):
    """Clip narrow strips directly from the arm surface and interpolate the same skin weights."""
    levels=abs(points[:,0])+.16*(points[:,1]-1.445)
    records=[];indices=[]
    for low,high in ((.353,.362),(.365,.369),(.665,.672),(.676,.680)):
        masks=(levels[tri].min(1)<high)&(levels[tri].max(1)>low)&(points[tri,1].mean(1)>1.24)
        for ids in tri[masks]:
            values=levels[ids]
            polygon=list(np.eye(3))
            for bound,side in [(low,1),(high,-1)]:
                out=[]
                for prev,cur in zip(polygon[-1:]+polygon[:-1],polygon):
                    a,b=prev@values,cur@values
                    if (a-bound)*side<0 <=(b-bound)*side or (b-bound)*side<0 <=(a-bound)*side:
                        out.append(prev+(cur-prev)*((bound-a)/(b-a)))
                    if (b-bound)*side>=0: out.append(cur)
                polygon=out
            if len(polygon)<3: continue
            start=len(records)
            for coord in polygon:
                norm=coord@normals[ids];norm/=max(np.linalg.norm(norm),1e-8)
                p=coord@points[ids]+.0014*norm
                mix=np.bincount(joints[ids].ravel(),weights=(coord[:,None]*weights[ids]).ravel(),minlength=1)
                take=np.argsort(-mix)[:4]; take=np.pad(take,(0,4-len(take)))
                amount=mix[take];amount/=amount.sum()
                records.append((p,norm,take,amount))
            for k in range(1,len(polygon)-1): indices.extend([start,start+k,start+k+1])
    p,n,j,w=map(np.asarray,zip(*records))
    # Adjacent clipped triangles share the same interpolation along their common edge.
    key=np.round(np.column_stack((p,n,j,w)),6)
    _,unique,remap=np.unique(key,axis=0,return_index=True,return_inverse=True)
    p,n,j,w=(field[unique] for field in (p,n,j,w))
    indices=remap[indices]
    attr={"POSITION":builder.array(p),"NORMAL":builder.array(n),"TEXCOORD_0":builder.array(np.zeros((len(p),2)),"VEC2"),
          "JOINTS_0":builder.array(j,"VEC4",5123),"WEIGHTS_0":builder.array(w,"VEC4")}
    mesh['primitives'].append({"attributes":attr,"indices":builder.array(indices,"SCALAR",5123),"material":material})

