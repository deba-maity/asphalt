"""Props with common grip coordinates, so the palms can follow one shared animated frame."""
from action import *
from math import sqrt
GOODS={
 'Malini':'Bansuri','Ketu':'Dholak','FestivalDrummer':'Dhol','SiegeDrummer':'War drum',
 'GarlandMaker':'Marigold','WaterBearer':'Kalash','WaterPriest':'Copper','Potter':'Terracotta',
 'Dyer':'Fabric','IslandDyer':'Fabric','Miller':'Grain','StallKeeper':'Spice','Shabari':'Berries',
 'Mala':'Leaves','Dipika':'Light','Guest01':'Offering','Guest04':'Lotus','Guest07':'Jasmine',
 'Pilot':'Hawser','Venu':'Fishing line','Carrier':'Box','Refugee':'Bundle','Coppersmith':'Ladle',
 'Swayamprabha':'Flame','Resident':'Basket','Mourner':'Jasmine','Mother':'Lotus','LankaMother':'Bundle',
 'Agastya':'Gourd','Valmiki':'Manuscripts','Bharadvaja':'Light','Vasishtha':'Rice','Tumburu':'Veena',
 'Sushena':'Leaves','Dadhimukha':'Copper','Nala':'Chart','Nila':'Hawser','Gandhamadana':'Stone','VanaraWorker':'Stone','Tara':'Jasmine','Ruma':'Lotus','Ahalya':'Leaves','Shatrughna':'Sword','WeddingPriest':'Flame',
 'Anasuya':'Silk','Boatman':'Oarsman','Ascetic':'Staff','Sutikshna':'Gourd',
 'HanumanAscetic':'Staff','Jambumali':'Archer'}
IGNORE={'Staff','Oarsman','Sword','Archer'}
def ware(r):
 key=GOODS.get(r['name'])
 return key if key not in IGNORE else None
def circ(r,h,t):
 return [r*sin(t),h,r*cos(t)]
def ring(g,m,y,r,w=.003,n=48):
 g.wire(m,[circ(r,y,t) for t in np.linspace(0,2*pi,n+1)],w)
def lathe(g,mat,rows,n=48,axis=1):
 ts=np.arange(n)*(2*pi/n)
 P=np.array([[circ(radius,height,t)for t in ts]for height,radius in rows])
 if axis==0:P=P[:,:,[1,0,2]]
 if axis==2:P=P[:,:,[0,2,1]]
 out=P.copy();out[:,:,axis]=0
 N=norm(np.cross(np.roll(P,-1,axis=1)-np.roll(P,1,axis=1),np.gradient(P,axis=0)))
 if (N*out).sum()<0:N*=-1
 g.grid(mat,P,N)
def box(g,mat,pos,size,bevel=.008,flop=0):
 x,y,z=np.asarray(size)/2
 a=np.arange(8)*pi/16
 rows=[]
 for off,s in [(-y+bevel,-1),(y-bevel,1)]:
  for b in np.linspace(pi/2-.001,0,5)[::1 if s<0 else -1]:
   pts=[]
   for j in range(4):
    for theta in a+pi/2*j:
     X=sin(theta)*(bevel*cos(b))+(x-bevel)*(1 if j<2 else -1)
     Z=cos(theta)*(bevel*cos(b))+(z-bevel)*(1 if j in [0,3] else -1)
     Y=off+s*bevel*sin(b)+flop*sin(X*19.+Z*10)
     pts.append([X,Y,Z])
   rows.append(pts)
 P=np.asarray(rows)
 N=norm(np.cross(np.roll(P,-1,axis=1)-np.roll(P,1,axis=1),np.gradient(P,axis=0)))
 for i,side in [(0,-1),(-1,1)]:
  m=len(P[0]);tri=np.stack([np.zeros(m-2,int),np.arange(1,m-1),np.arange(2,m)],1)
  g.geometry[mat].append((P[i]+pos,np.tile([0.,side,0],(m,1)),tri[::,::(-side)]))
 g.grid(mat,P+pos,N)
