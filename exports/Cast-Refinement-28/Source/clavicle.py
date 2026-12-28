"""Continuous shape field between the head socket and the acromion."""
from atelier import *
def ramp(x,a,b):
 v=np.clip((x-a)/(b-a),0.,1.)
 return v*v*(3.-2.*v)
def contour(M,h):
 body=M.j['meshes'][0]['primitives'][0]
 joint=M.j['skins'][0]['joints'].index(M.nameid('Head'))
 shift=np.linalg.inv(M.arr(M.j['skins'][0]['inverseBindMatrices'])[joint].reshape(4,4).T)[:3,3]
 for face,mesh in enumerate((body,h['primitives'][0])):
  attrs=mesh['attributes']
  q=M.arr(attrs['POSITION'])
  pts=q+shift if face else q.copy()
  x,y,z=pts.T
  front=z+.012
  u=np.abs(x)
  radius=np.hypot(x,front)
  mask=ramp(y,1.525,1.613)*(1.-ramp(y,1.634,1.691))*(1.-ramp(radius,.054,.091))
  # Taper through the throat and lift the two cords towards the ears.
  az=np.abs(np.arctan2(x,front))
  cord=np.exp(-np.square((az-.51-5.46*(y-1.575))/.207))
  f=mask*(.039*cord-.102)
  q[:,0]+=x*f
  q[:,2]+=front*.618*f
  # Constrain the throat on both sides of the original topology to a
  # continuously tapered section. The chin and clavicle remain outside it.
  u=q[:,0];w=front*(1.+.618*f)
  rad=np.maximum(np.hypot(u,w),1.e-5)
  cs=w/rad
  level=.0143-.01335*cs-.00143*cs*cs-.00274*cs*cs*cs
  h=y-1.6
  skin=ramp(h,-.033,-.007)*(1.-ramp(h,.023,.054))
  skin*=1.-ramp(rad,.062,.076)
  line=h-level
  sleeve=ramp(line,-.031,-.009)*(1.-ramp(line,.012,.036))*(1.-ramp(rad,.062,.074))
  fair=np.maximum(skin,sleeve)
  zyg=.05185+.0025*cs+.00078*cs*cs+.00084*cord
  zyg+=np.clip(-.143*h+4.86*h*h,-.00113,.0068)
  bridge=1.+fair*(zyg/rad-1.)
  q[:,0]=u*bridge
  q[:,2]=(w*bridge-.012)+(0. if not face else -shift[2])
  if not face:
   sk=M.j['skins'][0]
   J=M.arr(attrs['JOINTS_0']);W=M.arr(attrs['WEIGHTS_0'])
   # Preserve the head transform through the first four millimetres at
   # the common rest edge. Distribute the pivot below it towards the neck.
   amount=ramp(line,-.059,-.005)
   area=ramp(line,-.054,-.021)*(1.-ramp(rad,.062,.078))*(1.-ramp(h,.043,.061))
   sel=np.flatnonzero(area>.001)
   values=np.zeros((len(sel),len(sk['joints'])))
   np.add.at(values,(np.arange(len(sel))[:,None],J[sel]),W[sel]*(1.-area[sel,None]))
   for name,k in [('Head',amount),('neck_01',1.-amount)]:
    values[:,sk['joints'].index(M.nameid(name))]+=area[sel]*k[sel]
   use=np.argsort(-values,axis=1)[:,:4];val=np.take_along_axis(values,use,1)
   J[sel]=use;W[sel]=val/val.sum(1,keepdims=True)
   M.set(attrs['JOINTS_0'],J);M.set(attrs['WEIGHTS_0'],W)
  if not face:fair_base(M,mesh,q)
  n=M.arr(attrs['NORMAL']).copy()
  unit=norm(np.stack((x*1.06,.005-1.43*(y-1.607),front),1))
  zone=ramp(y,1.555,1.593)*(1.-ramp(y,1.629,1.668))*(1.-ramp(radius,.066,.088))
  n=norm(n*(1.-zone[:,None])+zone[:,None]*unit)
  M.set(attrs['POSITION'],q)
  M.set(attrs['NORMAL'],n)
  if 'TANGENT' in attrs:
   a=M.arr(attrs['TANGENT'])
   a[:,:3]=norm(a[:,:3]-n*np.sum(a[:,:3]*n,axis=1)[:,None])
   M.set(attrs['TANGENT'],a)

