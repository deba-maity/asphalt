"""Weighted silk, pleats, veil edges and girdles. Coordinates in metres in the actor's bind pose."""
from action import *
from couture import cloth,open_sheet
from jewels import colours,signet
from wares import circ
def skin(M,g,label,bind=None):
 sk=M.j['skins'][0]
 bones={M.j['nodes'][i]['name']:k for k,i in enumerate(sk['joints'])}
 for mat,parts in g.geometry.items():
  v,n,idx=zip(*parts);start=np.cumsum([0]+[len(x)for x in v[:-1]])
  q=np.vstack(v)
  p=M.primitive(q,np.vstack(n),np.vstack([x+s for x,s in zip(idx,start)]),mat)
  # Interpolate across the spine, shoulder and neck. Distribute the two shoulder sides independently.
  x,y,z=q.T
  if bind is None:
   head=ease((y-1.497)/.199)
   chest=ease((y-1.148)/.226)
   belt=ease((1.201-y)/.194)
   shoulders=0.*x
   mid=1.-head-shoulders
   spine=mid*(1.-belt)
   W=np.stack([belt*mid,spine*(1.-chest),spine*chest,head+shoulders],1)
   J=np.tile(np.array([bones[j] for j in ('pelvis','spine_02','spine_03','Head')],'<u2'),(len(y),1))
   take=shoulders>head
   J[take&(x>0),3]=bones['clavicle_l'];J[take&(x<0),3]=bones['clavicle_r']
  else:J,W=bind(q,bones)
  p['attributes'].update(WEIGHTS_0=M.put(W),JOINTS_0=add(M.j['accessors'],dict(bufferView=M.block(J.tobytes()),componentType=5123,count=len(J),type='VEC4')))
  p['extras']={'garment':label}
  M.j['meshes'][0]['primitives'].append(p)