def leaf(g,mat,pos,tip,span,lift=.008,perp=None):
 axis=np.array(tip)-pos
 normal=norm(np.cross(axis,[0.,1.,0.] if perp is None else perp))
 u=np.linspace(0,1,10)[:,None,None]
 v=np.linspace(-1,1,7)[None,:,None]
 P=pos+axis*u+np.sin(pi*u+.0002)*(span*v*normal+np.array([0,lift,0])*(1.-.36*v*v))
 # Build an open sheet, preserving the central fold and curled edge.
 N=norm(np.cross(np.gradient(P,axis=1),np.gradient(P,axis=0)))
 h,w=P.shape[:2];i=np.arange(h*w).reshape(h,w)[:-1,:-1].ravel()
 tri=np.stack([i,i+1,i+w,i+1,i+w+1,i+w],1).reshape(-1,3)
 g.geometry[mat].append((P.reshape(-1,3),N.reshape(-1,3),tri))
def equipment(M,r,key):
 g=Metalwork(M)
 def surface(n,c,m=0.,w=.6):return M.material(n,tint(c),m,w)
 gold=surface('Bell metal','ebb15b',.68,.3);bronze=surface('Cuprite','a75125',.6,.36)
 wood=surface('Rosewood','743024');light=surface('Honey cane','d59043')
 cord=surface('Raw cord','e7bd84');hide=surface('Vellum','eed5a1');soot=surface('Lampblack','241d1b')
 silk=surface('Braid',r['sash']);jade=surface('Leaves','47783b');bud=surface('Petal tips','fff1ce')
 scarlet=surface('Crimson','be1c29');amber=surface('Marigold','ff920e')
 small=surface('Indigo ribbon','344472')
 rng=np.random.default_rng(r['var'])
 # All of these coordinates are relative to the grip centre.
 if getattr(M,'expedition',False):
  from search_tools import equipment as provision
  provision(g,r,key)
 elif key in ('Chart','Stone'):
  from searchers import tools
  tools(g,r,key)
 elif key in ['Dholak','Dhol','War drum']:
  battle=key=='War drum'
  lathe(g,wood if key=='Dholak' else (scarlet if not battle else soot),[(x,.142-.031*(abs(x)/.198)**1.67+.059*x) for x in np.linspace(-.198,.198,39)],64,0)
  def barrel(u,t,ex=0):
   R=.143-.031*abs(u)**1.67+.011*u+ex
   return [.198*u,R*sin(t),R*cos(t)]
  for s in (-1,1):
   rad=.112+.011*s
   g.oval(hide,[s*.198,0,0],[.009,rad,rad],36,20)
   g.oval(soot,[s*.207,-.002,0],[.002,rad*.45,rad*.45],36,16)
   for u in [.888,.94,1.,.18,.21,.251]:
    g.wire(gold if u<.87 or u==.94 else cord,[barrel(s*u,t,.002)for t in np.linspace(0,2*pi,61)],.002 if u<.87 else .005)
   for j in range(9):
    t=(j*2+(1 if s>0 else 0))*pi/9
    for sign in [-1,1]:
     g.wire(cord,[barrel(s*u,t+sign*(1-u)*pi/18,.0045) for u in np.linspace(0,1,12)],.0032)
    g.oval(bronze,barrel(s*.67,t+.07,.003),[.027,.009,.009],10,6)
    if battle:g.wire(gold,[barrel(s*(.33+.20*cos(k)),t+.11*sin(k),.003) for k in np.linspace(0,pi*2,19)],.0025)
  for i in range(18):g.oval(gold,barrel(0,i*pi/9,.002),[.015,.007,.007],8,6)
 elif key=='Bansuri':
  g.wire(light,[[-.269,0,0],[.269,0,0]],.0147,24)
  for x in [-.269,-.238,-.225,-.172,.144,.239,.256,.268]:
   g.wire(gold if x in (-.269,.268,-.172,.144) else scarlet,[[x-.003,0,0],[x+.003,0,0]],.0161,24)
  for x in [-.199,-.109,-.071,-.033,.005,.043,.081,.119]:
   g.oval(soot,[x,.007,.0125],[.0056,.0051,.003],14,8)
  for s in [-1,1]:g.oval(soot,[.269*s,0,0],[.0016,.011,.011],16)
  g.wire(scarlet,[[.23,0,0],[.244,-.04,.008],[.235,-.091,.003]],.002)
  for h in [-.036,-.049,-.059,-.073]:g.oval(gold,[.243-.07*abs(h),h,.004],.006)
  for t in np.linspace(0,pi*2,12):g.wire(scarlet,[[.235,-.072,.004],[.228+.01*sin(t),-.121,.004+.01*cos(t)]],[.002,.003],6)
 elif key in ['Copper','Terracotta','Kalash','Gourd']:
  color=surface('Unfired clay','ac5639') if key=='Terracotta' else gold if key=='Kalash' else bronze if key=='Copper' else wood
  edge=hide if key=='Terracotta' else gold if key!='Kalash' else bronze
  rows=[(-.127,.002),(-.127,.065),(-.116,.078),(-.1,.094),(-.079,.111),(-.051,.125),(-.019,.131),(.01,.129),(.036,.119),(.056,.104),(.075,.076),(.08,.061),(.093,.052),(.11,.051),(.127,.063),(.13,.065),(.133,.065),(.133,.057),(.128,.055),(.109,.045),(.09,.045)]
  lathe(g,color,rows,64)
  g.oval(soot,[0,.092,0],[.046,.001,.046],32)
  for y,rad in [(-.119,.077),(-.045,.128),(-.033,.131),(.018,.127),(.026,.125),(.084,.058),(.12,.06),(.131,.065)]:
   ring(g,edge,y,rad,.0024)
  for phase in [0,pi]:
   g.wire(edge,[circ(.1325,-.008+.016*sin(16*t+phase),t) for t in np.linspace(0,2*pi,221)],.0018,6)
  for i in range(16):g.oval(edge,circ(.132,-.007,2*pi*(i+.25)/16),.004)
  if key=='Terracotta':
   dark=surface('Wet clay','723b29',.012,.265)
   ring(g,dark,.133,.063,.0042)
   for i in range(15):
    h=rng.uniform(.031,.077)
    x=rng.uniform(-1.53,1.5);v=np.linspace(-.16,.173,34)
    pts=[circ(np.interp(h-.019*j,*np.asarray(rows[2:13]).T)+.0013,h-.019*j,j+x)for j in v]
    g.wire(dark if i%3 else color,pts,.00057+.00126*np.sin(np.linspace(.0,pi,34)),5)
  if key in ['Gourd','Copper']:
   g.wire(edge,[[-.087*cos(t),.079+.137*sin(t),0]for t in np.linspace(0,pi,27)],.005)
  if key=='Kalash':
   for i in range(8):leaf(g,jade,np.array([0,.114,0]),circ(.111,.126+.031*sin(i*7),i*pi/4),.022,.051)
   g.oval(wood,[0,.169,0],[.045,.061,.045])
 elif key in ['Marigold','Jasmine']:
  for u in np.linspace(-1.,1.,45):
   hanging=.224 if r['name']=='Guest07' else .283 if r['name']=='Mourner' else .31
   c=np.array([.143*sin(u*pi*.5)+.025*(1.-u*u)*sin(3.*u+.41*r['var']),-hanging*cos(u*pi*.5),.036*cos(u*pi*.64)+.038*sin(u*pi+.7)*cos(u*pi*.5)])
   if r['name'] in ['GarlandMaker','Mourner','Guest07'] and int(round(22*(u+1)))%5==0:
    leaf(g,jade,c,c+[.021*sin(71.*u),-.041,.012*cos(u*54)],.011,.008)
   mat=scarlet if int(round((u+1)*22))%11 in [0,1,10] else amber if key=='Marigold' else bud
   g.oval(mat,c,.019,9,6)
   for k in range(6):
    t=k*pi/3+u*13
    g.oval(mat,c+[.015*sin(t),-.004,.015*cos(t)],[.008,.012,.008],6,4)
  for side in [-1,1]:
   g.wire(cord,[[side*.143,0.,0.],[side*.127,.064,0]],[.003,.002])
   g.oval(gold,[side*.138,.019,0],[.013,.01,.013])
 elif key in ['Bundle','Box','Fabric','Silk','Manuscripts']:
  if key=='Box':
   from riverside import crate
   crate(M,g,r)
  elif key=='Manuscripts':
   palm=surface('Palm leaf','a16c39')
   mud=surface('Palm grain','795130')
   for i in range(17):
    box(g,wood if i in (0,16) else palm if i%3 else mud,[.003*sin(i*8),-.046+.006*i,.004*sin(i*2)],[.336,.00595,.141],.002)
   for a in [-1.,1.]:
    for j in range(3):
     box(g,bronze,[0,.053,.061*a-.005*a*j],[.318,.002,.002],.00054)
    g.oval(gold,[.113*a,.058,0.],[.009,.003,.009])
   for x in [-.112,.112]:
    g.wire(scarlet,[[x,y,z]for y,z in [(.057,0),(.057,.072),(-.051,.072),(-.051,-.072),(.057,-.072),(.057,0)]],.0025)
  elif key=='Bundle':
   from weavers import satchel
   satchel(M,g,r,gold,cord)
  else:
   from weavers import bolts
   bolts(M,g,r,gold,cord)
 elif key in ['Hawser','Fishing line'] and r['kind']=='person':
  from riverside import coil
  coil(M,g,r,key)
 elif key in ['Hawser','Fishing line']:
  for i in range(7):
   c=np.array([.003*sin(i),-.126,.013*(i-3)])
   u=np.linspace(0,2*pi,129)
   g.wire(cord,[c+[.139*sin(t),.144*cos(t),.004*sin(t*4+i)] for t in u],.008)
   g.wire(light,[c+[(.139+.0072*sin(51*t))*sin(t),(.144+.0072*sin(51*t))*cos(t),.004*sin(t*4+i)+.0072*cos(51*t)]for t in u],.0019,5)
  for x in [-.11,.11]:
   for off in [-.017,-.008,0,.009,.017]:
    g.wire(wood,[[x+off+.019*sin(t),-.036+.019*sin(t),.056*cos(t)]for t in np.linspace(0,2*pi,20)],.004)
 elif key=='Veena':
  from veena import instrument
  instrument(g,r)
 elif key=='Ladle':
  g.wire(wood,[[-.187,0,0],[.073,0,0]],.013,18)
  g.wire(bronze,[[.037,0,0],[.181,0,0],[.235,.036,0]],[.016,.009,.012])
  g.oval(bronze,[.261,.029,0],[.073,.026,.059],24)
  g.oval(gold,[.261,.042,0],[.061,.016,.048],24)
 else:
  wick=key in ['Light','Flame']
  metal=key in ['Lotus','Light','Rice','Offering','Flame']
  y0=.021 if metal else .048
  rows=[(-.061,.001),(-.061,.081),(-.053,.086),(-.041,.092),(-.021,.123),(.0,.143),(y0,.154),(y0,.142),(-.01,.121),(-.041,.08),(-.043,.001)]
  lathe(g,bronze if metal else wood,rows)
  ring(g,gold if metal else cord,y0,.15,.005)
  ring(g,gold if metal else light,-.054,.083,.004)
  if not metal:
   for i in range(12):
    y=-.047+.008*i
    rad=np.interp(y,*np.array(rows[:7]).T)
    g.wire(light,[circ(rad+.002+.002*sin(22*t+i*pi),y,t)for t in np.linspace(0,2*pi,98)],.004)
   for t in np.linspace(0,2*pi,44,endpoint=False):g.wire(cord,[circ(radius+.001,y,t)for y,radius in rows[1:7]],.003)
  if key in ['Lotus','Offering']:
   pale=surface('Lotus','ec798b');deep=surface('Carmines','ad2149')
   c=np.array([0,.021,0])
   for j in range(3):
    for i in range(11):
     t=2*pi*i/11+j*.3
     leaf(g,[deep,pale,bud][j],c,c+circ(.121-j*.036,.044+j*.029+.021*sin(t*3.),t),.031-.004*j,.021+.006*cos(t*5.))
   g.oval(amber,[0,.083,0],[.029,.033,.029])
   for i in range(8):leaf(g,jade,c,c+circ(.155,.005,i*.785),.044,.024)
  elif wick:
   lathe(g,gold,[(.0,.08),(.037,.04),(.061,.014),(.118,.01),(.122,.042),(.141,.089),(.141,.083),(.122,.02)],36)
   ring(g,gold,.14,.084,.005)
   flare=surface('Diya','ffcc6a')
   M.j['materials'][flare]['emissiveFactor']=[1.,.42,.06]
   for j in range(5):
    c=np.array(circ(.079,.142,j*pi*.4))
    g.wire(flare,[c,c+[0,.016,0],c+[.004,.036,0],c+[.013,.056,.003]],[.003,.009,.005,.0001])
    g.oval(hide,c+[0,.012,0],[.005,.011,.005])
  elif key in ['Grain','Spice','Rice']:
   top=amber if key=='Spice' else (surface('Raw rice','dcc09b') if key=='Rice' else hide)
   g.oval(top,[0,y0-.01,0],[.14,.054,.14],32,16)
   for i in range(167):
    off=.134*sqrt(rng.random());c=circ(off,y0-.009+.054*sqrt(1-(off/.14)**2),i*2.39)
    g.oval(top if i%4 else (scarlet if key=='Spice' else cord),c,[.006,.004,.008],6,4)
  else:
   for i in range(93 if key=='Berries' else 49):
    off=.13*sqrt(rng.random())
    c=circ(off,y0+.058*(1-(off/.13)**2),2.399*i)
    if key=='Berries':
     berry=scarlet if i%3 else amber
     g.oval(berry,c,[.012,.014,.011],9,6)
     g.oval(wood,np.array(c)+[0.,.014,.0],.0032,7,4)
     if i%13==4:leaf(g,jade,c,np.array(c)+circ(.038,.023,i*.82),.013,.009)
    elif key=='Leaves' or i%4==2:
     tip=np.array(c)+circ(.047,.042+.021*sin(i*2.82),i*2.39)
     leaf(g,jade,np.array([0,.004,0]),tip,.026,.045)
     if r['name'] in ['Ahalya','Mala'] and i%3==1:
      g.oval(scarlet if r['name']=='Mala' else bud,tip,[.009,.017,.01],11,6)
    else:
     g.oval(scarlet if i%5 else amber,c,[.021,.024,.021])
     g.oval(jade,np.array(c)+[0,.022,0],[.01,.004,.01],7,5)
 frame=M.node('Held '+key,None,M.attach('hand_r'),extras=dict(reviewProp=True))
 g.finish(frame,key)
 return frame
