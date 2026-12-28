from atelier import *
def set_jewels(M,gem):
 gold=M.material("Fire gilding",tint('d6923f'),.64,.26)
 pearl=M.material("Dew",tint('fff0bf'),.28,.22)
 stone=M.material("Cabochon",tint(gem),.39,.17)
 deep=M.material("Patina",tint('532e1c'),.71,.33)
 return gold,pearl,stone,deep
def eagle(M,r):
 g=Metalwork(M)
 gold,pearl,stone,deep=set_jewels(M,r['gem'])
 # The forehead slopes steeply into the culmen. The circlet lies in that oblique plane.
 def arch(t,offset=.0):
  return np.array([.19*sin(t),.152+.043*cos(t)+offset*.69,-.032+.198*cos(t)-offset*.85])
 for offset,radius,mat in [(-.008,.004,gold),(.005,.006,deep),(.011,.004,gold)]:
  g.wire(mat,[arch(x,offset) for x in np.linspace(-2.9,2.9,85)],radius,12)
 for i in range(-17,18):
  x=i*pi/26
  pos=arch(x)
  g.oval(stone if i%3==0 else gold,pos,[.008,.009,.008],10,7)
  g.oval(pearl,arch(x,-.009),.003,8,5)
 # Sun seal at the brow, curled back plumes to carry its silhouette.
 for i in range(-3,4):
  t=.147*i
  for d in [-1,1]:
   g.wire(gold,[arch(t+.065*d*sin(pi*w),(.05-.008*abs(i))*w)+[0,.024*w*w,-.028*w*w] for w in np.linspace(0,1,13)],.0034)
  g.oval(stone if i%2==0 else gold,arch(t,.018)+[0,.003,.002],[.009,.014,.009])
  g.oval(pearl,arch(t,.05-.008*abs(i))+[0,.024,-.028],.005)
 center=arch(0)+[0,-.002,.007]
 g.oval(gold,center,[.024,.022,.017],18,10)
 g.oval(stone,center+[0,.007,.008],[.017,.017,.014],18,11)
 for i in range(14):
  t=i*2*pi/14
  g.oval(pearl,center+[.023*sin(t),.017*cos(t)+.005,-.015*cos(t)+.006],.0039,9,6)
 g.finish(M.nameid('Gaze'),'Seal of the sky')
 # A separate hinged throat plaque. It follows the ruff and clears the opening beak.
 g=Metalwork(M)
 def chain(t,y):
  return np.array([.314*sin(t),y-.080*max(0,cos(t))**2,-.034+.402*cos(t)])
 for i in [-1,1]:
  g.wire(gold,[chain(t,-.082+.016*i) for t in np.linspace(-pi,pi,86)],.0087)
 for i in range(60):
  t=2*pi*i/60
  g.oval(deep if i%2 else gold,chain(t,-.082),[.017,.018,.017],10,7)
  if i%2==0:g.oval(stone,chain(t,-.082)+[.013*sin(t),.0,.013*cos(t)],.011,10,6)
 c=chain(0,-.113)+[0,.009,.076]
 g.oval(gold,c,[.081,.084,.026],24,12)
 g.oval(deep,c+[0,0,.009],[.071,.074,.025],24,12)
 g.oval(gold,c+[0,0,.019],[.055,.056,.023],24,12)
 g.oval(stone,c+[0,0,.028],[.046,.047,.025],24,12)
 for t in np.arange(22)*2*pi/22:g.oval(pearl,c+[.064*sin(t),.067*cos(t),.02],.007,9,6)
 g.finish(M.nameid('Ruff'),'Protector of the forest')
