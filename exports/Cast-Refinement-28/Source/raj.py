"""Court headdresses and hair. All sizes are fitted locally to the facial armature."""
from action import *
from armour import arc,badge
from coif import Curl,hide_part
from couture import open_sheet
from jewels import colours,signet
from gada import turn,rim
from vesture import skin
# crown type, rise, primary metal fabric, accent, shape, mode of the hair, side locks, facial hair
PALACE={
 'Janaka':('lotus',.154,'b87928','175048','sun','low',144,'round'),
 'Dasharatha':('tower',.198,'8c5128','68192b','sun','low',104,'king'),
 'Bharata':('vine',.047,'c78849','1d6662','leaf','swept',117,'cropped'),
 'Shatrughna':('blade',.034,'b67032','146860','wing','knot',202,'bare'),
 'BharataRegent':('none',.012,'8c512a','b45f2f','sun','ascetic',217,'early'),
 'Vibhishana':('bells',.124,'90502e','086469','wing','crest',249,'spade'),
 'Suparshva':('dome',.108,'79441d','6d3825','serpent','low',81,'grey')}
GODS={
 'Tumburu':('vine',.068,'cc8543','2e6388','petal','swept',213,'bare'),
 'Mainaka':('bells',.168,'af7321','a75a15','wing','low',284,'gold'),
 'Ocean':('wave',.138,'6d8558','184663','serpent','low',354,'wave'),
 'Matali':('blade',.077,'a0562b','d78125','wing','swept',92,'cropped'),
 'Agni':('flame',.167,'a43c17','b9460b','flame','low',252,'fire'),
 'Indra':('tower',.211,'c07a1d','274d84','wing','low',153,'bare'),
 'Brahma':('lotus',.179,'ba6c2c','971e49','lotus','low',79,'white')}
court={**PALACE,**GODS}
def tuck(points,normals,open_top=False):
 # Draw the back and sides under the lower rim. Leave the ends free below
 # the crown. Compensate each normal for the change in cross section.
 from Principals.proportions import ramp
 x,y,z=points.T
 lower=ramp(y,.038,.105)
 upper=ramp(y,.103,.212)
 # Above the ear the pinning starts at the back of the skull. Leave
 # depth at the temples to support the front half of the brow band.
 back=1.-ramp(z,-.092,-.011)
 dz=-6.*np.maximum(0.,(z+.092)*(-.011-z))/.081**3
 lo=6.*np.maximum(0.,(y-.038)*(.105-y))/.067**3
 hi=6.*np.maximum(0.,(y-.103)*(.212-y))/.109**3
 if open_top:
  upper*=.29
  hi*=.29
 a=1.-.128*lower*back-.184*upper
 b=1.-(.271*lower+.208*upper)*back
 da=-.128*lo*back-.184*hi
 db=-(.271*lo+.208*hi)*back
 normals[:,0]/=a
 normals[:,2]=(normals[:,2]+normals[:,0]*x*.128*lower*dz)/(b-(.271*lower+.208*upper)*(z+.011)*dz)
 normals[:,1]-=normals[:,0]*x*da+normals[:,2]*(z+.011)*db
 normals[:]=norm(normals)
 x*=a
 z[:]=-.011+(z+.011)*b

