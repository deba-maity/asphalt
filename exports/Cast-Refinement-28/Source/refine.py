"""Subdivide a GLB surface with normal-aware curvature and four-weight skin transfer."""
from atelier import *
def joint_data(m,j):
 j=j.astype('<u2')
 return add(m.j['accessors'],dict(bufferView=m.block(j.tobytes()),componentType=5123,count=len(j),type="VEC4"))
def ordered(data):
 ix=np.argsort(-data,axis=1)[:,:4]
 W=np.take_along_axis(data,ix,axis=1)
 return ix.astype('<u2'),W/np.maximum(1.e-7,W.sum(1,keepdims=True))
def curved(M,pr,passes=2,bulge=.818,flatten=.0):
 a=pr['attributes']
 v,n=M.arr(a['POSITION']),M.arr(a['NORMAL'])
 tri=M.arr(pr['indices']).reshape(-1,3)
 other={key:M.arr(a[key]) for key in ['TEXCOORD_0','TEXCOORD_1','COLOR_0'] if key in a}
 if 'JOINTS_0'in a:
  j,w=M.arr(a['JOINTS_0']),M.arr(a['WEIGHTS_0'])
  W=np.zeros((len(v),max(4,j.max()+1)),dtype='f4')
  np.add.at(W,(np.arange(len(v))[:,None],j),w)
  other['WEIGHTS_0']=W
 n=norm(n)
 for k in range(passes):
  edges,ids=np.unique(np.sort(tri[:,[[0,1],[1,2],[2,0]]].reshape(-1,2),axis=1),axis=0,return_inverse=True)
  lo,hi=edges.T
  a0,b0,c0=tri.T
  e,f,g=ids.reshape(-1,3).T+len(v)
  tri=np.stack([[a0,e,g],[e,b0,f],[g,f,c0],[e,f,g]],axis=0).transpose(0,2,1).reshape(-1,3)
  s=v[hi]-v[lo]
  d=(np.sum(n[hi]*s,axis=1)[:,None]*n[hi]-np.sum(n[lo]*s,axis=1)[:,None]*n[lo])*.125
  # Guard hard folds at the mouth, nostril, hoof edge and groin.
  tangent=np.clip(np.sum(n[hi]*n[lo],axis=1,keepdims=True)*2.6,0.,1.)
  midpoint=(v[lo]+v[hi])*.5+d*bulge*tangent
  new=norm(n[lo]+n[hi])
  nil=np.linalg.norm(new,axis=1)<.01
  new[nil]=n[lo[nil]]
  v=np.vstack([v,midpoint]);n=np.vstack([n,new])
  for key,item in other.items():
   other[key]=np.vstack([item,(item[lo]+item[hi])*.5])
 if flatten:
  a1,b1,c1=tri.T
  hn=np.cross(v[b1]-v[a1],v[c1]-v[a1])
  z=np.zeros_like(n)
  for ii in tri.T:np.add.at(z,ii,hn)
  n=norm(n*(1.-flatten)+norm(z)*flatten)
 a['POSITION']=M.put(v);a['NORMAL']=M.put(n)
 pr['indices']=M.put(tri.ravel(),True)
 if 'WEIGHTS_0'in other:
  j,w=ordered(other.pop('WEIGHTS_0'))
  a['JOINTS_0']=joint_data(M,j)
  a['WEIGHTS_0']=M.put(w)
 for key,array in other.items():a[key]=M.put(array)
def mount(M,g,joint,cores=None):
 for mat,group in g.geometry.items():
  p,n,t=zip(*group)
  off=np.cumsum([0]+[len(x)for x in p[:-1]])
  v=np.vstack(p)
  pr=M.primitive(v,np.vstack(n),np.vstack([k+s for k,s in zip(t,off)]),mat)
  if cores is None:
   j=np.zeros((len(v),4),dtype='<u2');j[:,0]=joint
   w=np.zeros((len(v),4),dtype='f4');w[:,0]=1.
  else:j,w=cores(v)
  pr['attributes'].update(JOINTS_0=joint_data(M,j),WEIGHTS_0=M.put(w))
  M.j['meshes'][0]['primitives'].append(pr)