def vanara(M,r):
 frame=M.attach()
 g=Metalwork(M)
 gold,pearl,stone,deep=set_jewels(M,r['gem'])
 crimson=M.material('Vermilion',tint('8f2119'),.12,.52)
 iris=M.material('Madder iris',tint('431907'),.1,.32)
 lip=M.material('Eyelid',tint('632b1a'),.04,.61)
 dark=M.material('Lash',tint('281614'),.04,.66)
 hair=M.material('Lock',tint(r["sash"])*[.53,.28,.24],.08,.58)
 # Crown follows the rounded brow and hollows behind the outer ears.
 def headband(t,h=0,d=0):
  radius=.119-.044*(max(h,0)/.091)**2+d
  return np.array([sin(t)*radius,.188-.016*cos(t)+h,-.004+cos(t)*radius*.932])
 for ht,rad,mat in [(-.009,.0029,gold),(.004,.005,deep),(.009,.0038,gold),(.023,.005,gold)]:
  g.wire(mat,[headband(t,ht) for t in np.linspace(-pi,pi,86)],rad,12)
 for i in range(44):
  t=i*pi/22
  g.oval(gold,headband(t,.006,.003),[.007,.008,.007])
  g.oval(stone if i%2==0 else crimson,headband(t,.006,.007),.0046)
  g.oval(pearl,headband(t,-.009,.003),.0032,9,6)
 for i in range(-7,8) if r["gear"] in ("Wind","Lion","Pearl","Prince","Heir","Sun","Strike") else []:
  t=i*.218
  h0=(.086-.006*abs(i))*(1.024 if r["gear"]=="Wind" else (.653 if r["gear"] in ("Pearl","Heir") else .878))
  for side in [-1,1]:
   line=[headband(t+.097*side*sin(pi*w),.023+h0*w,.019*w**1.46) for w in np.linspace(0,1,17)]
   g.wire(gold,line,.0033)
  g.oval(gold,headband(t,.023+.32*h0,.014),[.009,.016,.009])
  g.oval(crimson if i%2 else stone,headband(t,.023+.32*h0,.019),[.006,.013,.006])
  g.oval(pearl,headband(t,.023+h0,.019),.005,10,7)
 c=headband(0,.013,.009)
 g.oval(gold,c,[.019,.022,.01])
 g.oval(stone,c+[0,0,.008],[.013,.016,.008])
 for i in range(14):
  t=pi*i/7
  g.oval(pearl,c+[.017*sin(t),.020*cos(t),.006],.0033,9,6)
 for side in [-1,1]:
  # Lids partly cover the round eyeballs. Keep the pupil and its reflection on the central cornea.
  centre=np.array([side*.056,.112,.11])
  for u in [-1,1]:
   line=[]
   for t in np.linspace(0,pi,24):
    line.append(centre+[side*.022*cos(t),.002*cos(t)+u*.011*sin(t),.003+.006*sin(t)])
   g.wire(lip,line,.0034,10)
   if u==1:g.wire(dark,[k+[0,-.002,.0032] for k in line],.0016,8)
  origin=np.array([side*.134,.048,.026])
  g.oval(gold,origin,[.009,.010,.012])
  g.oval(stone,origin+[0,0,.009],.006)
  g.wire(gold,[origin+[.018*cos(t),-.021+.023*sin(t),.004] for t in np.linspace(0,2*pi,30)],.0042,10)
  g.oval(pearl,origin+[0,-.046,.004],.0065)
  for i in range(14):
   p=i/13
   g.wire(hair if i%2 else lip,[[side*(.094+.032*p+.018*sin(2.52*w)),.106-.086*w-.019*p,.097-.084*p-.006*w] for w in np.linspace(0,1,17)],np.linspace(.0065,.00034,17))
 g.finish(frame,'Kishkindha coronet')
 for mat in M.j['materials']:
  brdf=mat.get('pbrMetallicRoughness',{})
  if mat['name']=='Amber':brdf.update(baseColorFactor=[.177,.068,.031,1.])
  if mat['name']=='Mane':brdf.update(baseColorFactor=[.67,.51,.46,1.])
  if mat['name']=='RussetFur':brdf.update(baseColorFactor=[.86,.76,.69,1.])

