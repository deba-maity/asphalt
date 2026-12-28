"""Open vanes, curved perimeter and tapered rachis in the plumage UV chart."""
from atelier import *
from locks import sample
class Quills:
 def __init__(self,M,mat=0,seed=947):
  self.m=M
  self.mat=mat
  self.rng=np.random.default_rng(seed)
  self.parts=[]
 def vane(self,a,b,arc,width,up,dye,tip=None,taper=.65,shape=(13,7),bell=.0,rake=0.,tatters=.0):
  rows,cols=shape
  s=np.linspace(.0,1.,rows)[:,None]
  w=np.linspace(-1.,1.,cols)[None,:]
  A=np.asarray(a);B=np.asarray(b);arc=np.asarray(arc)
  main=B-A
  dr=main+np.cos(s*pi)*arc*pi
  side=norm(np.cross(up,dr))
  n=norm(np.cross(dr,side))
  barb=width*(.042+np.maximum(0,np.sin(pi*s**1.34))**.47)*(1.-taper*np.maximum(.0,s-.28)**1.36)
  u=w*(1.+.15*w)+.0*s
  if tatters:
   u=u*(1.-(self.rng.random(u.shape)*tatters)*np.clip((s-.39)*2.7,0.,1.)*w*w)
  z=.338*barb*(.46-w*w)-.015*barb*np.abs(w)
  ridge=A+main*s+np.sin(pi*s)*arc+n*(bell*s*s)
  p=ridge[:,None,:]+((barb*u)[:,:,None]*side[:,None,:]+z[:,:,None]*n[:,None,:])+(barb*w*rake)[:,:,None]*norm(main)
  P=norm(np.cross(np.gradient(p,axis=0),np.gradient(p,axis=1)))
  ix=np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].ravel()
  F=np.column_stack([ix,ix+cols,ix+1,ix+1,ix+cols,ix+cols+1]).reshape(-1,3)
  # Vary value and colour within each vane, retaining this detail in unshaded viewers.
  dye=tint(dye) if isinstance(dye,str) else np.array(dye)
  tip=tint(tip) if isinstance(tip,str) else (dye if tip is None else np.array(tip))
  fade=np.clip((s-.58)/.37,0.,1.)[:,:,None]
  t=(.618+.511*s+.085*np.abs(w)**3)*self.rng.uniform(.89,1.14)
  c=(dye*(1.-fade)+tip*fade)*t[:,:,None]
  uv=np.stack([.5+.493*w+0*s,.991*s+.0*w],axis=2)
  self.parts.append((p.reshape(-1,3),P.reshape(-1,3),F,uv.reshape(-1,2),c.reshape(-1,3)))
 def finish(self,node,name):
  if not self.parts:return
  m=self.m
  p,n,f,u,c=zip(*self.parts)
  starts=np.cumsum([0]+[len(q)for q in p[:-1]])
  v=m.primitive(np.vstack(p),np.vstack(n),np.vstack([q+off for q,off in zip(f,starts)]),self.mat,np.vstack(c))
  v['attributes']['TEXCOORD_0']=m.put(np.vstack(u))
  return m.node(name,[v],node)
