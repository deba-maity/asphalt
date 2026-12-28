from atelier import *
def signature(M,head,r):
 name=r['name']
 if name=="Sita":pallu(M,head,r)
 if name=='Shurpanakha':tresses(M,head,r)
 if name=='Ravana':tower(M,head,r)
 if name=='Ravana':guard(M,r)
def open_sheet(g,mat,points):
 p=np.asarray(points)
 h,w=p.shape[:2]
 i=(np.arange((h-1)*w).reshape(h-1,w)[:,:-1]).ravel()
 tri=np.column_stack([i,i+1,i+w,i+1,i+w+1,i+w]).reshape(-1,3)
 n=norm(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)))
 g.geometry[mat].append((p.reshape(-1,3),n.reshape(-1,3),tri))
def cloth(M,r):
 return (M.material("Jamawar",tint(r['sash'])*.84,.18,.64),M.material("Antique thread",tint('ba7534'),.65,.33),M.material("Silk highlight",tint('ffdb83'),.63,.23),M.material("Moonstone",tint('fff1d8'),.23,.28),M.material("Lac",tint(r['gem']),.4,.25))
def pallu(M,h,r):
 g=Metalwork(M);silk,gold,edge,pearl,gem=cloth(M,r)
 hair=M.material('Dressed hair',tint('281c1a'),.04,.66)
 if r["name"]=="Kaikeyi":g.oval(hair,[0,.115,-.004],[.084,.084,.103],48,32)
 # A continuous embroidered selvedge. Front edge of veil crosses the crown and spills behind the ears.
 def fold(t,d=.0):
  a=abs(t);s=1 if t>=0 else -1
  u=min(1.,a)
  fall=max(0.,a-1.)
  b=u*pi*.5
  r0=.106+.007*sin(d*26+u*4.)+.006*d+(.005 if r['name']=='Sita' else 0)
  x=sin(b)*r0+fall**1.93*.078+fall*.009*sin(d*29+1.1)+.006*fall
  y=.109+.10*cos(b)-fall*.268+.013*sin(d*3)-.033*d**3
  z=.087-.077*u**1.67-.209*d+.022*fall*sin(4*d)+.037*fall*fall
  if r['name']=='Sita':
   x-=fall*.014
   y-=.024*fall
   z+=.081*fall*fall
  x*=1.-.84*d**2.25
  y-=.087*d**2
  return np.array([s*x,y,z])
 arc=np.linspace(-2.08,2.08,120)
 open_sheet(g,silk,[[fold(t,d) for t in arc] for d in np.linspace(0,1,41)])
 def edgepoint(t,d):
  a=min(1,abs(t))*pi*.5
  return fold(t,d)+np.array([np.sign(t)*sin(a)*.0023,cos(a)*.0023,.0])
 for d,width,mt in [(0.,.0033,gold),(.012,.0012,edge),(.047,.002,gold),(.066,.00095,edge)]:
  g.wire(mt,[edgepoint(t,d) for t in arc],width,10)
 for i,t in enumerate(np.linspace(-2.04,2.04,135)):
  q=edgepoint(t,.028)
  g.oval(pearl if i%3==0 else edge,q,.00196,8,6)
 for i,t in enumerate(np.linspace(-1.95,1.95,27)):
  for d in [.124,.258,.414]:
   o=edgepoint(t+(.09 if d==.258 else 0),d)
   g.oval(edge,o,.00212,8,6)
   for a in np.arange(5)*pi*.4:
    g.oval(gold,o+[.0022*sin(a)*np.sign(t),.004*cos(a),.004*sin(a)],.00171,7,5)
 g.finish(h,'Indigo pallu')