def mane(M,F,r,style,fall,chin,cap=True):
 name=r['name']
 if chin!='bare':
  from whiskers import beard
  beard(M,F,r,chin)
 C=Curl(M,r)
 rng=C.seed
 hide_part(M,{'Diadem','Hair','SweptHair','KnotBinding'})
 g=Metalwork(M)
 warm=chin in ['gold','fire']
 base=M.material('Underhair',tint('2a1615')+r['grey']**2.5*tint('977762'),0,.641)
 if warm:
  for i,j in enumerate(C.mats):
   shade=tint('702811' if chin=='fire' else '8b532c')*[.34,.61,1.,1.41][i]
   M.j['materials'][j]['pbrMetallicRoughness']['baseColorFactor']=[*shade,1.]
 g.oval(base,[0,.119,-.046],[.078,.090,.097],38,22)
 g.oval(base,[0,.070,-.075],[.071,.099,.064],37,22)
 if style not in ('low','crest'):
  for i in range(-13,14):
   u=i/13
   start=140+14*abs(u)**1.3-27.*u**6
   z=101-37*u*u
   peak=188+12*cos(.6+.318*u)-46*u*u+4.*sin(6*u+1)+3.*cos(17*u)
   shift=(12*(1.-u*u)) if style=='swept' else -4
   C.lock([[71*u,start-5,z-14],[76*u,start+9,z],[85*u+shift*.57,peak-23,z*.86],[83*u+shift,peak,16],
     [66*u+shift*.61,peak-4,-62],[58*u,169,-107],[36*u,102,-111]],[6,8,9,11,13,12,.3],5,36,int(rng.choice([0,1,1,2])))
 if name in GODS:
  # Continue the two curtains across the nape. Keep the combed strands
  # over the scalp even when the performer bows and the camera rises.
  for i in range(25):
   u=(i-12)/12.
   drift=7.*sin(12.*u+.61)
   v=u*u
   reach=fall*(.945+.117*cos(u*10.))
   path=[[64*u,164-18*v,62.-29.*v],[69*u,198.-22.*v,23.],
         [63*u+3.,211.-33.*v,-27.],[57*u+6.,204.-28.*v,-83.],
         [60*u,167.-18.*v,-129.+31*v],[63*u,102.,-144.+38.*v],
         [61*u+drift,21.,-147.+31.*v],[58*u,-reach*.34,-157.+22.*v],
         [57*u-drift,-reach*.69,-167.+17.*v],[49*u,-reach,-155.+21*v]]
   C.lock(path,[1.3,6.4,9.4,10.,10.,11.,10.6,8.8,6.3,.23],4,52,1+(i%3==0))
  if name=='Tumburu':
   # A coiled knot bound with two strings of seed pearls.
   g.oval(base,[.0,.212,-.091],[.052,.054,.058],28,20)
   for i in range(26):
    t=pi*i/13.
    path=[]
    for a in np.linspace(-1.33,1.61,12):
     b=t+.95*a
     path.append([52.*cos(a)*sin(b),216.+53.*sin(a),-88.+57.*cos(a)*cos(b)])
    C.lock(path,[1.4,6.5,8.,8.,6.6,1.],3,38,i%3)
   _,gold,_,stone,_,_=colours(M,r['gem'],r['sash'])
   seed=M.material('Seed pearls',tint('fae8b1'),.184,.384)
   for j in (0,1):
    def tie(t):
     return np.array([.062*sin(t),.216+.009*j+.009*cos(t+.84*j),-.088+.067*cos(t)])
    g.wire(gold,[tie(t)for t in np.linspace(0.,pi*2.,75)],.0029,7)
    for i in range(46):g.oval(seed if i%6 else stone,tie(i*pi/23.),.0044,9,6)
 if style in ['knot','ascetic','crest']:
  coily=style=='ascetic'
  y0=201 if coily else 157
  z0=-51 if coily else -112
  radius=59 if coily else 54
  if name in ('Vibhishana','Shatrughna'):
   # The crest is gathered at the nape below the rear edge of the band.
   y0,z0,radius=38,-149,36
  ball=[.038,.039,.038] if name in ('Vibhishana','Shatrughna') else [.06,.067,.059]
  g.oval(base,[0,y0*.001,z0*.001],ball,27,20)
  for i in range(26):
   t=i*pi/13
   curve=[]
   for arc1 in np.linspace(-1.43,1.38,9):
    a=t+.79*arc1
    lift=radius*1.13*sin(arc1)
    depth=z0+radius*cos(a)*cos(arc1)
    if name in ('Vibhishana','Shatrughna'):
     depth-=.5*max(0.,lift)
    curve.append([radius*sin(a)*cos(arc1),y0+lift,depth])
   C.lock(curve,[2.,8.,12.,6.,1.],2,32,i%3)
 for s in (-1,1):
  def at(x,y,z):return [s*x,y,z]
  # Curve behind the helix instead of overlapping the concha. Fill the
  # space between the crown and nape with combed hair, leaving room for
  # the strings of pearls that hang in front.
  for i in range(17):
   u=i/16
   x=73+13*np.sin(u*np.pi)
   C.lock([at(64,124+16*u,52-68*u),at(77,105+28*u,38-74*u),
           at(x,100+12*u,14-71*u),at(84-4*u,93-24*u,-19-55*u),
           at(83-13*u,63-24*u,-36-57*u),at(71-11*u,24-26*u,-51-57*u),
           at(68-16*u,-25-19*u,-85-31*u)],
          [1.4,5.,6.,8.,10.,8.,.14],4,34,i%3)
  for i in range(15):
   u=i/14.
   a=154+8*sin(pi*u)
   rise=27*u
   C.lock([at(60,141-26*u,62-61*u),at(73,a-32*u,68-69*u),at(86,a-29*u,18-81*u),
      at(79,173-47*u,-28-66*u),at(67,158-51*u,-92),at(45,138-64*u,-107),at(22,113-74*u,-112)],
      [4.,7.,8.,11.,14.,10.,1.],3,28,1+i%2)
  for i in range(14):
   u=i/13
   x=19+62*u
   z=-115+u*u*99
   z-=21*u**4
   end=-fall*(.79+.28*rng.random())+u*18
   v=rng.uniform(-8,8)
   if name in PALACE and i<10:
    # Continue the comb from the crown over the occiput. Stagger the
    # low tips and turn them outward to rest against the two side locks.
    a=i/9.
    h=66.*a
    j=a*a
    tail=end*(.82+.12*a)
    roots=[at(h,142,-109+j*30)] if style in ('low','crest') else [
       at(h,158-16*j,64-30*j),at(h,196-25*j,34-12*j),at(h,206-31*j,-13+4*j),
       at(h,190-28*j,-69+17*j),at(h,162-24*j,-126+31*j)]
    path=roots+[at(h,117-j*7,-154+31*j),at(h+1,77,-149+31*j),
       at(h+3,20,-149+32*j),at(h+5+v*.3,tail*.44,-151+24*j),
       at(h+9+v,tail*.79,-158+24*j),at(h+14-v,tail,-158+21*j)]
    C.lock(path,[3.,10.,11.,11.,10.,9.,7.,.05],3,38,1+i%2)
   else:
    C.lock([at(x-12,96,z+9),at(x+1,65,z),at(x+7+v,13,z-15),at(x+23,.31*end,z-32+v),at(x+33+v,.71*end,z-61+v),
      at(x+28,.87*end,z-71),at(x+15-v,end,z-69+v)],[5,12,14,12,9,6,.06],3,38,1+i%2)
  for i in range(5):
   u=i/4
   C.lock([at(64,137,69-22*u),at(75,128,52-18*u),at(76,92,56-23*u),at(75,68,48-16*u),at(72,59-i*4,44-i)],[3,6,5,4,.09],3,22,1)
  for i in range(17):
   u=i/17
   dz=-76.-i*3.
   l=fall*(.71+.25*rng.random())
   x=86-u*37
   # Sweep the secondary curls clear of the jaw and turn the ends back up.
   k=rng.uniform(.0,2.8)
   width=rng.uniform(7.,13.)
   strand=[at(x-9,132.-15.*u,dz+15)]
   for w in np.linspace(0.,1.,13):
    a=w*9.+k
    strand.append(at(x+(.3+.69*w)*width*sin(a)+8.*w,75.-w*(l+60.)+12*sin(a),dz-32.*w+width*cos(a)))
   strand.append(at(x+14,l*-.91,dz-37.))
   C.lock(strand,[1.,6.1,7.,6.,4.6,2.,.07],2,42,1+i%2)
 if name in PALACE or name in ('Agni','Mainaka','Brahma','Ocean','Indra'):
  for pieces in list(C.g.pieces.values())+list(g.geometry.values()):
   sizes=np.cumsum([len(p[0]) for p in pieces])
   points=np.vstack([p[0] for p in pieces])
   normals=np.vstack([p[1] for p in pieces])
   tuck(points,normals,name in ('Bharata','BharataRegent','Shatrughna'))
   for piece,start,end in zip(pieces,np.r_[0,sizes[:-1]],sizes):
    piece[0][:]=points[start:end]
    piece[1][:]=normals[start:end]
 g.finish(F,'Hairline and topknot')
 C.finish(F)
