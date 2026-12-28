"""Continue the exposed skin over the clavicles beneath the rolled neckline."""
from atelier import *
def facing(M):
 pr=M.j['meshes'][0]['primitives'][0]
 a=pr['attributes']
 p=M.arr(a['POSITION'])
 tri=M.arr(pr['indices']).reshape(-1,3)
 # Weld repeated texture coordinates for boundary detection only.
 edges=np.vstack([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]])
 keyed,inv=np.unique(np.round(p*1000.,2),axis=0,return_inverse=True)
 weld=inv.flatten()[edges]
 _,ii,ct=np.unique(np.sort(weld,axis=1),axis=0,return_index=True,return_counts=True)
 boundary=edges[ii[ct==1]]
 x,y,z=p.T
 pick=(y>1.54)&(y<1.599)&(abs(x)<.089)&(z>-.03)&(np.hypot(x,z)>.056)
 end=boundary[pick[boundary].all(1)]
 use,corners=np.unique(end.flatten(),return_inverse=True)
 corners=corners.reshape(-1,2)
 # Continue under the piping. Keep the front slope out of the gold.
 bands=[p]
 rim=next(e['attributes']for e in M.j['meshes'][0]['primitives']if M.j['materials'][e['material']]['name']=='WovenBorder')
 border=M.arr(rim['POSITION'])
 mask=(border[:,1]>1.538)&(abs(border[:,0])<.119)
 ids=np.flatnonzero(mask)
 dist=np.linalg.norm(p[use,None,:]-border[None,ids,:],axis=2)
 nearest=ids[np.argmin(dist,axis=1)]
 # Cut to the inside of the actual rolled edge. Anchor the last loop
 # on the same joint weights as the border to avoid shoulder lift.
 factors=np.exp(-np.square(dist/.0052))
 factors/=np.maximum(1e-16,factors.sum(1,keepdims=True))
 goal=factors@border[ids]-[0.,.0017,.00076]
 skip=dist.min(1)>.013
 goal[skip]=p[use[skip]]+[0.,-.0025,-.0017]
 for k in [.34,.66,1.]:
  q=p[use]*(1.-k)+goal*k
  bands.append(q)
 offset=len(p)+corners
 stack=[tri]
 for t in range(3):
  ij=offset+t*len(use)
  prev=end if t==0 else ij-len(use)
  stack += [np.column_stack([prev[:,1],prev[:,0],ij[:,0]]),np.column_stack([prev[:,1],ij[:,0],ij[:,1]])]
 for key,ref in list(a.items()):
  data=M.arr(ref)
  if key=='POSITION':data=np.vstack(bands)
  else:
   data=np.vstack([data,data[use],data[use],data[use]])
  if key in ('JOINTS_0','WEIGHTS_0'):
   keep=np.flatnonzero(~skip)
   tail=M.arr(rim[key])[nearest[keep]]
   data[len(p)+2*len(use)+keep]=tail
  if key=='JOINTS_0':a[key]=add(M.j['accessors'],dict(bufferView=M.block(data.astype('<u2').tobytes()),componentType=5123,count=len(data),type='VEC4'))
  else:a[key]=M.put(data)
 for key,ref in list(pr.get('extras',{}).get('stage',{}).items()):
  data=M.arr(ref)
  if len(data)==len(p):pr['extras']['stage'][key]=M.put(np.vstack([data,data[use],data[use],data[use]]))
 pr['indices']=M.put(np.vstack(stack).ravel(),True)

def clasp(M):
 # Match the shoulder border rather than the head. Follow the folded
 # metal across the shoulder and tuck the fastening into the pallu.
 from mallika import bind,petal
 from collections import defaultdict
 rim=next(e['attributes']for e in M.j['meshes'][0]['primitives']if M.j['materials'][e['material']]['name']=='WovenBorder')
 p=M.arr(rim['POSITION'])
 ix=np.argmin(np.linalg.norm(p-[.072,1.559,.048],axis=1))
 ids=M.arr(rim['JOINTS_0'])[ix]
 weights=M.arr(rim['WEIGHTS_0'])[ix]
 formal=M.edition in ('SitaQueen','SitaCourtyard')
 g=Metalwork(M)
 gold=M.material('Forge | shoulder pin',tint('d99841' if formal else 'bd7832'),.72,.314)
 rim=M.material('Forge | edge',tint('ffd67d'),.661,.297)
 jewel=M.material('Enamel',tint('047761' if M.edition=='SitaCourtyard' else '8f183a'),.114,.193)
 nacre=M.material('Seed pearls',tint('ffedc3'),.27,.296)
 shadow=M.material('Bronze backing',tint('80401b'),.526,.42)
 mid=np.array([.072,1.559,.056])
 n=norm(np.array([-.156,.651,.787]))
 a=norm(np.cross([0,1,0],n));b=np.cross(n,a)
 def ring(t,r,h):return mid+r*(a*cos(t)+b*sin(t))+n*h
 scale=1. if formal else .731
 g.oval(shadow,mid,[.013*scale,.009*scale,.012*scale],17,12)
 for width,hue in [(.014,shadow),(.0137,gold),(.0096,rim)]:
  g.wire(hue,[ring(t,width*scale,.006*scale)for t in np.linspace(0,pi*2,37)],.00161*scale,7)
 for j in range(9):
  t=j*pi*2/9.
  petal(g,gold,mid+n*.006*scale,n,.015*scale,t,.121,.041)
  g.oval(nacre if formal else rim,ring(t,.012*scale,.011*scale),.00242*scale,10,7)
 g.oval(rim,mid+n*.010*scale,[.0081*scale,.0084*scale,.0064*scale],20,11)
 g.oval(jewel,mid+n*.013*scale,.0059*scale,20,12)
 tracks=defaultdict(list)
 for mat,parts in g.geometry.items():
  for v,normal,tri in parts:tracks[mat].append((np.tile(ids,(len(v),1)),np.tile(weights,(len(v),1))))
 bind(M,g,tracks)
