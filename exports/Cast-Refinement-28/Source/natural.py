"""Anatomical lofts and continuous pigment ramps for the animal workshop."""
from joints import *
from locks import sample
def section(data,count=53,w=34,xaxis=(1.,0.,0.)):
 u=np.linspace(.0,1.,count)
 loft=sample(np.asarray(data,float),u)
 center=loft[:,:3];crests=np.maximum(.00007,loft[:,3:])
 tangent=norm(np.gradient(center,axis=0))
 V=norm(np.cross(tangent,xaxis))
 U=norm(np.cross(V,tangent))
 angle=np.arange(w)*(2*pi/w)
 offset=U[:,None,:]*np.cos(angle)[None,:,None]*crests[:,None,0:1]+V[:,None,:]*np.sin(angle)[None,:,None]*crests[:,None,1:2]
 return center[:,None,:]+offset,offset

def surface(pts,direction):
 dv=np.roll(pts,-1,axis=1)-np.roll(pts,1,axis=1)
 du=np.gradient(pts,axis=0)
 n=norm(np.cross(dv,du))
 if np.sum(direction*n)<0:n=-n
 return n

def pipe(g,mat,data,count=51,w=32,xaxis=(1.,0.,0.)):
 p,axis=section(data,count,w,xaxis)
 normal=surface(p,axis)
 g.grid(mat,p,normal)
 return p,normal

def grad(a,b,t):
 if isinstance(a,str):a=tint(a)
 if isinstance(b,str):b=tint(b)
 f=np.clip(t,0.,1.)[...,None]
 return a+(b-a)*f*f*(3.-2.*f)

def pigment(g,mat,colour,parent,label):
 M=g.model
 v,n,tri=zip(*g.geometry.pop(mat))
 pos=np.vstack(v);n=np.vstack(n)
 offs=np.cumsum([0]+[len(x) for x in v[:-1]])
 parts=[M.primitive(pos,n,np.vstack([f+k for f,k in zip(tri,offs)]),mat,colour(pos,n))]
 return M.node(label,parts,parent)
