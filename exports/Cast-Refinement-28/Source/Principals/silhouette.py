from atelier import *
from jewels import signet,colours

def belt_profile(m):
 """Trace the outside of the pleats at each height of the cord and chains."""
 sides = []
 sk = m.j['skins'][0]
 i = sk['joints'].index(m.nameid('pelvis'))
 center = np.linalg.inv(m.arr(sk['inverseBindMatrices'])[i].reshape(4,4).T)[:3,3]
 center = center + [0.,0.,.037]
 for p in m.j['meshes'][0]['primitives']:
  if m.j['materials'][p['material']]['name'] not in ('Choli','Drape','WovenBorder'):
   continue
  v = m.arr(p['attributes']['POSITION']) - center
  tri = v[m.arr(p['indices']).reshape(-1,3)]
  sides.append(tri[(tri[:,:,1].min(1)<.035)&(tri[:,:,1].max(1)>-.098)])
 tri = np.concatenate(sides)
 heights = np.linspace(-.094,.030,33)
 segments = 240
 angles = np.arange(segments)*(2.*pi/segments)
 x,z = np.sin(angles)[:,None],np.cos(angles)[:,None]
 profiles = []
 for height in heights:
  plane = tri[(tri[:,:,1].min(1)<=height)&(tri[:,:,1].max(1)>height)]
  i,j = plane.reshape(-1,3),np.roll(plane,-1,axis=1).reshape(-1,3)
  crosses = (i[:,1]>height)!=(j[:,1]>height)
  a,b = i[crosses],j[crosses]
  cut = (a+(b-a)*((height-a[:,1])/(b[:,1]-a[:,1]))[:,None]).reshape(-1,2,3)
  start,end = cut.transpose(1,0,2)
  # Intersect the rays with the contour. At any pleat we want the last hit.
  left = z*start[:,0] - x*start[:,2]
  right = z*end[:,0] - x*end[:,2]
  hit = (left>0)!=(right>0)
  cross = (start[:,0]*end[:,2]-end[:,0]*start[:,2])
  radius = np.max(np.divide(cross,left-right,out=np.zeros_like(left),where=hit),axis=1)
  if radius.min()<.075:
   raise ValueError('Open section at the waist')
  # The cord bridges short valleys. Keep the outside of the tallest folds.
  smooth = radius.copy()
  for _ in range(8):
   smooth = .5*smooth+.25*(np.roll(smooth,1)+np.roll(smooth,-1))
  profiles.append(np.maximum(smooth,radius-.00025))
 wall = np.array(profiles)
 def surface(a,h):
  k = (a/(2.*pi))*segments
  left = int(np.floor(k))
  f = k-left
  curve = (1.-f)*wall[:,left%segments]+f*wall[:,(left+1)%segments]
  return np.interp(h,heights,curve)
 return surface

