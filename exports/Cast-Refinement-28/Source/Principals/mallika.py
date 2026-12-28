"""Pearls on the animated veil seam and hand-formed jasmine clusters in the hair."""
from atelier import *
from jewels import colours

def bind(M,g,tracks):
 for mat,sets in g.geometry.items():
  pts,normals,triangles=zip(*sets)
  offsets=np.cumsum([0]+[len(x)for x in pts[:-1]])
  p=M.primitive(np.vstack(pts),np.vstack(normals),np.vstack([tri+k for tri,k in zip(triangles,offsets)]),mat)
  a=p['attributes']
  i,w=zip(*tracks[mat]);ids=np.vstack(i).astype('<u2')
  assert len(ids)==sum(map(len,pts))
  a['JOINTS_0']=add(M.j['accessors'],dict(bufferView=M.block(ids.tobytes()),componentType=5123,count=len(ids),type='VEC4'))
  a['WEIGHTS_0']=M.put(np.vstack(w))
  M.j['meshes'][0]['primitives'].append(p)

def petal(g,mat,p,n,radius,axis,tilt,bend):
 # A curved concave petal with a slight undulation and a rolled rim.
 u=np.arange(8)*pi*.25
 t=np.linspace(0.,1.,9)[:,None]
 forward=norm(n)
 right=norm(np.cross(forward,[0.,1.,0.]))
 up=np.cross(right,forward)
 a=cos(axis)*right+sin(axis)*up
 b=cos(axis)*up-sin(axis)*right
 l=radius*np.sin(t*1.57)
 width=.438*radius*(.043+.957*np.sin(t*pi)**.58)
 height=radius*(.26*t*t+tilt*t+.113*t*np.sin(u)**2+.041*np.cos(u))
 P=p+(l+width*np.sin(u)*bend)[:,:,None]*a+(width*np.sin(u))[:,:,None]*b+height[:,:,None]*forward
 N=norm(np.cross(np.roll(P,-1,axis=1)-np.roll(P,1,axis=1),np.gradient(P,axis=0)))
 g.grid(mat,P,N)

def flowers(M,frame):
 ivory=M.material('Jasmine buds',tint('fff7e3'),.0,.51)
 white=M.material('Jasmine petals',tint('ffebca'),.0,.54)
 pink=M.material('Rose heart',tint('ac072f'),.0,.614)
 red=M.material('Rose petal',tint('e32e40'),.0,.451)
 leaf=M.material('Rose sepal',tint('27583a'),.0,.608)
 saffron=M.material('Saffron pollen',tint('f8c147'),.053,.445)
 g=Metalwork(M);rng=np.random.default_rng(64)
 for s in [-1,1]:
  def plant(x,y,z):return np.array([x*s,y,z])*.001
  # The jasmine strand goes behind each jhumka and ends in the braid.
  for j in range(10):
   t=j/9
   p=plant(82.+5.8*sin(t*pi),53.-53.*t,17.-15.*t)
   v=norm([.416*s,.312-.48*t,1.])
   u=plant(3.17,1.42,.42)
   g.oval(leaf,p-v*.0017,[.0026,.0048,.0029],9,6)
   if j>3:
    b=p+plant(-4.07,-1.08,-1.34)
    for idx in range(5):
     petal(g,white,b,[-s*.81,.08,.56],.00658,idx*pi*.4+j*.562,.38,.125)
   if j in [0,1,2,3]:continue
   for k in [-1,1]:
    b=p+k*u+v*.0043+rng.normal(0.,.0013,3)
    sz=rng.uniform(.0056,.0078)
    g.oval(ivory,b,[sz*.61,sz*.54,sz*.476],10,6)
    for idx in range(6):
     angle=idx*pi/3+.82*j+.27*rng.normal()
     petal(g,white if rng.uniform()>.52 else ivory,b,v,sz,angle,rng.uniform(.039,.29),.136)
    g.oval(saffron,b+v*sz*.464,sz*.232,8,5)
  base=plant(85.,46.,16.)
  v=norm([.506*s,.187,1.])
  g.oval(pink,base,[.012,.0139,.009],15,8)
  for j,(sz,count,tilt) in enumerate([(.0185,10,.061),(.0154,8,.361),(.0115,7,.64),(.007,6,1.01),(.004,5,1.13)]):
   for idx in range(count):
    phi=idx*pi*2/count+.253*j
    p=base+v*(.00237*j)
    petal(g,red if j<3 else pink,p,v,sz*rng.uniform(.896,1.08),phi,tilt+.165*rng.normal(),.213)
 g.finish(frame,'Mallika and roses')

def edging(M,frame):
 flowers(M,frame)
 v=next(p for p in M.j['meshes'][0]['primitives']if M.j['materials'][p['material']]['name']=='DawnVeil')
 a=v['attributes']
 x,y=M.arr(a['TEXCOORD_0']).T
 pts=M.arr(a['POSITION'])
 idx=M.arr(a['JOINTS_0']);weights=M.arr(a['WEIGHTS_0'])
 bronze,gold,pale,ruby,hide,lining=colours(M,'a90826','6b0817')
 pearl=M.material('Seed pearl',tint('fff4d2'),.114,.265)
 up=norm(M.arr(a['NORMAL']))
 g=Metalwork(M)
 tracks=defaultdict(list)
 def bead(i,mat,p,r):
  g.oval(mat,p,r,9,6)
  count=len(g.geometry[mat][-1][0])
  tracks[mat].append((np.tile(idx[i],(count,1)),np.tile(weights[i],(count,1))))
 # Follow the measured hem. The individual seed pearls inherit their
 # attachment point's exact weights so that movement cannot open a gap.
 for col in [0,4]:
  which=np.flatnonzero(np.isclose(y,np.unique(y)[col],atol=1.e-4))
  assert len(which)>300
  for shade,r,k in [(gold,.00056,.00005),(pale,.00032,.00043)]:
   g.wire(shade,pts[which]+up[which]*k,r,6)
   tracks[shade].append((np.repeat(idx[which],6,axis=0),np.repeat(weights[which],6,axis=0)))
  if col==0:
   for j,i in enumerate(which):
    if abs(x[i])>485:continue
    p=pts[i]+[0,0,.00037]
    if j%5==4:
     bead(i,gold,p,.00181)
     bead(i,ruby,p+[0,0,.00095],.00114)
    else:bead(i,pearl,p,.00125)
 bind(M,g,tracks)
