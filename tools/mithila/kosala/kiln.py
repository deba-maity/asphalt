"""Geometry primitives for the Chapter II workshop. Metres, +Y up, +Z forward."""
import math
import numpy as np
import struct
from pathlib import Path
from math import sin,cos,pi,tau
import random

ROOT=Path(__file__).resolve().parents[3]
CACHE=ROOT/'tools/cache/kosala'
CACHE.mkdir(exist_ok=True,parents=True)
rng=random.Random(1538)
array=np.asarray
up=array((0.,1.,0.))
along=array((0.,0.,1.))
east=array((1.,0.,0.))
red='922922'
copper='c27f40'
gold='f5bd54'
cream='ecd7a3'
green='307366'
indigo='243557'
umber='542d1d'
oak='9a5229'
ebony='301a18'
brass='c48634'
leaf='5e8036'
MATS={}


def pigment(hexcode):
    if isinstance(hexcode,str):
        if hexcode not in MATS:
            MATS[hexcode]=array(tuple(bytes.fromhex(hexcode[:6])))/255.
        return MATS[hexcode]
    return array(hexcode)


def unit(v):
    return v/max(1.e-10,np.linalg.norm(v))


def frame(axis):
    base=unit(axis)
    x=unit(np.cross(base,along if abs(base[2])<.93 else east))
    return x,base,np.cross(x,base)


class Mesh:
    all={}
    def __init__(self,key):
        self.points=[]
        self.index=0
        self.faces=[]
        self.name=key
        assert key not in self.all
        self.all[key]=self

    def grid(self,positions,c,mat=0,reverse=False,closed=False,normal=None,tint=None):
        p=array(positions,dtype=float)
        h,w=p.shape[:2]
        assert h>=2 and w>=2
        if normal is None:
            dy,dx=np.gradient(p,axis=(0,1))
            if closed:dx[:,0]=dx[:,-1]=p[:,1]-p[:,-2]
            normal=np.cross(dx,dy)
            lengths=np.linalg.norm(normal,axis=2,keepdims=True)
            normal/=np.maximum(1.e-9,lengths)
            normal[lengths[...,0]<1.e-6]=up
        if reverse:normal=-normal
        col=np.broadcast_to(pigment(c),p.shape)
        if tint is not None:col=col*tint[...,None]
        ix=np.arange(h*w).reshape(h,w)+self.index
        self.index+=w*h
        for j in range(h-1):
            f=ix[j,:-1]
            for a in f:self.faces.extend([(a,a+w,a+1),(a+w,a+w+1,a+1)] if not reverse else [(a,a+1,a+w),(a+w,a+1,a+w+1)])
        packed=np.concatenate([p,normal,col,np.full((h,w,1),mat/8.)],axis=2)
        self.points.append(packed.reshape(-1,10))

    def panel(self,a,b,c,d,color,mat=0):
        self.grid([[a,b],[d,c]],color,mat)

    def box(self,p,size,c,mat=0,axes=None):
        m=array(p,dtype=float)
        u=np.eye(3) if axes is None else array(axes)
        unit_axes=u*(array(size)*.5)[:,None]
        for i in range(3):
            a,b,d=np.roll(unit_axes,-i,axis=0)
            for side in [-1,1]:
                k=m+side*d
                q=side*a
                self.panel(k-q-b,k+q-b,k+q+b,k-q+b,c,mat)

    def beam(self,a,b,r,c=oak,t=None,n=8,mat=1,cap=True):
        start,end=array(a,dtype=float),array(b,dtype=float)
        dx,dy,dz=frame(end-start)
        z=r if t is None else t
        angle=np.linspace(0,tau,n+1)
        ring=np.cos(angle[:,None])*dx+np.sin(angle[:,None])*dz
        pts=[start+r*ring,end+z*ring]
        self.grid(pts,c,mat,True,True,tint=np.tile(np.where(np.arange(n+1)%2,1.,.94),(2,1)))
        if cap:
            for i,centre in enumerate([start,end]):
                self.grid([centre+(pts[i]-centre)*.001,pts[i]],c,mat,i==1,True)

    def turn(self,p,profile,c,mat=1,n=16,axes=None):
        origin=array(p)
        x,y,z=np.eye(3) if axes is None else array(axes)
        t=np.linspace(0,tau,n+1)[:,None]
        rim=np.cos(t)*x+np.sin(t)*z
        self.grid([origin+y*a+rim*max(.00001,b) for a,b in profile],c,mat,True,True)

    def bulb(self,p,size,c,mat=0,n=10,h=7,axes=None):
        origin=array(p)
        x,y,z=np.eye(3) if axes is None else array(axes)
        a,b,d=array(size)
        t=np.linspace(0,tau,n+1)[:,None]
        width=a*np.cos(t)*x+d*np.sin(t)*z
        self.grid([origin+b*sin(s)*y+cos(s)*width for s in np.linspace(-1.566,1.566,h+1)],c,mat,True,True)

    def cable(self,points,r,c=cream,n=6,mat=0):
        q=array(points,dtype=float)
        tangent=np.gradient(q,axis=0)
        t=np.linspace(0,tau,n+1)[:,None]
        rows=[]
        last=None
        for p,dir in zip(q,tangent):
            x,y,z=frame(dir)
            if last is not None:
                x=unit(last-y*np.dot(y,last))
                z=np.cross(x,y)
            rows.append(p+r*(np.cos(t)*x+np.sin(t)*z))
            last=x
        self.grid(rows,c,mat,True,True)

    def pack(self,out):
        verts=np.vstack(self.points).astype('<f')
        tris=array(self.faces,dtype='<i')
        assert np.isfinite(verts).all() and tris.max()<len(verts)
        key=self.name.encode('ascii')
        out.write(struct.pack('<III',len(key),len(verts),len(tris)))
        out.write(key)
        out.write(verts.tobytes())
        out.write(tris.tobytes())
        print(self.name,len(verts),len(tris))


def save():
    with (CACHE/'craft.bin').open('wb') as f:
        f.write(struct.pack('<I',len(Mesh.all)))
        for m in Mesh.all.values():m.pack(f)
