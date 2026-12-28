"""Reconcile a UV-split body border and a mobile head border without a cylindrical filler."""
from atelier import *
def border(M,p,head):
 v=M.arr(p['attributes']['POSITION'])
 f=M.arr(p['indices']).reshape(-1,3)
 x,alias=np.unique(np.round(v*1.e6).astype(int),axis=0,return_inverse=True)
 alias=alias.ravel()
 tri=alias[f]
 pairs=tri[:,[[0,1],[1,2],[2,0]]].reshape(-1,2)
 edges,c=np.unique(np.sort(pairs,axis=1),axis=0,return_counts=True)
 ids=np.unique(edges[c==1]);x=x*1.e-6
 q=x[ids]
 mask=(q[:,1]<-.009)&(q[:,2]<.067) if head else q[:,1]>1.575
 ids=ids[mask];q=x[ids]
 phase=np.arctan2(q[:,0],q[:,2]+(.006 if head else .016))
 # Only the lowest midline corner is on the throat perimeter. UV cuts on
 # the head can leave a trail of near-identical edges up the back of the skull.
 if head:
  seam=np.where((abs(q[:,0])<.00045)&(q[:,2]<-.019))[0]
  if len(seam)>1:
   keep=np.ones(len(q),bool);keep[seam]=False
   keep[seam[np.argmin(q[seam,1])]]=True
   ids=ids[keep];q=q[keep];phase=phase[keep]
 order=phase.argsort()
 return alias,ids[order],phase[order],q[order]
def correspondence(theta,k):
 # Find a minimum-distance monotone matching around a closed ring. The
 # shorter perimeter's vertices must use distinct points on the denser one.
 m,n=len(k),len(theta)
 cost=np.angle(np.exp(1j*(k[:,None]-theta[None,:])))**2
 best=np.inf;result=None
 for start in np.argsort(cost[0])[:min(8,n)]:
  ring=(np.arange(n)+start)%n
  table=np.full((m,n),np.inf)
  table[0,0]=cost[0,start]
  for i in range(1,m):
   table[i,1:]=np.minimum.accumulate(table[i-1,:-1])+cost[i,ring[1:]]
  end=table[-1].argmin()
  if table[-1,end]>=best:continue
  best=table[-1,end]
  seq=[end]
  for i in range(m-2,-1,-1):
   seq.append(int(table[i,:seq[-1]].argmin()))
  result=ring[seq[::-1]]
 return result
def seal(M,facemesh):
 skin=M.j['meshes'][0]['primitives'][0]
 a=skin['attributes']
 h=facemesh['primitives'][0]
 alias,bi,theta,ring=border(M,skin,False)
 ix,hi,k,hp=border(M,h,True)
 if len(hp)<12 or len(hp)>len(ring):return
 head=M.nameid('Head')
 sk=M.j['skins'][0];bone=sk['joints'].index(head)
 center=np.linalg.inv(M.arr(sk['inverseBindMatrices'])[bone].reshape(4,4).T)[:3,3]
 # Match every corner of the expression ring, then subdivide its edges to the body's density.
 ids=correspondence(theta,k)
 if ids is None:return
 shift=ids[0];ids=(ids-shift)%len(ring)
 if np.any(np.diff(ids)<0):return
 target=np.empty_like(ring)
 for i,first in enumerate(ids):
  after=ids[i+1] if i+1<len(ids) else len(ring)
  idx=(np.arange(first,after)+shift)%len(ring)
  t=np.arange(after-first)[:,None]/(after-first)
  target[idx]=(1.-t)*hp[i]+t*hp[(i+1)%len(hp)]+center
 p=M.arr(a['POSITION']).copy()
 x,y,z=p.T
 patch=(y>1.552)&(abs(x)<.122)
 coordinate=target-ring
 near=p[patch]
 metric=np.sum((near[:,None]-ring[None,:])**2,axis=-1)
 nearest=metric.argmin(1)
 distance=np.sqrt(metric.min(1))
 fade=np.maximum(0.,1.-distance/.053)
 fade=fade*fade*(3-2*fade)
 delta=coordinate[nearest]
 p[patch]+=fade[:,None]*delta
 for idx,q in zip(bi,target):p[alias==idx]=q
 M.set(a['POSITION'],p)
 J=M.arr(a['JOINTS_0']).copy();W=M.arr(a['WEIGHTS_0']).copy()
 sel=np.flatnonzero(patch)
 weight=np.zeros((len(sel),len(sk['joints'])))
 np.add.at(weight,(np.arange(len(sel))[:,None],J[sel]),W[sel])
 weight*=1.-fade[:,None]
 weight[:,bone]+=fade
 top=np.argsort(-weight,axis=1)[:,:4]
 vals=np.take_along_axis(weight,top,axis=1)
 J[sel]=top
 W[sel]=vals/np.maximum(.0001,vals.sum(1,keepdims=True))
 M.set(a['JOINTS_0'],J)
 M.set(a['WEIGHTS_0'],W)
 for attrs,flag in [(a,False),(h['attributes'],True)]:
  v=M.arr(attrs['POSITION'])
  w=v+center if flag else v
  x,y,z=w.T
  show=(y>1.559)&(abs(x)<.105)&(z<.076)
  ns=M.arr(attrs['NORMAL']).copy()
  near=w[show]
  metric=np.sum((near[:,None]-target[None,:])**2,axis=-1)
  amount=np.clip(1.-np.sqrt(metric.min(1))/.021,0.,1.)
  radial=near.copy();radial[:,1]=.003;radial[:,2]+=.01
  ns[show]=norm(ns[show]*(1.-amount[:,None])+norm(radial)*amount[:,None])
  M.set(attrs['NORMAL'],ns)
