"""Slide the fittings over the skin and interpolate the local motion of each link."""
from atelier import *

class Contact:
 def __init__(self,M,region=None):
  self.M=M
  mesh=M.j['meshes'][0]['primitives'][0]
  a=mesh['attributes']
  p=M.arr(a['POSITION'])
  mask=(p[:,1]>1.194)&(abs(p[:,0])<.262)
  if region is not None:mask=region
  self.pos=p[mask].copy()
  self.n=M.arr(a['NORMAL'])[mask]
  J=M.arr(a['JOINTS_0'])[mask]
  W=M.arr(a['WEIGHTS_0'])[mask]
  active=np.flatnonzero(np.bincount(J.ravel(),weights=W.ravel())>.00003)
  self.bones=active
  self.w=np.zeros((len(J),len(active)),dtype='f4')
  for i,id in enumerate(active):
   self.w[:,i]=(W*(J==id)).sum(1)
 def fit(self,data,size=.00296,smooth=False):
  p=data.astype('f4')
  q=self.pos
  step=max(.00093,size)
  cells,back=np.unique(np.rint(p/step).astype('i4'),return_inverse=True,axis=0)
  back=back.ravel()
  samples=cells.astype('f4')*step
  weights=[];surf=[];normal=[]
  base=(q**2).sum(1)
  for k in range(0,len(samples),76):
   a=samples[k:k+76]
   d=(a*a).sum(1)[:,None]+base[None,:]-2*a@q.T
   neighbours=52 if smooth else 15
   ids=np.argpartition(d,neighbours,axis=1)[:,:neighbours]
   fall=(np.maximum(.0,np.take_along_axis(d,ids,axis=1))+(.000241 if smooth else .000054))**-1.661
   t=(fall/fall.sum(1,keepdims=True))[:,:,None]
   weights.append((self.w[ids]*t).sum(1))
   normal.append((self.n[ids]*t).sum(1))
   surf.append((self.pos[ids]*t).sum(1))
  val=np.vstack(weights)
  idx=np.argsort(-val,axis=1)[:,:4]
  w=np.take_along_axis(val,idx,axis=1)
  w/=np.maximum(.0001,w.sum(1,keepdims=True))
  return self.bones[idx][back].astype('<u2'),w[back],np.vstack(surf)[back],norm(np.vstack(normal))[back]
 def bind(self,g):
  M=self.M
  for mat,sets in g.geometry.items():
   xyz,N,tri=zip(*sets)
   starts=np.cumsum([0]+[len(x)for x in xyz[:-1]])
   p=np.vstack(xyz)
   # Keep metal and carved wood rigid. Individual small solids share a
   # centre and only a long edge, strap or cord can stretch across joints.
   where=np.vstack([q.mean(0) if np.ptp(q,axis=0).max()<.023 else q for q in xyz])
   J,W,c,n=self.fit(where,.00163,True)
   lengths=np.array([1 if np.ptp(q,axis=0).max()<.023 else len(q)for q in xyz])
   index=np.repeat(np.arange(len(where)),np.concatenate([np.array([len(x)]) if k==1 else np.ones(k,dtype=int) for x,k in zip(xyz,lengths)]))
   J=J[index]
   W=W[index]
   part=M.primitive(p,np.vstack(N),np.vstack([t+k for t,k in zip(tri,starts)]),mat)
   a=part['attributes']
   a['JOINTS_0']=add(M.j['accessors'],dict(bufferView=M.block(J.tobytes()),componentType=5123,count=len(J),type='VEC4'))
   a['WEIGHTS_0']=M.put(W)
   M.j['meshes'][0]['primitives'].append(part)

def drape(M,g):
 s=M.j['skins'][0]
 index=s['joints'].index(M.nameid('neck_01'))
 origin=np.linalg.inv(M.arr(s['inverseBindMatrices'])[index].reshape(4,4).T)[:3,3]
 for mat,sets in g.geometry.items():
  g.geometry[mat]=[(p+origin,n,t)for p,n,t in sets]
 wear=Contact(M)
 wear.bind(g)

 if getattr(M,"edition","") not in ('RamaKing','RamaGroom'):
  shoulder(wear,M)
  rudra(wear,M,origin)