def mantle(M,r):
 # Diagonal drape with three continuous pleats around the upper torso.
 parent=M.attach('spine_03')
 g=Metalwork(M)
 gold,pearl,stone,deep=set_jewels(M,r['gem'])
 silk=M.material("Marigold silk",tint(r["skirt"]),.17,.56)
 silk_edge=M.material("Turmeric thread",tint("f5bf60" if r["gear"]!="Pearl" else "efe8da"),.32,.43)
 def path(t,w=0):
  x=.14*cos(t)
  y=.297*cos(t)-.137+w*(.48+.31*sin(t)**2)
  z=.015+.055*(.5-.5*cos(t)**2)+(.126+.028*max(.0,-sin(t)))*sin(t)
  return np.array([x-w*.72*abs(sin(t)),y,z])
 for level in [-.039,-.026,-.012,.004,.018,.034]:
  g.wire(silk if level!=.034 else silk_edge,[path(t,level) for t in np.linspace(-pi,pi,82)],.0175,13)
 for level in [-.05,.045]:
  for mat,delta,size in [(gold,0,.0048),(silk_edge,-.009,.003),(gold,-.017,.0015)]:
   g.wire(mat,[path(t,level+delta)+[.003*cos(t),.003,.017*sin(t)] for t in np.linspace(-pi,pi,95)],size,9)
  for t in np.linspace(.23,1.91,32):
   g.oval(pearl,path(t,level)+[.003*cos(t),.003,.022*sin(t)],.0028,8,6)
 def collar(t,dy=0):
  q=max(cos(t),0.)
  return np.array([.121*sin(t),.154-.080*q*q+dy,.032+(.140 if q>0.0 else .098)*cos(t)])
 for h,mat,rad in [(0,gold,.007),(.013,deep,.008),(.023,gold,.0035),(-.011,gold,.003)]:
  g.wire(mat,[collar(t,h) for t in np.linspace(-pi,pi,80)],rad,10)
 for i in range(54):
  t=pi*i/27
  g.oval(gold if i%2==0 else stone,collar(t,.004)+[.005*sin(t),0,.005*cos(t)],.0072)
 c=collar(0,-.015)
 g.oval(gold,c,[.032,.037,.014],15,12)
 g.oval(stone,c+[0,0,.009],[.021,.025,.014],15,12)
 for t in np.linspace(0,2*pi,20,endpoint=False):
  g.oval(pearl,c+[.028*sin(t),.032*cos(t),.009],.004,8,6)
 g.finish(parent,'Marigold mantle and sun pendant')

def breast(M):
 # Each vane is curved both down the shaft and across the barb rows.
 # Separate ridges catch raking light as the bird banks.
 rng=np.random.default_rng(48)
 tips=[];normals=[];indices=[];uvs=[];colours=[];n=0
 for row in range(10):
  count=17 if row<=5 else 13
  for j in range(count):
   angle=((j+.36*(row%2))/(count-1)-.5)*2.72+rng.uniform(-.014,.014)
   u,v=np.meshgrid(np.linspace(-1,1,9),np.linspace(0,1,13))
   b=angle+u*(.104 if count==17 else .14)*(1.04+.26*np.sin(v*pi))*(1-.91*v**4)+v*.024
   length=rng.uniform(.126,.158)
   y=.125-row*.048-v*length+.049*u*u*(.53+.54*v**4)-.028*(1-np.cos(b))
   x0=np.interp(y,[-.53,-.43,-.27,-.12,.01,.12],[.130,.235,.302,.361,.371,.39])
   z0=np.interp(y,[-.53,-.42,-.32,-.24,-.12,-.05,.05,.12],[.235,.318,.38,.436,.481,.509,.537,.555])
   raiseby=-.032+.073*v-.013*u*u+.005*np.cos(u*pi)+rng.uniform(-.006,.006)
   x=(x0+raiseby)*np.sin(b)
   z=(z0+raiseby+.064)*np.cos(b)-.064
   p=np.stack([x,y,z],2)
   axis=norm(np.cross(np.gradient(p,axis=0),np.gradient(p,axis=1)))
   face=np.arange(117).reshape(13,9)[:-1,:-1].ravel()+n
   faces=np.column_stack([face,face+9,face+1,face+1,face+9,face+10]).reshape(-1,3)
   tint0=np.array([.153,.066,.029])*rng.uniform(.56,1.5)*(.73+.28*row/9.)
   col=tint0*(.56+.65*v[:,:,None]+.24*(v[:,:,None]>.832))
   tips.append(p.reshape(-1,3));normals.append(axis.reshape(-1,3))
   uvs.append(np.stack([.5+.49*u,v],2).reshape(-1,2))
   indices.append(faces);colours.append(col.reshape(-1,3))
   n+=p.shape[0]*p.shape[1]
 pr=M.primitive(np.vstack(tips),np.vstack(normals),np.vstack(indices),0,np.vstack(colours))
 pr['attributes']['TEXCOORD_0']=M.put(np.vstack(uvs))
 M.node("Scapular coverts",[pr],M.nameid("Mantle"))
