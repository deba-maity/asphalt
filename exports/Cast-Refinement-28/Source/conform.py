"""Measure the rest-pose body and project the costume into its personal envelope."""
from atelier import *
class Surface:
 def __init__(self,M):
  pieces=[]
  for p in M.j['meshes'][0]['primitives']:
   if M.j['materials'][p['material']]['name']!='Skin':continue
   v=M.arr(p['attributes']['POSITION'])
   pieces.append(v[M.arr(p['indices']).reshape(-1,3)])
  cells=np.vstack(pieces)
  self.cells=cells[(cells[:,:,1].max(1)>1.014)&(np.abs(cells[:,:,0]).min(1)<.29)]
 def grid(self,sel):
  axes=[a for a in range(3)if a!=sel]
  elev=self.cells[:,:,sel].copy()
  tri=self.cells[:,:,axes]
  out=np.full((211,341),-.37)
  offsets=np.array([.341,-.983]) if sel==2 else np.array([.341,.201])
  tri=(tri+offsets)*np.array([500.,300. if sel==2 else 474.])
  start=np.maximum(np.floor(tri.min(1)).astype(int),[0,0])
  end=np.minimum(np.ceil(tri.max(1)).astype(int),[340,210])
  for (p,a,b),e,(l,t),(r,h)in zip(tri,elev,start,end):
   if r<l or h<t:continue
   x,y=a-p;u,v=b-p
   det=x*v-y*u
   if abs(det)<1.e-9:continue
   uu=np.arange(l,r+1)-p[0];vv=np.arange(t,h+1)[:,None]-p[1]
   L=(uu*v-vv*u)/det;R=(vv*x-uu*y)/det
   z=np.where((L>=-.0001)&(R>=-.0001)&(L+R<=1.0001),e[0]+(e[1]-e[0])*L+(e[2]-e[0])*R,-.37)
   out[t:h+1,l:r+1]=np.maximum(out[t:h+1,l:r+1],z)
  return out
 def prepare(self):
  self.front=self.grid(2)
  self.top=self.grid(1)
  return self
 def forward(self,x,y):
  i=round((x+.341)*500);j=round((y-.983)*300)
  if not 1<=i<340 or not 1<=j<210:return -.37
  return float(self.front[j-1:j+2,i-1:i+2].max())
 def shoulder(self,x,z):
  i=round((x+.341)*500);j=round((z+.201)*474)
  if not 1<=i<340 or not 1<=j<210:return -.37
  return float(self.top[j-1:j+2,i-1:i+2].max())

def inherit(M,primitives,blend=False):
 # Bind the shoulder cloth to the same mix of clavicle, spine, upper arm and bend helpers
 # as the skin directly underneath it. Lower hanging pieces keep their drape weights.
 body=next(p['attributes'] for p in M.j['meshes'][0]['primitives']if M.j['materials'][p['material']]['name']=='Skin')
 x=M.arr(body['POSITION']);show=(x[:,1]>1.34)&(x[:,1]<1.606)&(abs(x[:,0])<.282)
 x=x[show].astype(np.float32)
 groups=M.arr(body['JOINTS_0'])[show];amts=M.arr(body['WEIGHTS_0'])[show]
 groupids=np.unique(groups)
 n=len(x)
 weights=np.zeros((n,len(groupids)),np.float32)
 np.add.at(weights,(np.arange(n)[:,None],np.searchsorted(groupids,groups)),amts)
 for prim in primitives:
  if prim.get('extras',{}).get('garment') not in ('Uttariya','Pectoral and waistband','Kingly mantle','Cuirass'):continue
  a=prim['attributes'];v=M.arr(a['POSITION'])
  take=np.flatnonzero((v[:,1]>1.325)&(abs(v[:,0])>.032)) if blend else np.flatnonzero((v[:,1]>1.367)&(abs(v[:,0])>.054))
  if not len(take):continue
  js=M.arr(a['JOINTS_0']).copy()
  ws=M.arr(a['WEIGHTS_0']).copy()
  marks,lookup=np.unique(np.round(v[take]*381).astype(int),axis=0,return_inverse=True)
  merged=marks/381.
  chosen=np.zeros((len(marks),4),dtype=js.dtype);strength=np.zeros_like(chosen,dtype=ws.dtype)
  for j in range(0,len(marks),192):
   sel=slice(j,j+192);p=merged[sel]
   ds=np.sum((p[:,None,:]-x[None,:,:])**2,axis=-1)
   ix=np.argpartition(ds,5,axis=1)[:,:6]
   metric=(np.take_along_axis(ds,ix,axis=1)+.000081)**-1.79
   avg=(weights[ix]*metric[:,:,None]).sum(1)/metric.sum(1)[:,None]
   q=np.argsort(-avg,axis=1)[:,:4]
   ws0=np.take_along_axis(avg,q,axis=1)
   chosen[sel]=groupids[q]
   strength[sel]=ws0/np.maximum(1.e-8,ws0.sum(1,keepdims=True))
  dst,amt=chosen[lookup.ravel()],strength[lookup.ravel()]
  if blend:
   # A hard change of binding across the pec causes a visible crease when
   # the torso turns. Feather over two folds, including the metal border.
   from Principals.proportions import ramp
   mix=ramp(v[take,1],1.325,1.419)*ramp(abs(v[take,0]),.032,.083)
   fade=mix<1.
   if fade.any():
    old=take[fade]
    ix=np.arange(len(old))[:,None]
    both=np.zeros((len(old),len(M.j['skins'][0]['joints'])),dtype='f4')
    alpha=mix[fade,None]
    np.add.at(both,(ix,dst[fade]),alpha*amt[fade])
    np.add.at(both,(ix,js[old]),(1.-alpha)*ws[old])
    top=np.argsort(-both,axis=1)[:,:4]
    selected=both[ix,top]
    dst[fade]=top
    amt[fade]=selected/np.maximum(selected.sum(1,keepdims=True),1.e-8)
  js[take]=dst;ws[take]=amt
  M.set(a['WEIGHTS_0'],ws)
  M.set(a['JOINTS_0'],js)