def mukuta(M,F,r,spec=None,simple=False):
 name=r['name']
 style,rise,base,accent,sign,hair,fall,chin=spec or court[name]
 if style=='none':return
 old,gold,light,stone,leather,linen=mats=colours(M,r['gem'],accent)
 core=M.material('Forge | chased',tint(base),.672,.326)
 silk=M.material('Forge | silk',tint(accent),.13,.543)
 pearl=M.material('Seed pearls',tint('ffedc7'),.186,.343)
 g=Metalwork(M)
 full=style in ('lotus','tower','dome','bells','wave','flame')
 def lathe(t,u,extra=.0):
  base_y=.137-.039*((1.-cos(t))*.5)+.008*sin(t)**2
  d=u if full else .32*u
  if style=='lotus':
   factor=(1.-d**1.76)**.69*(1.+.15*sin(2.44*pi*d))
  elif style=='tower':factor=(1.-d**1.68)**.56*(1.+.039*sin(pi*d*10))
  elif style=='dome':factor=cos(d*pi*.5)
  elif style=='wave':factor=(1.-d**1.55)**.54*(1.-.15*sin(1.3*pi*d))
  elif full:factor=(1.-d**1.45)**.614
  else:factor=1.01-.04*u
  factor=max(.034,factor)
  y=base_y+rise*u*(1. if full else .381)+(.046*(1.-cos(t))*.5-.008*sin(t)**2)*d
  k=factor*(1.+.017*cos(14*t)*sin(u*pi))
  relief=.016*max(0.,cos(t))**2*(1.-u)**2 if name=='Indra' else 0.
  return np.array([(.098*k+extra)*sin(t),y,(.121*k+extra)*cos(t)-.009-d*.009+relief])
 ts=np.arange(96)*pi/48
 head=np.array([[lathe(t,u)for t in ts]for u in np.linspace(0,1,45)])
 g.grid(silk if style not in ('lotus','flame') else core,head,norm(np.cross(np.roll(head,-1,axis=1)-head,np.gradient(head,axis=0))))
 def band(u,w,mat,add=.002):
  g.wire(mat,[lathe(t,u,add) for t in np.linspace(-pi,pi,85)],w)
 if full:
  for v in (.0,.042,.154,.174,.232,.627,.648,.781,.832,.933):
   band(v,.0032 if v in [.0,.174,.648] else .00192,gold if v in (.042,.154,.232,.627,.781) else old)
  count=22 if style in ('lotus','tower') else 16
  for j in range(count):
   t=j*2*pi/count
   for s in (-1.,1.):
    def leaf(v):return lathe(t+s*.141*sin(pi*v)**.872,.235+.389*v,.0042)
    arc(g,gold if j%2 else old,[leaf(v)for v in np.linspace(0.,1.,9)],[.0016,.0027,.0031,.001],7,17)
   if j%2==0:g.oval(stone,lathe(t,.44,.003),[.006,.013,.006],10,6)
   g.oval(pearl,lathe(t,.714,.004),.0046,9,5)
   g.oval(light,lathe(t,.869,.002),.0032,8,5)
   if style=='tower':
    for p in [0.,.066]:
     arc(g,gold,[lathe(t+p,u,.002)for u in np.linspace(.783,.975,8)],[.0022,.0013],6,14)
  for i,h in enumerate([.998,1.026,1.086,1.154]):
   sz=[.022,.017,.013,.008][i]
   g.oval(stone if i==2 else gold,[0,.136+rise*h,-.016],[sz,sz*.96,sz],19,10)
 else:
  for u in [.0,.157,.854,1.]:band(u,.0015 if u not in [0.,1.]else .0029,old if u in [0.,1.]else gold)
 # The lower band sits just on the temple line, with pearl channels and a central seal.
 relative=.102 if full else .483
 for i,t in enumerate(np.linspace(-1.54,1.54,47)):
  pt=lathe(t,relative,.004)
  if i%4==3 and not simple:
   g.oval(old,pt,[.006,.008,.006],10,7)
   g.oval(stone,lathe(t,relative,.008),[.004,.006,.004],10,7)
  else:g.oval(pearl,pt,.00284,8,5)
 if not simple:
  for s in [-1.,1.]:
   for j in range(1,7):
    t=.219*j*s
    vy=(.057-.004*j)*[1.,.86][j%2]
    if style in ('blade','vine'):vy*=.61
    if style=='bells':vy*=1.47
    root=lathe(t,relative+.127,.008)
    def floret(x,u):
     p=root+np.array([.014*x*cos(t),u*vy,-.014*x*sin(t)])
     p+=np.array([s*.012 if style in ['bells','wave','flame']else 0,.0,.009])*u
     return p
    for side in [-1.,1.]:arc(g,gold,[floret(side*sin(pi*u)**.781,u) for u in np.linspace(0.,1.,8)],[.00168,.0022,.00118],6,16)
    g.oval(stone if j%2 else silk,floret(.0,.39),[.006,vy*.264,.005],11,7)
    g.oval(light,floret(0.,1.),.003)
   root=lathe(s*1.148,relative+.087,.004)
   if style in ('blade','bells','wave','flame'):
    for j in range(4):
     arc(g,core,[root,root+[.013*s,.034,.0],root+[.034*s,.062-j*.011,-.016*j],root+[.036*s,.11-.017*j,-.031*j]],[.008,.01,.007,.00017])
   for j in range(3):
    q=lathe((1.33+j*.064)*s,relative,.004)
    end=q+np.array([s*.006,-.054-.012*j,-.018])
    for u in np.linspace(.0,1.,11+j*2):
     g.oval(pearl,q*(1.-u)+u*end+[.003*s*sin(pi*u),0,.007*sin(pi*u)],.00274,7,5)
    g.oval(stone,end,[.004,.006,.004])
  root=lathe(0.,relative,.008)
  badge(g,mats,root+[0,.012,.006],.026 if full else .018,sign)
  arc(g,old,[root,root+[0,.043,.013],root+[.003,.054,.009],root+[0,.073,.0]],[.005,.008,.004,.00017])
  g.oval(stone,root+[0,.047,.018],[.005,.009,.004])
 for s in [-1,1]:
  root=np.array([s*.073,.045,.021])
  arc(g,old,[root+[s*-.005,.011,-.011],root,root+[s*.004,-.01,.003]],[.004,.006,.003])
  signet(g,mats,root+[s*.004,-.006,.005],.011,9)
  g.oval(stone,root+[s*.004,-.022,.004],[.005,.011,.005])
  g.oval(pearl,root+[s*.004,-.034,.004],.0034)
 g.finish(F,'Court mukuta')
