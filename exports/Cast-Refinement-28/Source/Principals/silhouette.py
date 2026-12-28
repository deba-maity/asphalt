from atelier import *
from jewels import signet,colours

def belt(M):
 frame=M.attach("pelvis")
 g=Metalwork(M)
 mats=colours(M,'027055','712011')
 old,gold,rim,emerald,back,lining=mats
 ruby=M.material("Belt rubies",tint('ce1837'),.41,.215)
 pearl=M.material("Belt pearls",tint('fff2d9'),.213,.25)
 def band(angle,y=0,extra=0):
  x=sin(angle);z=cos(angle)
  slope=-.0001-.011*z-.002*x+y
  r=np.interp(np.degrees(np.arccos(z)),[0,20,40,60,80,100,120,140,160,180],[.124,.133,.146,.158,.162,.165,.16,.145,.14,.139])
  rim=r+extra-.36*min(slope,.0)+.005*max(z,.0)**2
  return np.array([x*rim,slope,z*rim+.037])
 if getattr(M,"edition","") in ("SitaForest","FalseSita"):
  # A wrapped cord laid over the exact same tuck.
  dark=M.material("Tamarind binding",tint("4f230f" if M.edition=="SitaForest" else "651126"),.01,.692)
  light=M.material("Palm cord",tint("ab6220" if M.edition=="SitaForest" else "a20d25"),.079,.556)
  for k in range(-2,3):
   g.wire(dark if not k%2 else light,[band(a,.00447*k,.002+.0022*cos(a*6.+k*.81))for a in np.linspace(-pi,pi,126)],.00399,8)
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
 # Fan from both shoulder pins into a longer pleated train. The same
 # folds are used by the main silk and the raised embroidered border.
 w=91;h=54
 u=np.linspace(-1,1,w)[None,:];v=np.linspace(0,1,h)[:,None]
 a=u*(1.459-.153*v)
 t=8.5*a+.26*np.sin(12*v+3*a)
 height=1.423-v*(1.077-.109*u-.057*u**2)+.014*np.sin(11*a)*v
 depth=.117+.206*v**.92+.023*np.sin(7*v)
 breadth=.189+.087*v+.032*v*v-.068*(1.-np.clip(v/.198,0.,1.))**2
 rib=(.007+.012*v)*np.sin(t)+.0041*np.cos(2*t+.5)
 x=np.sin(a)*(breadth+rib)+.043*np.sin(6.63*v)*v+.084*v**2
 z=-depth*(.42+.58*np.cos(a))-rib-.027*v-.009
 pos=np.stack([x,height,z],2)
 normal=norm(np.cross(np.gradient(pos,axis=0),np.gradient(pos,axis=1)))
 tri=[]
 for j in range(h-1):
  for i in range(w-1):
   n=j*w+i
   tri.extend([[n,n+w,n+1],[n+w,n+w+1,n+1]])
 mat=M.material("Vermilion train",[1.,1.,1.],.041,.571)
 uv=np.stack([u*.5+.5+v*0,v+0*u],2).reshape(-1,2)
 light=.66+.24*np.cos(t)+.09*np.sin(2*t)
 col=light[:,:,None]*tint('b81a30')
 col[np.broadcast_to((abs(u)>.957)|(v>.977),(h,w))]=tint('edac59')
 p=M.primitive(pos.reshape(-1,3),normal.reshape(-1,3),tri,mat,col.reshape(-1,3))
 attrs=p['attributes'];attrs['TEXCOORD_0']=M.put(uv)
 skin=M.j['skins'][0]
 indexes=[skin['joints'].index(M.nameid(k)) for k in ('spine_03','spine_02','pelvis','spine_01')]
 ids=np.tile(np.array(indexes,dtype='<u2'),(w*h,1))
 attrs['JOINTS_0']=add(M.j['accessors'],dict(bufferView=M.block(ids.tobytes()),componentType=5123,count=len(ids),type='VEC4'))
 y=height.ravel()
 top=np.clip((y-1.207)/.15,0,1);hips=np.clip((1.157-y)/.172,0,1)
 attrs['WEIGHTS_0']=M.put(np.column_stack([top,1.-top-hips,hips,top*.0]))
 M.j['meshes'][0]['primitives'].append(p)
