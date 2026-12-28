from atelier import *

def padma(M):
 g=Metalwork(M)
 heart=M.material("Padma | nectar",tint('efa834'),.081,.445)
 seed=M.material("Padma | pollen",tint('ffe39a'),.037,.52)
 leaf=M.material("Padma | sepals",tint("3c6442"),.012,.49)
 petal=M.material("Padma | rose",[1,1,1],.0,.518)
 g.oval(leaf,[0,.026,.0],[.036,.019,.035],14,8)
 g.oval(heart,[0,.064,0],[.023,.012,.023],17,10)
 for i in range(38):
  angle=i*pi/19
  r=.014+.006*sin(i*2.47)
  x,z=r*sin(angle),r*cos(angle)
  p=np.array([x,.069+sin(i*2.17)*.004,z])
  g.wire(heart,[[x*.8,.043,z*.8],p],.00143,5)
  g.oval(seed,p,[.0019,.0031,.0019],7,5)
 v=np.linspace(0.,1.,18)[:,None];u=np.linspace(-1,1,12)[None,:]
 pts=[];tri=[];normals=[];cols=[];start=0
 for i,(n,wide,reach,rise,y) in enumerate([(7,.023,.084,.029,.017),(11,.027,.087,.067,.026),(10,.026,.069,.09,.030),(9,.022,.046,.103,.038),(6,.017,.026,.095,.044)]):
  for k in range(n):
   a=(2*pi*k/n)+i*.86
   s=sin(a);c=cos(a)
   bend=sin(k*19.3+i*2)
   rib=np.exp(-(u/.26)**2)
   side=wide*(.135+.865*np.sin(v*pi)**.626)*u*(1.+.053*bend)
   run=.008+reach*(v**(.7 if i<2 else .898))-(u*u)*.0091*np.sin(v*pi)+rib*.002*np.sin(v*pi)
   height=y+rise*(v-.13*v*v)-.007*(1.-u*u)*np.sin(v*pi)+.005*side/wide+bend*.006*v*v
   xyz=np.stack([s*run+c*side,height,c*run-s*side],2)
   normal=norm(np.cross(np.gradient(xyz,axis=0),np.gradient(xyz,axis=1)))
   pts.append(xyz.reshape(-1,3));normals.append(normal.reshape(-1,3))
   light=tint('ffeacc' if i==4 else 'ffcabf')
   base=tint('ef3266' if i<3 else 'fc6188')
   weight=np.clip(v**1.04*.75+.258*abs(u)+.031*np.sin(31*u+v*3.)+.048*bend,0.,1.)[:,:,None]
   color=light*(1-weight)+base*weight
   if not i: color=tint('89b96a')*(1-weight)+tint('27735c')*weight
   cols.append((color*(.49+.51*np.sqrt(v[:,:,None]))).reshape(-1,3))
   for j in range(17):
    for h in range(11):
     r=start+j*12+h
     tri.extend([[r,r+12,r+1],[r+12,r+13,r+1]])
   start+=len(pts[-1])
 tray=M.node("Lotus",None)
 parent=M.node('Pankaja',[M.primitive(np.vstack(pts),np.vstack(normals),np.array(tri),petal,np.vstack(cols))],tray,translation=[0.,.0018,0.])
 g.finish(parent,'Saffron heart')
 M.j['nodes'][parent]['scale']=[.827,.938,.827]
 thali(M,tray)
 M.flower=tray

def thali(M,parent):
 # Repousse petals follow the concave base, a small raised lip sits
 # between the terminal thumb arcs. Dimensions in millimetres.
 from jewels import colours
 bronze,gold,high,gem,*_=colours(M,'910625','381416')
 g=Metalwork(M)
 def dish(t,r,lift=0.):
  return np.array([r*sin(t),-3.43+18.*(r/88.)**2.4+lift,r*cos(t)])*.001
 ts=np.arange(144)*pi/72
 p=np.array([[dish(t,r)for t in ts]for r in np.linspace(.016,88.,18)])
 nn=norm(np.cross(np.gradient(p,axis=0),np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)))
 g.grid(bronze,p,nn)
 g.grid(gold,p+[0,.0016,0],-nn)
 for r,h,w,mat in [(88.1,.8,1.94,gold),(88.1,2.02,.61,high),(84.,-.3,.72,high),(74.,-.2,1.17,gold),(73.,-1.1,.48,high),(44.,.14,.88,gold),(42.,-.1,.46,high)]:
  g.wire(mat,[dish(t,r,h)for t in np.linspace(0.,2.*pi,146)],w*.001,7)
 for i in range(36):
  angle=i*pi/18
  g.oval(gem,dish(angle,79.,-.26),[.0032,.0021,.0032],9,7)
  for s in [-1,1]:
   pts=[dish(angle+s*(.028+.042*sin(v*pi)),45.+28.*v,-.4) for v in np.linspace(0.,1.,9)]
   g.wire(gold,pts,.000967,6)
  g.oval(high,dish(angle,63.,-.76),.00158,8,6)
  for j in [-1,0,1]:
   g.oval(high,dish(angle+j*.05818,89.32,.54),.00116,8,5)
 g.finish(parent,"Gilt offering plate")