def tresses(M,h,r):
 g=Metalwork(M)
 dark=M.material("Unbound lengths",tint('1d1216'),.07,.54)
 copper=M.material("Henna wash",tint('341e1b'),.08,.58)
 gold=M.material("Gilt hair rings",tint('efbb69'),.67,.23)
 red=M.material("Garnet",tint("9c1329"),.3,.27)
 princess=r['name']=='Shurpanakha'
 for side in [-1,1]:
  for j in range(15 if princess else 6):
   a=j/15
   curve=[];width=[]
   for v in np.linspace(0,1,34):
    t=v*pi*.5
    x=(.023+.062*sin(t*1.65)+.005*cos(a*13+v*9)+.023*a*sin(t)+.007*sin(v*13+j*.24)) if princess else (.007+.076*sin(t*1.76)+.006*a)
    y=.175+.009*sin(t*4+a*5)-(.384+.109*a)*v**1.69 if princess else .18-.132*v**1.69-.012*a
    z=.088-.184*sin(t)**1.34+.037*sin(t*6)*a+.175*v**5*(.61+.48*a) if princess else .089-.051*v**1.6-.009*a
    curve.append([side*x,y,z])
    width.append((.008+.006*a if princess else .0062)*(.39+.62*sin(v*pi)**.65)*(1.-v**8))
   g.wire(copper if j%4==0 else dark,curve,np.maximum(width,.0001),9)
  if princess:
   for j in range(4):
    curve=[]
    for v in np.linspace(0,1,39):
     curve.append([side*(.076+.004*cos(v*11+j)+.018*v*v),.119-.262*v+.008*j,.056-.017*sin(v*5.)+.054*v**2])
    g.wire(copper if j==1 else dark,curve,np.linspace(.004,.00005,39))
   for i in range(3):
    g.oval(gold,[side*.093,-.064-i*.007,.088],[.008,.0025,.006])
   # Curved garnet ear drops.
   g.wire(gold,[[side*.087,.018,.046],[side*.091,-.008,.052]],.001)
   g.oval(red,[side*.091,-.011,.052],[.004,.007,.004])
 g.finish(h,'Lengths and ringlets')
def tower(M,h,r):
 g=Metalwork(M)
 silk,gold,edge,pearl,gem=cloth(M,r)
 backing=M.material("Engraved bronze",tint("6b331e"),.73,.36)
 # A chased, stepped kirita. The ten bosses encircle its drum.
 def cone(t,y):
  radius=np.interp(y,[.143,.176,.205,.231,.257,.28,.298],[.085,.088,.079,.062,.048,.023,.006])
  return np.array([sin(t)*radius,y,cos(t)*radius*1.1-.002])
 angular=np.linspace(0,2*pi,73)
 open_sheet(g,backing,[[cone(t,d) for t in angular] for d in np.linspace(.143,.299,31)])
 for y,rad,mt in [(.176,.005,gold),(.181,.0018,edge),(.20,.0023,edge),(.208,.005,gold),(.23,.003,edge),(.24,.004,gold),(.259,.005,gold),(.265,.002,edge),(.28,.003,edge),(.288,.003,edge)]:
  g.wire(mt,[cone(t,y) for t in angular],rad,9)
 for i in range(38):
  angle=i*pi/19
  g.wire(edge if i%3==0 else gold,[cone(angle+.11*sin(v*5),.205+.074*v) for v in np.linspace(0,1,16)],.0019)
  g.oval(pearl,cone(angle,.232),.0027,8,5)
  g.oval(gold,cone(angle,.192),.005,9,6)
 for t in np.arange(10)*pi/5:
  q=cone(t,.22)
  g.oval(edge,q,[.011,.015,.011])
  g.oval(gem,q+[sin(t)*.006,0,cos(t)*.006],[.008,.012,.008])
 g.oval(gold,[0,.30,0],[.012,.022,.012])
 g.oval(gem,[0,.32,0],[.006,.009,.006])
 g.finish(h,'Ten settings')
def guard(M,r):
 frame=M.attach('spine_03')
 g=Metalwork(M)
 silk,gold,edge,pearl,gem=cloth(M,r)
 armor=M.material('Blued steel',tint('342631' if r['name']=='Ravana' else '343343'),.53,.39)
 for s in [-1,1]:
  def shoulder(t,layer):
   a=.113+layer*.012
   return np.array([s*(.199+.091*sin(t)+.009*layer),.187+.013*cos(t)-.036*layer-.034*sin(t),.008+a*cos(t)])
  for k in range(3):
   x=s*(.202+.019*k)
   g.oval(armor,[x,.161-.034*k,.004],[.116+.005*k,.071,.123+.012*k],34,16)
   g.wire(gold,[shoulder(t,k) for t in np.linspace(-pi,pi,54)],.008,11)
   g.wire(edge,[shoulder(t,k)+[0,-.009,.002] for t in np.linspace(-pi,pi,54)],.002,9)
   for t in np.arange(24)*pi/12:
    g.oval(edge,shoulder(t,k)+[0,.011,.007*cos(t)],.0044,8,6)
  p=np.array([s*.205,.151,.151])
  g.oval(gold,p,[.054,.053,.012],20,13)
  for i in range(14):
   t=2*pi*i/14
   g.oval(edge,p+[.041*sin(t),.041*cos(t),.008],.007,11,7)
  g.oval(gem,p+[0,0,.008],[.029,.032,.015],20,13)
 g.finish(frame,'Royal guards')
