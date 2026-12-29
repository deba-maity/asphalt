"""Inspect actual animated skin in studio space, including UV duplicates."""
from action import *
def pose(M,t,relative=None):
 rig=Skeleton(M)
 a=M.j['animations'][0]
 for ch in a['channels']:
  target=ch['target']
  key=target.get('path')
  if key not in ('rotation','translation'):continue
  i=target['node']
  src=a['samplers'][ch['sampler']]
  u=M.arr(src['input']).reshape(-1);v=M.arr(src['output'])
  j=np.searchsorted(u,t)
  if j==0:value=v[0]
  elif j==len(u):value=v[-1]
  else:
   f=(t-u[j-1])/(u[j]-u[j-1])
   if key=='rotation':value=blend(v[j-1],v[j],f)
   else:value=(1.-f)*v[j-1]+f*v[j]
  (rig.rot if key=='rotation' else rig.lengths)[rig.names[i]]=value
 sk=M.j['skins'][0]
 nodes=M.j['nodes']
 parent={k:i for i,node in enumerate(nodes) for k in node.get('children',())}
 frames={}
 def matrix(x,q):
  return np.vstack([np.column_stack([*[rotate(q,u) for u in xyz],x]),[0.,0.,0.,1.]])
 def world(i):
  if i in frames:return frames[i]
  if 'matrix' in nodes[i]:
   # Static hems, hair and props carry local transforms on animated parents.
   local=np.asarray(nodes[i]['matrix'],dtype=float).reshape(4,4).T
   value=world(parent[i])@local if i in parent else local
  else:value=matrix(*rig.global_pose(rig.names[i]))
  frames[i]=value
  return value
 result=[world(i) for i in sk['joints']]
 trans=np.asarray(result)@M.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
 if relative:
  ref=trans[sk['joints'].index(M.nameid(relative))]
  trans=np.linalg.inv(ref)@trans
 return trans[:,:3]
def skin(M,pr,T):
 at=pr['attributes']
 p,j,w=[M.arr(at[k]) for k in ['POSITION','JOINTS_0','WEIGHTS_0']]
 mat=(T[j]*w[:,:,None,None]).sum(1)
 return (mat[:,:,:3]@p[:,:,None])[:,:,0]+mat[:,:,3]
def distortion(M,pr,T):
 p=M.arr(pr['attributes']['POSITION'])
 f=M.arr(pr['indices']).reshape(-1,3)
 t=skin(M,pr,T)
 def area(q):
  a,b,c=q[f].transpose(1,0,2);return np.cross(b-a,c-a)
 before=area(p);after=area(t)
 return p[f].mean(1),t[f].mean(1),norm(before),norm(after),np.linalg.norm(after,axis=-1)/np.maximum(np.linalg.norm(before,axis=-1),1.e-9)