def cloak(M):
 body=M.j['meshes'][0]['primitives'][0]['attributes']
 pts=M.arr(body['POSITION'])
 show=(pts[:,1]>1.295)&(np.abs(pts[:,0])<.314)&(np.abs(pts[:,0])>.062)
 n=M.arr(body['NORMAL'])[show]
 xyz=pts[show].astype('f4')
 b=M.arr(body['JOINTS_0'])[show];w=M.arr(body['WEIGHTS_0'])[show]
 sk=M.j['skins'][0];N=len(sk['joints'])
 subset=np.unique(b);b=np.searchsorted(subset,b)
 bones=np.zeros((len(xyz),len(subset)),dtype='f4')
 np.add.at(bones,(np.arange(len(xyz))[:,None],b),w)
 for mesh in M.j['meshes'][:2]:
  for p in mesh['primitives']:
   mat=M.j['materials'][p['material']]['name']
   if mat not in ('Leather','RoadIndigo','RoadSaffron','MalaThread','Rudraksha'):continue
   a=p['attributes']
   v=M.arr(a['POSITION']);j=M.arr(a['JOINTS_0']);u=M.arr(a['WEIGHTS_0'])
   x,y,z=v.T
   area=ramp(y,1.369,1.482)*ramp(abs(x),.058,.109)*(1.-ramp(abs(x),.241,.311))
   pick=np.flatnonzero((area>.0)&(abs(z)<.162))
   if not len(pick):continue
   clothed=mat not in ('MalaThread','Rudraksha')
   for lo in range(0,len(pick),128):
    idx=pick[lo:lo+128]
    q=v[idx]
    D=(q**2).sum(1)[:,None]+(xyz**2).sum(1)-2*(q@xyz.T)
    near=np.argpartition(D,8,axis=1)[:,:8]
    f=np.maximum(1.e-6,np.take_along_axis(D,near,axis=1)+.00009)**-1.81;f/=f.sum(1,keepdims=True)
    gain=area[idx,None]
    weight=np.zeros((len(q),N))
    np.add.at(weight,(np.arange(len(q))[:,None],j[idx]),u[idx]*(1.-gain))
    weight[:,subset]+=np.sum(bones[near]*f[:,:,None],axis=1)*gain
    use=np.argsort(-weight,axis=1)[:,:4]
    val=np.take_along_axis(weight,use,axis=1)
    j[idx]=use;u[idx]=val/np.maximum(val.sum(1,keepdims=True),1.e-7)
    if clothed:
     center=np.sum(xyz[near]*f[:,:,None],1)
     up=norm(np.sum(n[near]*f[:,:,None],1))
     gap=((q-center)*up).sum(1,keepdims=True)
     room=.0105 if mat=='Leather' else .00907
     v[idx]=q+gain*up*np.clip(room-gap,-.011,.015)*.899
   if mat=='Leather':
    vx,vy,vz=v.T
    side=ramp(vy,1.486,1.527)*(1.-ramp(vz,.096,.129))
    side*=ramp(-vx,.079,.116)*(1.-ramp(-vx,.223,.274))
    v[:,1]+=side*.0068
    v[:,2]+=side*np.tanh((vz+.002)*21.)*.0047
    v[:,0]-=side*.0063
   M.set(a['JOINTS_0'],j);M.set(a['WEIGHTS_0'],u);M.set(a['POSITION'],v)

def fair_base(M,mesh,q):
 # Redistribute a compressed export ring where the old neck turns into
 # the breast. Weld only the geometry and weights, never the UV charts.
 attr=mesh['attributes']
 y=q[:,1];phi=np.hypot(q[:,0],q[:,2]+.012)
 mask=ramp(y,1.505,1.55)*(1.-ramp(y,1.578,1.595))*(1.-ramp(phi,.085,.131))
 use=np.flatnonzero(mask>0.)
 order=M.arr(mesh['indices']).reshape(-1,3)
 valid=order[(mask[order]>0).any(1)]
 index,local=np.unique(valid,return_inverse=True)
 local=local.reshape(-1,3)
 _,unique,alias=np.unique(np.rint(q[index]*1.e5).astype(int),axis=0,return_index=True,return_inverse=True)
 unique=index[unique];alias=alias.ravel()
 tri=alias[local]
 edges=np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]])
 edge=np.unique(np.concatenate([edges,edges[:,::-1]]),axis=0)
 u,v=edge.T
 count=np.maximum(1,np.bincount(u,minlength=len(unique)))[:,None]
 x=q[unique].copy()
 taper=mask[unique,None]
 J=M.arr(attr['JOINTS_0']);W=M.arr(attr['WEIGHTS_0'])
 active,back=np.unique(J[unique],return_inverse=True)
 weight=np.zeros((len(x),len(active)))
 np.add.at(weight,(np.arange(len(x))[:,None],back.reshape(-1,4)),W[unique])
 def smooth(a,f,n):
  for _ in range(n):
   ab=np.zeros_like(a)
   np.add.at(ab,u,a[v])
   a+=f*(ab/count-a)
  return a
 x=smooth(x,.59*taper,18)
 weight=smooth(weight,.562*taper,13)
 # Restore the breadth of the root at the anterior border of the trapezius.
 unit=norm(x[:,[0,2]]+[.0,.014])
 x[:,0]+=taper[:,0]*unit[:,0]*.0026
 x[:,2]+=taper[:,0]*unit[:,1]*.0017
 q[index]=x[alias]
 undo=np.argsort(-weight,axis=1)[:,:4]
 use=np.take_along_axis(weight,undo,1)
 W[index]=(use/np.maximum(1.e-7,use.sum(1,keepdims=True)))[alias]
 J[index]=active[undo][alias]
 M.set(attr['JOINTS_0'],J);M.set(attr['WEIGHTS_0'],W)
