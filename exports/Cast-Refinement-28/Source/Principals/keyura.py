"""Arm jewellery measured on the archer's bind pose, in metres."""
from atelier import *
from sections import section


def fitted(g,M,bone,label):
 # The angles of the leather cuff follow forearm roll and the elbow bend
 # independently. Sample the weights of the entire underlying ring so the
 # gems and wire see a smooth frame, even across a split skin chart.
 if not hasattr(M,'pronation'):
  return g.finish(M.attach(bone),label)
 idx=g.finish(None,label)
 node=M.j['nodes'][idx]
 node['skin']=0
 sk=M.j['skins'][0]
 root=sk['joints'].index(M.nameid(bone))
 center=np.linalg.inv(M.arr(sk['inverseBindMatrices'])[root].reshape(4,4).T)[:3,3]
 skin=M.j['meshes'][0]['primitives'][0]['attributes']
 x,y,z=M.arr(skin['POSITION']).T
 primitives=M.j['meshes'][node['mesh']]['primitives']
 local=[M.arr(p['attributes']['POSITION']) for p in primitives]
 q=np.vstack(local)
 limits=np.linspace(q[:,0].min(),q[:,0].max(),35)+center[0]
 mask=(abs(y-center[1])<.111)&(x>limits[0]-.03)&(x<limits[-1]+.03)
 joints,weights=[M.arr(skin[k])[mask] for k in ('JOINTS_0','WEIGHTS_0')]
 keys,rev=np.unique(joints,return_inverse=True)
 table=np.zeros((len(weights),len(keys)))
 np.add.at(table,(np.arange(len(weights))[:,None],rev.reshape(-1,4)),weights)
 window=np.exp(-((limits[:,None]-x[mask])/.009)**2)
 rings=window@table/window.sum(1,keepdims=True)
 for points,primitive in zip(local,primitives):
  attributes=primitive['attributes']
  M.set(attributes['POSITION'],points+center)
  w=np.stack([np.interp(points[:,0]+center[0],limits,col) for col in rings.T],1)
  while w.shape[1]<4:
   w=np.column_stack((w,np.zeros(len(w))))
  order=np.argsort(-w,axis=1)[:,:4]
  active=np.take_along_axis(w,order,axis=1)
  ids=keys[np.minimum(order,len(keys)-1)]
  attributes['WEIGHTS_0']=M.put(active/active.sum(1,keepdims=True))
  attributes['JOINTS_0']=add(M.j['accessors'],dict(
    bufferView=M.block(ids.astype('<u2').tobytes()),componentType=5123,
    count=len(points),type='VEC4'))
 return idx


def cabochon(g,centre,side,t,radii,gem,bezel,edge):
 # Build the cup, lip and domed stone on a single local axis. Overlapping
 # ellipsoids let the bronze back show through half of a turquoise stone.
 a,b,h=radii
 U=np.array([side,0.,0.])
 V=np.array([0.,-sin(t),cos(t)])
 W=np.array([0.,cos(t),sin(t)])
 phi=np.arange(20)*pi/10
 dx,dy=np.cos(phi)[:,None]*U,np.sin(phi)[:,None]*V
 def dome(material,profile):
  rows=np.array([centre+f*(dx*a+dy*b)+W*z for f,z in profile])
  normals=norm(np.cross(np.roll(rows,-1,1)-np.roll(rows,1,1),np.gradient(rows,axis=0)))
  if np.mean(normals[-1]@W)<0.:normals*=-1.
  g.grid(material,rows,normals)
 dome(bezel,[(.84,-.003),(1.,.00005),(.962,.0017),(.83,.0022)])
 dome(gem,[(.877,.00173),(.798,.0021+h*.23),(.63,.0021+h*.51),
            (.446,.0021+h*.80),(.22,.0021+h*.95),(.002,.0021+h)])
 g.wire(edge,[centre+.883*(a*U*cos(k)+b*V*sin(k))+.00214*W for k in np.linspace(0.,2*pi,27)],.00065,7)

def cleanup(M):
 # Replace the old placeholders at both wrists and ears. Retain the plait,
 # the shoulder beads, waist jewellery and the parting on the forehead.
 source=M.j['meshes'][0]
 keep=[]
 for p in source['primitives']:
  mat=M.j['materials'][p['material']]['name']
  if mat=='BraidedBindings':continue
  if mat in ('MalaThread','KnotBinding','Rudraksha'):
   v=M.arr(p['attributes']['POSITION']);tri=M.arr(p['indices']).reshape(-1,3)
   x,y,z=v[tri].mean(1).T
   exc=(abs(x)>.24)&(y>1.32)
   if mat=='KnotBinding':
    exc|=(y>1.63)&(y<1.717)&(abs(x)>.063)
    exc|=(y>1.273)&(y<1.602)
   p['indices']=M.put(tri[~exc].ravel(),True)
  keep.append(p)
 source['primitives']=keep