VEIL={'Kaikeyi':'14316f','Mandodari':'49112b','Kausalya':'8a2821','TrijataLanka':'54324c','Mother':'85543a','Manthara':'865237','Refugee':'80312d','Mourner':'61514e','Guest04':'ae3b54','Guest01':'b45c24','LankaMother':'822d34','Ruma':'28574b','StallKeeper':'8d3b26','Shabari':'955a32'}
CROWN={'Mandodari','Sumitra','Ruma','Kausalya','Kaikeyi','Swayamprabha','Shurpanakha'}
def mantle(M,F,r):
 from court_sari import FIT
 name=r['name']
 g=Metalwork(M)
 silk,gold,glint,pearl,gem=cloth(M,r)
 cloth_mat=M.material('Bhagalpur silk',tint(VEIL[name]),.06,.577)
 edge=M.material("Woven seam",tint(r['skirt'])*.81,.21,.53)
 full=name in ['Kaikeyi','Mandodari','Mother','Refugee','TrijataLanka','LankaMother','Guest04','Mourner','Shabari']
 depth=1.15 if name in CROWN else 1.01
 def point(u,v):
  a=abs(u);s=1. if u>=0 else -1.
  angle=min(a,1.)*pi*.5
  ext=max(.0,a-1.)
  # Pleats start at the hairline and widen as they drop.
  radius=.103+.014*v+.0037*cos(7*pi*v+1.46*a)+.003*sin(5.*u)
  fold=.012*cos(v*8*pi+1.74*a)*min(ext+.15,1.)
  x=sin(angle)*(radius+.0015*sin(17.*v))
  y=.102+.117*cos(angle)+.0087*min(1.,a)*cos(angle)
  z=.079-.046*sin(angle)**2+.003*cos(u*7)
  if name in ('Mother','LankaMother','Shabari','Mourner','Refugee','TrijataLanka'):
   z+=.013*(1.-v)
  x*=1.-.49*v**2.5
  z-=.224*v
  y-=.023*v**2
  y+=.005*sin(pi*v)
  if not full:z-=.073*(1.-v);y+=.009
  if name=='Kausalya':z-=.032
  if name in FIT:
   top=1.-ease(ext/.31)
   edge=1.-ease(v/.81)
   if name in ('Kausalya','Manthara'):
    # Nestle the trimmed silk against the bun and temple. Keep the space
    # at the ear and nape so the earrings and turned head can move.
    y-=top*(.015 if name=='Kausalya' else .021)*max(0.,cos(angle))
    x*=1.-top*.074
    z+=.031*top*edge
   else:
    x*=1.-top*.046
    z-=top*.026*ease(v/.53)
    y+=top*(.013*ease(v/.26)-.007)*max(0.,cos(angle))
    x+=.008*top*ease(v/.22)*sin(angle)
  # Drape out over both shoulders, then carry a narrower panel down the back.
  minext=min(1.,ext)
  bulge=.119*ease((minext-.38)/.27)
  tail=(ext-.56) if ext>.56 else 0.
  x+=bulge+.008*tail+fold+.005*sin(8*ext)
  x*=1.-.82*v**2*minext
  y-=ext*(.412+.108*v)*depth
  z+=ext*(.043+.071*v-.103*v*v)+.052*ease((ext-.21)/.5)*(1.-v)+fold
  z+=.026*sin(.95*ext*pi)*(1.-v)
  if name not in CROWN:z+=.012*minext
  if full:z+=.017*ext*(1.-v)
  if name in FIT and not full:
   # The back veil has to fall behind the raised sleeve. Leave the
   # edge at the hairline in place and tuck the side panels back.
   turn=ease((ext-.181)/.263)
   settle=ease((ext-.32)/.4)
   # From the nape to the shoulder blade. Carry the embroidered edge
   # onto the back with a narrower fold that can hang below the arm.
   soft=.005*sin(8.1*ext+18.*v)+.0027*sin(32.*v+2.*u)
   wing=.026*sin(pi*v)-.012*v
   span=(.104+.034*settle-.035*ease((ext-.53)/.24)+wing+soft)*(1.-.84*v*v)
   surface=-.077-.024*settle-.073*v+.023*ease((ext-.42)/.2)*(1.-v)
   if name=='Manthara':
    surface+=.012
    y-=.102*settle
   x+=(span-x)*turn
   z+=(surface+.58*soft-z)*turn
   y-=.14*settle*(1.-.43*v)
   # Ease the stiff arch into the part at the temple.
   edge_turn=(1.-ease(v/.35))*max(.0,cos(angle))
   if name=='Kausalya':
    y+=.0035*edge_turn
   else:
    dent=.008 if name=='StallKeeper' else .003
    y-=(.008+dent*(1.-ease(a/.23)))*edge_turn
   z+=.008*(1.-turn)*(1.-v)
  return np.array([s*x,1.64+y,z-.01])
 extent=1.817 if full else 1.789
 u=np.linspace(-extent,extent,151)
 open_sheet(g,cloth_mat,[[point(h,t) for h in u]for t in np.linspace(0,1,34)])
 def braid(h,t):
  theta=min(abs(h),1.)*pi*.5
  return point(h,t)+np.array([np.sign(h)*sin(theta)*.0025,cos(theta)*.002,.00135])
 costly=name in CROWN or name=='Guest04'
 for at,mt,w in [(0.,gold,.0038),(.028,glint,.00105),(.066,edge,.003),(.093,gold,.0016)] if costly else [(0.,edge,.005),(.033,gold,.001),(.047,edge,.002)]:
  g.wire(mt,[braid(h,at)for h in u],w)
 if costly:
  for i,h in enumerate(np.linspace(-extent,extent,163)):
   pt=braid(h,.046)
   g.oval(pearl if i%4 else gem,pt,.00216,7,4)
  for k,h in enumerate(np.linspace(-extent,extent,55)):
   for v in [.148,.49]:
    pt=braid(h,v)
    g.oval(glint,pt,.00225,7,5)
    if k%2==0:
     for j in [-1,1]:g.oval(gold,pt+[.0,.005*j,.003],[.0018,.003,.002],6,4)
 for end in [-extent,extent]:
  g.wire(gold if costly else edge,[point(end,v)for v in np.linspace(0,1,48)],.0038)
  for v in np.linspace(0,.54,13):
   pt=point(end,v)
   g.wire(edge,[pt,pt+[0,-.019,.003],pt+[.001,-.041,.006]],[.002,.003,.001])
   g.oval(gold if costly else silk,pt+[0,-.018,.003],.0034)
 skin(M,g,'Weighted head veil')