def belt(M):
 follow = belt_profile(M)
 cord = getattr(M,'edition','') in ("SitaForest","FalseSita")
 frame=M.attach("pelvis")
 g=Metalwork(M)
 mats=colours(M,'027055','712011')
 old,gold,rim,emerald,back,lining=mats
 ruby=M.material("Belt rubies",tint('ce1837'),.41,.215)
 pearl=M.material("Belt pearls",tint('fff2d9'),.213,.25)
 def band(angle,y=0,extra=0):
  x=sin(angle);z=cos(angle)
  slope=-.0001-.011*z-.002*x+y
  clearance = .0007 if cord else .0047
  rim = follow(angle,slope)+clearance+extra
  return np.array([x*rim,slope,z*rim+.037])
 if cord:
  # A wrapped cord laid over the exact same tuck.
  dark=M.material("Tamarind binding",tint("4f230f" if M.edition=="SitaForest" else "651126"),.01,.692)
  light=M.material("Palm cord",tint("ab6220" if M.edition=="SitaForest" else "a20d25"),.079,.556)
  for k in range(-2,3):
   g.wire(dark if not k%2 else light,[band(a,.00447*k,.002+.0014*cos(a*6.+k*.81))for a in np.linspace(-pi,pi,126)],.00399,8)
  a=-.61
  knot=band(a,.0,.011)
  g.oval(dark,knot,[.019,.016,.013])
  for k in [-1,0,1]:
   g.wire(light,[knot+[k*.009,.015*cos(t),.013*sin(t)]for t in np.linspace(0,2*pi,21)],.0037)
  for j in [-1,1]:
   p=[knot+[j*(.008+u*.019)-.017*u+.007*sin(u*6.),-.117*u+.018*j*u,.007+.049*u]for u in np.linspace(0.,1.,19)]
   g.wire(light if j==1 else dark,p,.0051)
   g.oval(gold,p[-1],[.008,.006,.008],10,7)
   for i in [-2,-1,0,1,2]:
    g.wire(light,[p[-1]+[u*i*.004,-.04*u,.012*u]for u in np.linspace(0,1,5)],np.linspace(.0038,.0017,5),6)
  g.finish(frame,"Wrapped cord")
  return
 for k in [-1,1]:
  for h in [0,1]:
   g.wire(old if h==0 else rim,[band(a,k*(.012+.003*h),.002*h) for a in np.linspace(-pi,pi,107)],.0036 if not h else .0016)
 g.wire(gold,[band(a,.0,.0)for a in np.linspace(-pi,pi,96)],.011,10)
 for k in range(68):
  a=k*pi/34
  g.oval(lining,band(a,.0,.009),[.0061,.0094,.0056],8,6)
  g.oval(emerald if k%4==0 else ruby,band(a,.0,.0123),[.005,.0076,.0051],9,7)
  g.oval(rim,band(a+.046,0,.011),[.0021,.010,.0021],7,6)
  g.oval(pearl,band(a,-.019,.0033),.0031,8,5)
 for s in [-1,1]:
  for row in range(2):
   def festoon(a):
    t=.129+a*1.203
    y=-.011-(.035+.026*row)*sin(pi*a)
    return band(t*s,y,.005+.003*row)
   g.wire(gold,[festoon(a)for a in np.linspace(0,1,38)],.0014)
   for j in range(31):
    g.oval(rim if row==0 else pearl,festoon(j/30),.0027,8,5)
 mark=band(.0,-.005,.015)
 signet(g,mats,mark,.026)
 g.oval(gold,mark+[0,-.032,.012],[.007,.012,.005])
 g.oval(ruby,mark+[0,-.033,.0155],[.005,.009,.0037])
 for t in np.arange(-5,6):
  q=t*.17
  g.oval(pearl,mark+[.03*sin(q),-.03*cos(q),.009],.0031,8,6)
 g.finish(frame,"Mekhala")

def drapery(M):
 from veil import seam,fall
 # Both meshes use the same nonuniform warp positions at the join.
 edge=seam(M)
 w=len(edge);h=83
 u=edge[None,:];v=np.linspace(0,1,h)[:,None]
 pos=fall(u,v)
 normal=norm(np.cross(np.gradient(pos,axis=1),np.gradient(pos,axis=0)))
 tri=[]
 for j in range(h-1):
  for i in range(w-1):
   n=j*w+i
   tri.extend([[n,n+1,n+w],[n+w,n+1,n+w+1]])
 mat=M.material("Vermilion train",[1.,1.,1.],.041,.571)
 uv=np.stack([u*.5+.5+v*0,v+0*u],2).reshape(-1,2)
 light=.73+.17*np.cos(12.3*u+v*.65)+.07*np.sin(25.*u-2.*v)
 col=light[:,:,None]*tint('b81a30')
 col[np.broadcast_to((abs(u)>.957)|(v>.977),(h,w))]=tint('edac59')
 p=M.primitive(pos.reshape(-1,3),normal.reshape(-1,3),tri,mat,col.reshape(-1,3))
 attrs=p['attributes'];attrs['TEXCOORD_0']=M.put(uv)
 skin=M.j['skins'][0]
 indexes=[skin['joints'].index(M.nameid(k)) for k in ('spine_03','spine_02','pelvis','spine_01')]
 ids=np.tile(np.array(indexes,dtype='<u2'),(w*h,1))
 attrs['JOINTS_0']=add(M.j['accessors'],dict(bufferView=M.block(ids.tobytes()),componentType=5123,count=len(ids),type='VEC4'))
 y=pos[:,:,1].ravel()
 top=np.clip((y-1.168)/.117,0,1);hips=np.clip((1.157-y)/.172,0,1)
 attrs['WEIGHTS_0']=M.put(np.column_stack([top,1.-top-hips,hips,top*.0]))
 M.j['meshes'][0]['primitives'].append(p)