def keyura(M,mats,side,blue,upper_only=False):
 old,gold,pale,stone,hide,red=mats
 s=1 if side=='l' else -1
 # Repousse ornaments sit on a contoured upper arm. A double strand of
 # twisted wire follows the edge and returns under a central flower.
 g=Metalwork(M)
 band=section(M,'upperarm_'+side,np.linspace(.096,.143,9),[.007,.003],.075,.00137)
 def upper(t,x=.0,r=.0):return band(t,.12+x,r)
 for width in [-1,1]:
  theta=np.linspace(.0,2*pi,83)
  g.wire(gold,[upper(t,width*.0132) for t in theta],.00318,9)
  g.wire(pale,[upper(t,width*.0166) for t in theta],.00133,7)
  g.wire(hide,[upper(t,width*.0064,-.00063)for t in theta],.00597,8)
 for j in range(22):
  a=j*pi/11
  for offset in [-1,1]:
   g.wire(old,[upper(t,.0098*offset*cos((t-a)*11),.0038)for t in np.linspace(a,a+pi/11,9)],.0017,6)
  g.oval(pale if j%2 else gold,upper(a+.145,0,.0051),.0033,7,5)
 for t in [1.19,-1.11]:
  g.oval(old,upper(t,0,.002),[.022,.0118,.010],16,10)
  for k in range(12):
   angle=k*pi/6
   edge=upper(t+.228*cos(angle),.020*sin(angle),.006)
   g.wire(gold,[upper(t,0,.012),edge],[.00498,.002],7)
   g.oval(pale,edge,.0025,8,5)
  cabochon(g,upper(t,0,.011),s,t,(.0134,.0134,.0071),stone,gold,pale)
 fitted(g,M,'upperarm_'+side,'Sunflower armlet '+side)
 if upper_only:return
 # Articulated bracers. Use the smaller guard on the string hand.
 short=blue and side=='r'
 g=Metalwork(M)
 extension=getattr(M,'radius_gain',0.)
 cuff=section(M,'lowerarm_'+side,np.linspace(.036,.169+extension,16),[0.,.005],.046,.00197)
 def wrist(t,u,r=0.):
  level=.036+.127*u if not short else .086+.082*u
  # Keep the rolled edge past the elbow flexion zone even at full guard.
  lift=(.032 if not short and extension else 0.)*(1.-u)
  return cuff(t,level+extension*(.52+.48*u)+lift,r+(.0016*(1.-u)**3 if extension else 0.))
 steps=np.linspace(0,1,15);ts=np.arange(48)*2*pi/48
 mat=np.array([[wrist(t,u)for t in ts]for u in steps])
 g.grid(hide,mat,norm(np.array([[[.164*s,cos(t),sin(t)]for t in ts]for u in steps])))
 for h in [0.,1.]:
  inward=1-2*h
  for space,m,r in [(0.,old,.0043),(.04,pale,.00142),(.071,gold,.0022),(.113,old,.00134)]:
   g.wire(m,[wrist(t,h+space*inward,.0009)for t in np.linspace(0,2*pi,49)],r,7)
 for i in range(10):
  t=i*pi/5
  for j in [-1,1]:
   path=np.linspace(.0,1.,12)
   g.wire(gold,[wrist(t+j*.266*sin(pi*x),.13+x*.74,.00104)for x in path],.0011+.00056*np.sin(pi*path),6)
  for u in [.131,.862]:g.oval(pale,wrist(t,u,.0024),.00228,7,5)
  cabochon(g,wrist(t,.487,.0016),s,t,(.0113,.0067,.0049),stone if i%2==0 else gold,old,pale)
 fitted(g,M,'lowerarm_'+side,'Archers guard '+side)
 # Narrow anklet. Use the shin joint, leaving ankle flexion unrestricted.
 g=Metalwork(M)
 lower=section(M,'calf_'+side,np.linspace(-.374,-.349,7),[s*.011,-.051],.044,.00184)
 def step(t,h,r=0.):return lower(t,-.36+h+.004*cos(t),r)
 for h,mat in [(-.006,old),(.0,gold),(.0034,pale)]:
  g.wire(mat,[step(t,h)for t in np.linspace(.0,2*pi,46)],.00342 if h<.002 else .0016,7)
 for j in range(16):
  g.oval(gold if j%2 else pale,step(j*pi/8,-.011),.00351,8,5)
 g.finish(M.attach('calf_'+side),'Gilt anklet '+side)
