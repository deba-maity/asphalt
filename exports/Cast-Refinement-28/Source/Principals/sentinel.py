"""Sculpt of the shoulder cap and the bicipital groove on the younger prince."""
from atelier import *
from clavicle import ramp
def mantle(M,body):
 a=body['attributes']
 q=M.arr(a['POSITION']).copy()
 n=M.arr(a['NORMAL']).copy()
 x,y,z=q.T*1000
 u=np.abs(x);F=ramp(z,-68.,67.)
 def wash(c,w):return np.exp(-((u-c)/w)**2)*ramp(y,1290.,1383.)
 apex=wash(269.,69.)
 front=wash(212.,23.)*F
 belly=wash(411.,58.)
 forearm=wash(570.,66.)
 q[:,0]-=.001*np.tanh(x/73.)*apex*3.2
 q[:,1]+=.001*((y-1445.)*(-.141*apex+.102*belly+.052*forearm)-.987*front)
 q[:,2]+=.001*((z+6.)*(-.145*apex+.092*belly+.054*forearm)-6.35*front)
 # Relax the pinch between biceps and pectoral where old UV islands
 # and the transition between swing and twist meet.
 w=ramp(u,131.,208.)*(1.-ramp(u,319.,376.))*ramp(y,1291.,1369.)*(1.-ramp(y,1432.,1488.))
 faces=M.arr(body['indices']).reshape(-1,3)
 sub=faces[(w[faces]>0).any(1)]
 ids,f=np.unique(sub,return_inverse=True)
 _,idx,alias=np.unique(np.rint(q[ids]*1.e5),axis=0,return_index=True,return_inverse=True)
 alias=alias.ravel();index=ids[idx]
 t=alias[f.reshape(-1,3)]
 edge=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]])
 fr,to=np.unique(np.r_[edge,edge[:,::-1]],axis=0).T
 count=np.maximum(1.,np.bincount(fr,minlength=len(index)))[:,None]
 def relax(A,rate):
  C=np.zeros_like(A)
  np.add.at(C,fr,A[to])
  A+=rate*w[index,None]*(C/count-A)
 v=q[index].copy()
 J=M.arr(a['JOINTS_0']);W=M.arr(a['WEIGHTS_0'])
 keys,back=np.unique(J[index],return_inverse=True)
 weight=np.zeros((len(index),len(keys)))
 np.add.at(weight,(np.arange(len(index))[:,None],back.reshape(-1,4)),W[index])
 for k in range(19):
  relax(weight,.69)
  relax(v,.63)
  if k%2==0:relax(v,-.34)
 q[ids]=v[alias]
 order=np.argsort(-weight,axis=1)[:,:4]
 weight=np.take_along_axis(weight,order,axis=1)
 J[ids]=keys[order][alias]
 W[ids]=(weight/np.maximum(weight.sum(1,keepdims=True),1.e-6))[alias]
 M.set(a['JOINTS_0'],J);M.set(a['WEIGHTS_0'],W)
 # Rotate the field normals with the new surface while keeping the same UV splits.
 tri=M.arr(body['indices']).reshape(-1,3)
 m1,m2,m3=q[tri].transpose(1,0,2)
 g=np.cross(m2-m1,m3-m1)
 _,back=np.unique((q*100000).round().astype(int),axis=0,return_inverse=True)
 back=back.ravel()
 a1=np.zeros((back.max()+1,3))
 for ids in back[tri].T:np.add.at(a1,ids,g)
 surf=norm(a1[back])
 surf*=np.where((surf*n).sum(1)<0.,-1.,1.)[:,None]
 mix=.77*ramp(u,116.,194.)*(1.-ramp(u,550.,671.))*ramp(y,1317.,1417.)
 M.set(a['NORMAL'],norm(n*(1.-mix[:,None])+mix[:,None]*surf))
 M.set(a['POSITION'],q)