def carry(rig,r,key,frame,t):
 if getattr(rig.M,'expedition',False):
  from search_tools import carry as hold
  return hold(rig,r,key,frame,t)
 a=pi*t/2.6;lift=.5-.5*cos(a);drum=key in ['Dholak','Dhol','War drum']
 split=key in ['Marigold','Jasmine'];piper=key in ['Ladle','Veena','Bansuri']
 tall=key in ['Bundle','Terracotta','Kalash','Copper','Gourd','Box']
 span=.164 if tall else .148
 if key in ['Fabric','Silk','Box','Manuscripts']:span=.178
 if key in ['Gourd','Terracotta','Kalash','Copper']:span=.135
 if key in ['Fishing line','Hawser']:span=.102
 if piper:span=.092 if key!='Veena' else .17
 if key=='Stone':span=.205
 if key=='Chart':span=.173
 if split:span=.143
 if drum:span=.216
 origin=np.array([.017*sin(a),1.132+.085*lift,.322+.019*sin(a)])
 tilt=euler(4.+4.*sin(a),-5.+9*sin(a),3*cos(a))
 if r['kind']=='ape' and r['name']!='Tara':
  origin+=[.0,.025,.08]
  if key=='Hawser':
   origin+=[.0,.134,.0]
  if key=='Chart':
   origin+=[.0,.034,-.04]
   tilt=euler(23.+6.*lift,-6+13*sin(a),6.*cos(a))
  if key=='Stone':
   tilt=euler(2.,6.*sin(a),-16.+13*lift)
   origin+=[.041*sin(a),.076 if r['name']=='Gandhamadana' else -.017,-.033]
  if key=='Copper':origin+=[0.,.018,-.032]
 if drum:
  origin=np.array([-.037,1.079+.018*cos(2*a),.331])
  tilt=euler(1,-17+3*sin(a),-9+2*cos(a))
  if r['name'] in ('Ketu','FestivalDrummer'):
   origin+=np.array([.021*sin(a),.033,.031])
   tilt=euler(-8+3.*sin(2*a),-17+8*sin(a),-9+6*cos(a))
 if key in ('Hawser','Fishing line') and r['kind']=='person':
  origin+=np.array([-.014,.129,.039])
  tilt=euler(7.3+6.*lift,-9.+12.*sin(a),9.*cos(a))
 if key=='Box':
  origin=np.array([.006*sin(a),1.162+.047*lift,.331+.017*sin(a)])
  tilt=euler(4.4,9.*sin(a),-6.+1.27*cos(a))
 if split:origin+=np.array([0,.124,.041])
 if r['name']=='Tara':
  # Let both forearms rise with the jasmine handles.
  tilt=euler(3.6+3.1*sin(a)-21.*lift,-5.+9.*sin(a),3.*cos(a))
 if key in ('Bundle','Silk','Fabric'):
  origin=np.array([.009*sin(a),1.191+.047*lift,.286+.017*sin(a)])
  tilt=euler(6.2+2.1*cos(a),4.*sin(a),3.7*cos(a))
 if piper:
  origin+=np.array([0,.156,-.046])
  tilt=euler(9.,-5+6*cos(a),17+5*sin(a))
 if key=='Veena':
  origin+=np.array([.05,-.078,.101])
  tilt=euler(15.+2*sin(a),-18+8*lift,17.+6*sin(a))
 if key in ['Light','Flame']:origin+=np.array([0,.048,.021])
 for hand,d in [('r',-1),('l',1)]:
  pose=R_GRIP if d<0 else L_GRIP
  loc=np.array([d*span,-.024,.016])
  curl=.359
  if key in ['Bansuri','Ladle']:
   cuff=mul(euler(0,-d*20,-81),pose)
   loc=np.array([d*span,0.,0.]);curl=.812
  elif key=='Veena':
   if d>0:
    loc=np.array([.131+.059*lift,.01,.022])
    cuff=mul(euler(26.,2.,67.),pose)
    curl=.52+.052*cos(2*a)
   else:
    loc=np.array([-.113,.121,.036])
    cuff=mul(euler(-47.,-34.,-61.),pose)
    curl=.392+.133*sin(a*4)
  elif split:
   cuff=mul(euler(0,-d*22,-d*17),pose)
   loc=np.array([d*span,0.,0.]);curl=.83
  else:
   if key=='Veena':loc+=np.array([.13,.029,.014])
   if drum:
    loc=np.array([d*span,0,.024])
    if d>0:
     loc[0]+=.068*(sin(a*3)**2)
     loc[1]+=.029*cos(6*a)
    curl=.159
   if key in ['Manuscripts','Fabric','Box','Silk']:loc[1]=-.037
   if key=='Bundle':loc+=np.array([d*.014,-.024,.032]);curl=.329
   if key in ['Silk','Fabric']:loc+=np.array([-.009*d,.004,.029]);curl=.244
   if key=='Stone':loc+=np.array([-.038*d,-.049,.024]);curl=.287
   if key=='Copper':loc+=np.array([.008*d,-.008,.0]);curl=.287
   if key=='Chart':loc[1]=-.014;curl=.51
   if key in ['Fishing line','Hawser']:loc[1]=-.018;curl=.526
   cuff=mul(euler(-5.,-d*(24 if not drum else 8),d*(15. if drum else 31.)),pose)
   if key=='Box':
    loc=np.array([.174*d,-.113,.042])
    cuff=mul(euler(4.,-21*d,-42*d),pose)
    curl=.35
   if key in ('Hawser','Fishing line') and r['kind']=='person':
    loc=np.array([d*(.101 if key=='Fishing line' else .114),-.041,.027])
    cuff=mul(euler(.0,-d*24.,d*35.),pose)
    curl=.594
   if key in ('Silk','Fabric','Bundle'):
    sack=key=='Bundle'
    loc=np.array([d*(.135 if sack else .15),-.093 if sack else -.067,.061 if sack else .071])
    cuff=mul(euler(7.,-d*32.,-d*(38. if sack else 56.)),pose)
    curl=.271 if sack else .346
  q=mul(tilt,cuff)
  mark=np.array([d*.081,-.018,-.004])
  if hasattr(rig.M,'fist'):mark*=rig.M.fist
  wrist=origin+rotate(tilt,loc)-rotate(q,mark)
  pole=[d*.336,1.004,-.018] if r['name']=='Tara' else [d*.489,1.036,-.073]
  rig.arm(hand,wrist,pole)
  name='hand_'+hand
  rig.orient(name,mul(q,rig.rest[name][1]))
  grip(rig,hand,curl)
  if key in ('Bundle','Silk','Fabric'):
   # Place each finger over the rolled selvage or round the lower bag.
   # Drive goals in the parcel frame. The pivot is identical on both hands.
   from weavers import clasp
   clasp(rig,hand,d,key,origin,tilt)
  if d<0 and t==0.:
   rig.M.j['nodes'][frame].update(translation=(mark-rotate(inverse(cuff),loc)).tolist(),rotation=inverse(cuff).tolist())
