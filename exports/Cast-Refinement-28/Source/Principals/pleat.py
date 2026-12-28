"""Distribute tension between shoulder, sleeve and bodice on the fitted rig."""
from atelier import *
def ease_cap(M,prim):
 from tailor import soften
 A=prim['attributes']
 pts=M.arr(A['POSITION'])
 J=M.arr(A['JOINTS_0'])
 W=M.arr(A['WEIGHTS_0'])
 N=M.arr(A['NORMAL'])
 tri=M.arr(prim['indices']).reshape(-1,3)
 _,choice,back=np.unique(np.round(pts*10000).astype(int),axis=0,return_index=True,return_inverse=True)
 back=back.ravel()
 graph=back[tri]
 E=np.concatenate([graph[:,[0,1]],graph[:,[1,2]],graph[:,[2,0]]],0)
 a,b=np.unique(np.vstack([E,E[:,::-1]]),axis=0).T
 count=np.maximum(1,np.bincount(a,minlength=len(choice)))[:,None]
 joint,idx=np.unique(J[choice],return_inverse=True)
 w=np.zeros((len(choice),len(joint)))
 np.add.at(w,(np.arange(len(choice))[:,None],idx.reshape(-1,4)),W[choice])
 p=pts[choice].copy()
 x,y,z=p.T.copy();side=abs(x)
 h=np.clip((y-1.291)/.102,0,1)*np.clip((1.543-y)/.061,0,1)
 c=h*np.clip((.166-side)/.049,0,1)*np.clip((z+.005)/.078,0,1)
 seam=h*np.clip((.229-side)/.038,0,1)*np.clip((side-.097)/.058,0,1)
 factor=np.maximum(c,.449*seam)
 def relax(a0,field,n):
  for i in range(n):
   delta=np.zeros_like(a0)
   np.add.at(delta,a,a0[b])
   a0+=field[:,None]*(delta/count-a0)
 relax(p,factor*.551,7)
 relax(w,factor*.671,8)
 # Keep the fitted shape from collapsing along the old narrow seam.
 p[:,2]+=.00326*c
 neck=np.clip((1.539-y)/.047,0,1)
 p[:,2]+=neck*.0036*seam
 select=np.argsort(-w,axis=1)[:,:4]
 W=np.take_along_axis(w,select,axis=1);W/=np.maximum(.00001,W.sum(1,keepdims=True))
 N0=N[choice].copy()
 relax(N0,factor*.66,7)
 N=norm(N+(N0[back]-N)*factor[back,None])
 # Work on a continuous bust envelope across the old triangular darts.
 # Equal height must mean equal rib motion, even when the chart is split.
 x,y,z=p.T
 s=np.abs(x)
 def S(v):
  t=np.clip(v,0.,1.)
  return t*t*(3.-2.*t)
 amount=S((1.54-y)/.042)*S((y-1.274)/.057)*S((.135-s)/.031)*S((z-.036)/.055)
 def surface(x,y):
  u=np.abs(x)
  base=.124-.033*(u/.104)**2.64
  cup=.023*np.exp(-((u-.069)/.06)**2-((y-1.419)/.099)**2)
  center=.0076*np.exp(-((y-1.414)/.081)**2)
  return base+cup+center
 z1=surface(x,y)
 dx=(surface(x+.0002,y)-surface(x-.0002,y))/.0004
 dy=(surface(x,y+.0002)-surface(x,y-.0002))/.0004
 p[:,2]+=(z1-p[:,2])*amount
 n0=norm(np.stack([-dx,-dy,np.ones(len(p))],axis=1))
 N=norm(N+(n0[back]-N)*(.967*amount[back,None]))
 low=1.-S((y-1.302)/.143)
 upper=S((y-1.269)/.211)
 rib=np.stack([upper,(1.-upper)*(1.-low*.466),(1.-upper)*low*.466],1)
 f=np.zeros_like(w)
 f[:,[np.flatnonzero(joint==j)[0]for j in (4,3,2)]]=rib
 w+=amount[:,None]*(f-w)
 select=np.argsort(-w,axis=1)[:,:4]
 W=np.take_along_axis(w,select,axis=1);W/=np.maximum(.00001,W.sum(1,keepdims=True))
 # Smooth the release into the side seam before subdivision.
 newp=p.copy()
 relax(newp,np.maximum(.46*amount,.394*seam),3)
 p[:,0]=.66*p[:,0]+.34*newp[:,0]
 p[:,1]=newp[:,1]
 # The original mask bakes the shadow and contour of a different
 # shoulder wrap into alpha. Remove its old mark on the exposed silk.
 layer=M.arr(A['COLOR_0']).copy()
 x,y,z=pts.T
 expose=S((.173-np.abs(x))/.052)*S((z-.016)/.052)*S((y-1.245)/.12)*S((1.572-y)/.06)
 layer[:,3]+=expose*(.984-layer[:,3])*.981
 layer[:,:3]+=expose[:,None]*(.91-layer[:,:3])*.887
 M.set(A['COLOR_0'],layer)
 M.set(A['NORMAL'],N)
 M.set(A['POSITION'],p[back])
 M.set(A['WEIGHTS_0'],W[back])
 M.set(A['JOINTS_0'],joint[select][back])
 soften(M,prim)
