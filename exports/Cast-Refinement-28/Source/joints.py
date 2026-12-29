from action import *
from functools import lru_cache
@lru_cache(None)
def craftwork():
 data={}
 with (fit/'procession.bin').open('rb') as f:
  def block():
   h=f.read(4)
   return f.read(struct.unpack('<I',h)[0]) if h else b''
  while key:=block().decode():
   data[key]=[np.frombuffer(block(),dtype=d).reshape(-1,n) for d,n in [('f',3),('f',3),('f',4),('i',3)]]
 return data
def swing(M,k,angles,phase=0.,base=(0,0,0),cycle=1,slot='rotation'):
 ts=np.linspace(0.,5.2,33)
 values=[np.asarray(base)+np.asarray(angles)*sin(phase+2*pi*cycle*t/5.2) for t in ts]
 if slot=='rotation':values=[euler(*args) for args in values]
 values=np.asarray(values);values[-1]=values[0]
 M.j['nodes'][k][slot]=values[0].tolist()
 M.track(k,slot,ts,values)
def empty(r):
 M=Model.__new__(Model)
 M.j=dict(asset=dict(version='2.0',generator='Ramayana'),buffers=[{}],nodes=[],meshes=[],accessors=[],bufferViews=[],scenes=[dict(nodes=[])],scene=0,materials=[],animations=[],textures=[],images=[])
 M.r=bytearray();M.f=src/'scene'
 M.idle('Watch')
 M.base=M.node('Body',None)
 M.rec=r
 return M
def part(M,name,frame,at=(0,0,0),mirror=1,label=''):
 p,n,c,idx=craftwork()[name]
 p=p.copy();n=n.copy();idx=idx.copy();c=c.copy()
 if mirror==-1:
  p[:,0]*=-1;n[:,0]*=-1
  idx=idx[:,::-1]
 if len(idx)==0:idx=np.arange(len(p)).reshape(-1,3)
 if not len(n):n=norm(p)
 if not len(c):c=np.ones((len(p),4))
 if name=='gaja':
  # The old rider and simple blanket are embedded in the procession.
  assert len(p)==3480
  idx=idx[((idx<351)|(idx>=3344)).all(1)]
 if name=='gaja_head':
  # The original bead eye and its highlight sit behind the moving lids.
  keep=(idx<1635)&~(((idx>=453)&(idx<565))|((idx>=1156)&(idx<1268)))
  idx=idx[keep.all(1)]
 groups=np.round(c[:,3]*8.).astype(int)
 dye=np.sqrt(tint(M.rec['sash']))
 if M.rec['kind']=='horse':
  use=groups==4
  if M.rec['gear']=='Ivory':c[use,:3]=dye*np.clip(.24+.832*c[use,0:1],.12,1)
  else:c[use,:3]*=.19+dye
 if M.rec['kind']=='bovine':c[:,:3]*=dye+.23
 if M.rec['kind']=='elephant':
  skin=abs(c[:,0]-c[:,2])<.154
  c[skin,:3]*=.36+dye
 if (n[idx].sum(1)*np.cross(p[idx[:,1]]-p[idx[:,0]],p[idx[:,2]]-p[idx[:,0]])).sum()<0:idx=idx[:,::-1]
 if M.rec['kind']=='elephant':
  mat=M.material('Gaja | '+name,[1.,1.,1.],.061,.641)
  war=M.rec['name']=='WarElephant'
  if name in ('gaja','gaja_head','dhvaja'):
   use=(groups==3)&(c[:,0]>.236)
   c[use,:3]=(np.array([.163,.164,.311]) if war else [.61,.108,.091])*np.clip(1.575*c[use,0:1],.529,1.24)
  prim=M.primitive(p,n,idx,mat,c[:,:3]**1.81)
  prim['attributes']['TEXCOORD_0']=M.put(np.column_stack([groups,np.zeros(len(groups))]))
  from refine import curved
  curved(M,prim,2,.795,.366)
  if name in ('gaja_arm','gaja_calf'):
   attrib=prim['attributes']
   v=M.arr(attrib['POSITION'])
   # Flatten the low rim of the pad and leave the nails clear of the slab.
   pad=M.arr(attrib['TEXCOORD_0'])[:,0]>.5
   u=(v[:,1]+.912).clip(0.,.065)
   v[pad,1]=-.912+np.maximum(.0,v[pad,1]+.912-.011*(1.-u[pad]/.065)**2)
   M.set(attrib['POSITION'],v)
 elif M.rec['kind']=='horse':
  mat=M.material('Ashva | '+name,[1.]*3,.02,.581)
  if name=='crest':
   # Richen the wet lid and darken the inlet without dyeing the muzzle.
   ids=np.flatnonzero(groups==4)
   x,y,z=p[ids].T
   q=(y-.701)/.052
   l=(z-.942)/.069
   bulge=.032*np.exp(-l*l-q*q)*np.clip((abs(x)-.032)/.073,0,1)
   n[ids,1]+=bulge*2*q/.052*abs(n[ids,0])
   n[ids,2]+=bulge*2*l/.069*abs(n[ids,0])
   n[ids]=norm(n[ids])
   p[ids,0]+=np.sign(x)*bulge
   eye=groups==5
   s=np.sign(p[eye,0])
   p[eye,0]-=s*(.017+.501*(p[eye,2]-.939))
   p[eye,1]=.698+(p[eye,1]-.698)*.872
   p[eye,2]=.939+(p[eye,2]-.939)*.937
   c[eye,:3]*=.419
   p[(groups==6)&(p[:,1]<=.377),1]-=.002
   c[(groups==6)&(p[:,1]>.377),:3]*=.41
  prim=M.primitive(p,n,idx,mat,c[:,:3]**1.81)
  prim['attributes']['TEXCOORD_0']=M.put(np.column_stack([groups,np.zeros(len(groups))]))
  from refine import curved
  curved(M,prim,2,.786,.344)
 else:
  prim=M.primitive(p,n,idx,M.clay,c[:,:3]**1.81)
 return M.node(label or name,[prim],frame,translation=list(at))