def girdle(M,F,r):
 g=Metalwork(M);name=r['name'];v=r['var'];plain=r['crest'] in ['field','elder','sage','ascetic','common','pilgrim']
 mats=colours(M,r['gem'],r['sash'])
 bronze,gold,light,gem,silk,edge=mats
 if name in CROWN:plain=False
 if name=='Tataka':plain=True
 if plain:edge=M.material('Fold border',tint(r['skirt'])*.678,.0,.67)
 def band(t,offset,more=.0):
  if name=='Tataka':
   return np.array([(.158-.231*offset+more)*sin(t),1.019-.026*cos(t)+offset,.009+(.131-.209*offset+more)*cos(t)])
  return np.array([(.170+.002*sin(t*7.0)-.39*offset+more)*sin(t),1.022-.033*cos(t)+offset+.006*sin(t+v),.014+(.138-.26*offset+more)*cos(t)])
 w=.016 if plain else .025
 if name=='Tataka':
  edge=M.material('Forge | strap',tint('3c231d'),.07,.63)
  ivory=M.material('Forge | bone',tint('d9b987'),.067,.57)
  w=.031
  for i,t in enumerate(np.linspace(-1.61,1.61,26)):
   g.wire(ivory if i%3 else bronze,[band(t,w*.74,.005),band(t,-w*.04,.009),band(t+.022,-w*.78,.007)],[.0039,.008,.0046],8)
   g.oval(bronze,band(t,.004,.013),.0029,9,5)
   if i%2==1:
    g.wire(ivory,[band(t,-w,.013),band(t,-w-.022,.026),band(t,-w-.055-.015*cos(t*5.4),.041)],[.0069,.0047,.00026],8)
 p=np.array([[band(t,u,.004*cos(u*325))for t in np.arange(96)*pi/48]for u in np.linspace(-w,w,15)])
 g.grid(edge if plain else silk,p,norm(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0))))
 for y in [-w,w]:
  g.wire(bronze if plain else gold,[band(t,y,.003) for t in np.linspace(0,2*pi,96)],.00171 if plain else .00338)
 if not plain:
  for i,t in enumerate(np.linspace(-1.62,1.62,31)):
   pt=band(t,0,.0065)
   g.oval(bronze if i%3 else gold,pt,[.012,.017,.01])
   g.oval(gem if i%2 else light,band(t,0,.014),[.006,.01,.005],8,6)
   g.oval(light,band(t,-w-.005,.004),.0049,8,6)
  signet(g,mats,band(0,-.004,.031),.035,13)
  for side in [-1,1]:
   for k in range(2):
    def bead(u):return band(side*(u*1.46+.041),-(.084+.025*k)*sin(pi*u)-.012,.01+.018*sin(pi*u))
    g.wire(gold,[bead(u)for u in np.linspace(0,1,39)],.00195,6)
    for u in np.linspace(0,1,24):g.oval(light if k else gold,bead(u),.00376,7,5)
 else:
  for j in range(2):
   t=-.98+.045*j
   pts=[band(t+.043*sin(4*u+j),-.009,.007)+[0,-u*(.122+.078*j),.037*sin(pi*u)]for u in np.linspace(0,1,16)]
   g.wire(edge,pts,np.linspace(.007,.0025,16))
   g.oval(gold,pts[-1],[.005,.01,.005])
 skin(M,g,'Girdle and fall')
def ornament(M,F,r):
 from court_regalia import DESIGNS,ornament as royal
 if r['name'] in DESIGNS:
  royal(M,F,r)
  return
 c=colours(M,r['gem'],r['sash'])
 bronze,gold,light,gem,silk,edge=c
 name=r['name'];g=Metalwork(M)
 if name in CROWN:
  mode=['Mandodari','Kaikeyi','Ruma','Kausalya','Swayamprabha','Shurpanakha','Sumitra'].index(name)
  def forehead(t):
   return np.array([.003*sin(t*6.),.142+.066*sin(t),.114*cos(t)])
  g.wire(gold,[forehead(t) for t in np.linspace(0,1.572,52)],.00193)
  for i in range(22):
   pt=forehead(i*.073)
   g.oval(light if i%3 else gold,pt,.00217,8,6)
  y0=.142
  for s in [-1.,1.]:
   for i in range(2 if mode in [0,1,3] else 1):
    def chain(t):
     return np.array([s*.089*sin(t),y0-.018*sin(2*t)+(.005+.007*i)*sin(t)+.005*i,.113*cos(t)])
    g.wire(bronze,[chain(t)for t in np.linspace(.0,1.61,38)],.0014)
    for j,t in enumerate(np.linspace(.0,1.61,32)):
     g.oval(light if j%4 else gold,chain(t),.0021,7,5)
  signet(g,c,[0,y0,.116],.011,10)
  if name in ['Kaikeyi','Mandodari','Kausalya']:
   for j in range(-3,4):
    g.oval(light,[.003*j,.131+.00048*j*j,.117],.00197,9,6)
  g.finish(F,'Maang tikka and temple chains')
def dress(M,F,r):
 if r.get('lead') or r['sex']!='F':return
 if r['name'] in VEIL:mantle(M,F,r)
 girdle(M,F,r)
 ornament(M,F,r)