def shoulder(wear,M):
 kit=next(q for q in M.j['meshes'] if q['name']=='RiverKit')
 strap=kit['primitives'][0]
 a=strap['attributes'];v=M.arr(a['POSITION'])
 tri=M.arr(strap['indices']).reshape(-1,3)
 ix=np.unique(tri)
 # The replaced shafts no longer share the leather bindings.
 groups=np.split(ix,np.flatnonzero(np.diff(ix)>1)+1)
 idx=max(groups,key=len)
 # Lakshmana's strip continues into fourteen rows of quiver fasteners.
 # Only the first 155 rows trace the common path over the collarbone.
 if len(idx)!=19*155 and (M.edition or len(idx)!=19*169):return
 select=idx[:155*19].reshape(155,19)[79:144]
 p=v[select.ravel()]
 J,W,c,up=wear.fit(p,.0019)
 t=np.arange(79,144)
 blend=np.interp(t,[79,88,96,108,134,143],[0.,.29,.72,1.,1.,0.])
 offset=(p-c)*up
 gap=offset.sum(1)
 adj=(.00356-gap)*np.repeat(blend,19)
 points=(p+up*adj[:,None]).reshape(-1,19,3)
 # Suppress local waviness at the quiver head. Keep the rolled edges.
 for i in range(4):
  points[1:-1]+=blend[1:-1,None,None]*(.254*(points[2:]+points[:-2])-points[1:-1]*.508)
 v[select.ravel()]=points.reshape(-1,3)
 M.set(a['POSITION'],v)
 # Border stitches and one line of dark turned leather on each edge,
 # following the exact change of vertex weights across the shoulder.
 n=up.reshape(-1,19,3)
 g=Metalwork(M)
 bronze=M.material("Antique gold",tint("593415"),.27,.46)
 warm=M.material("Polished fillets",tint("af7d42"),.42,.36)
 welt=M.material("Wrist hide",tint("361519"),.0,.617)
 for a0 in [0,17]:
  path=points[:,a0]+.00097*n[:,a0]
  g.wire(welt,path,.0024,9)
  g.wire(bronze,path+n[:,a0]*.00183,.000996,7)
  a1=3 if a0==0 else 14
  line=points[:,a1]+.0014*n[:,a1]
  for i in range(1,len(line)-1):g.wire(warm,[line[i],.27*line[i]+.73*line[i+1]],.00072,6)
 wear.bind(g)

def rudra(wear,M,origin):
 # Author the mala as separate, carved seeds. Each has six ribs, a
 # pierced knot and a central hollow. Space knots by arc length.
 from locks import sample
 old=M.material("Priest seed",tint("532212"),.036,.652)
 brown=M.material("Dark seed",tint("380e0a"),.042,.487)
 thread=M.material("Wrist hide",tint("5c2811"),.0,.579)
 rim=M.material("Sun facets",tint("fab966"),.588,.264)
 raised=M.material("Raised gold",tint("b97024"),.68,.293)
 g=Metalwork(M)
 forest=getattr(M,'edition','').endswith('Forest')
 for row in range(2 if forest else 1):
  guide=np.array([[0,2,-76],[64,11,-65],[87,17,-35],[99,13,-4],[103,1,35],[108,-15,63],[107,-34,90],[107,-55,108],[107,-79,145],[104,-107,162],[92,-144,173],[73,-176,180],[44,-207,182],[19,-220,181],[0,-224,181]],float)
  if row:
   guide[4:,0]*=1.134;guide[5:,1]-=np.linspace(0,38,len(guide[5:]));guide[4:,2]+=np.linspace(1,10,len(guide[4:]))
  guide[4:,2]+=np.array([1,1,1,3,3,4,3,3,3,3,3])
  guide[2:9,1]+=np.array([1,3,2,1,2,2,1])
  side=guide[::-1]*[-1,1,1]
  side[-9:-5,1]+=np.array([.5,5.7,4.2,1.4])
  side[-9:-5,2]+=np.array([1.,3.4,2.5,1.3])
  samples=sample(np.vstack([guide,side[1:]])*.001,np.linspace(0.,1.,460))
  if not M.edition:
   # Keep the beads on top of the silk and pass over the ridges of the
   # clavicle before spacing the knots by arc length.
   from drape_fit import fitted_path
   samples=fitted_path(M,samples+origin,.00665,.00145)-origin
  d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(samples,axis=0),axis=1))]
  count=2*round(d[-1]/.028)
  pos=np.stack([np.interp(np.linspace(0,d[-1],count+1),d,xyz) for xyz in samples.T],axis=1)+origin
  full=norm(np.gradient(pos,axis=0))
  g.wire(thread,pos,.00169,7)
  for i,(p,axis)in enumerate(zip(pos[:-1],full)):
   U=norm(np.cross(axis,[.16,1.,.23]));V=np.cross(U,axis)
   a=np.arange(24)*pi/12;b=np.linspace(.097,pi-.097,12)[:,None]
   radial=(np.sin(a)[:,None]*U+np.cos(a)[:,None]*V)[None,:,:]
   if (i-count//2)%11==0:
    g.oval(raised,p,.0069,14,10)
    for k in [-1,1]:
     c=p+k*.0029*axis
     g.wire(rim,np.vstack([radial[0],radial[0,0]])*.00632+c,.00076,6)
    continue
   groove=.781+.202*np.abs(np.cos(a*3.5+b*.282+i))**.53
   profile=.00639*groove*(1.+.068*np.cos(a*8.-b*12.+i*.14))
   P=p+np.cos(b)[:,:,None]*.00658*axis+(profile*np.sin(b))[:,:,None]*radial
   N=norm(np.cross(np.gradient(P,axis=0),np.roll(P,-1,axis=1)-np.roll(P,1,axis=1)))
   if (N*(P-p)).sum()<0:N*=-1
   g.grid(brown if i%3==1 else old,P,N)
 wear.bind(g)