def palace(M,F,r):
 name=r['name']
 if name not in court:return
 style,rise,base,accent,sign,hair,fall,chin=court[name]
 mane(M,F,r,hair,fall,chin)
 mukuta(M,F,r)
 from silks import silk
 silk(M,r)
 if name in PALACE:
  from court_fit import settle_ceremonial_silk
  settle_ceremonial_silk(M,name)
 if name!='BharataRegent':
  from jewels import guard
  from safar import sandals
  mats=colours(M,r['gem'],r['sash'])
  bronze,gold,light,gem,hide,lining=mats
  if name in ('Bharata','Shatrughna','Vibhishana','Suparshva','Matali','Indra'):
   sandals(M,M.material('Suede',tint('532615'),.048,.694))
  from court_fit import PRINCES
  if name in PRINCES:return
  for side,s in [('l',1),('r',-1)]:
   if r['crest'] not in ['sun','war'] and name not in ['Ocean','Brahma','Tumburu']:guard(M,mats,side,True)
   g=Metalwork(M)
   def p(t,v):
    span=.173+v*(.033 if name=='Shatrughna' else .044)
    rad=.0695-.006*v+.002*cos(2*pi*v)
    return np.array([s*span,.011+rad*cos(t),-.002+rad*sin(t)])
   ts=np.arange(32)*pi/16
   q=np.array([[p(t,v)for t in ts]for v in np.linspace(0,1,11)])
   g.grid(bronze,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0))))
   for v in [0.,.11,.89,.992]:g.wire(gold,[p(t,v)for t in np.linspace(.0,2*pi,38)],.00234)
   for i in range(24):
    g.oval(light if i%3 else gem,p(pi*i/12,.477),.0051,9,5)
   badge(g,mats,p(1.41,.42),.024,sign)
   g.finish(M.attach('upperarm_'+side),'Bajuband')
