from action import *
from fittings import tool_for
from jewels import colours,signet

def armament(M,r,key):
 if key in ['Hunter','Archer','Sling','Banner']:
  from martial import gear
  return gear(M,r,key)
 from kushti import hilt
 if getattr(M,'sword',False):
  from Principals.mudra import hilt
 shaft=M.node('Grip '+key,None,M.attach('hand_r'),translation=hilt(M).tolist() if hasattr(M,"fist") else [-.076,-.024,-.005],rotation=inverse(R_GRIP).tolist(),extras={'reviewProp':True})
 g=Metalwork(M)
 mats=colours(M,r['gem'],r['sash'])
 if r['name']=='Shatrughna' and key=='Sword':
  from court_blade import make
  make(M,shaft,mats)
  return
 bronze,gold,shine,ruby,hide,lining=mats
 steel=M.material('Watered steel',tint('adb2c4'),.68,.23)
 wood=M.material('Sandal',tint('713624' if key!='Staff' else '8b4d21'),.05,.64)
 if key=='Oarsman':
  from rivercraft import timber
  wood=timber(M,r['name'])
 def bar(mat,bot,top,radius):g.wire(mat,[[0,bot,0],[0,top,0]],radius,16)
 def ring(y,rad=.023,height=.005):bar(gold,y-height,y+height,rad)
 def blade(x,y,h,w,side=0):
  u=np.linspace(0,1,17)[:,None]
  for z in [-1,1]:
   q=np.array([-1,-.72,0,.72,1])
   X=x+w*np.maximum(.003,np.sin(pi*(u*.81+.19)))**.74*q+u**2*side
   Y=y+u*h+q*0;Z=z*w*.28*(1-abs(q))*(1.-.94*u)
   pts=np.stack([X,Y,Z],axis=2)
   from couture import open_sheet
   open_sheet(g,steel,pts if z==1 else pts[:,::-1])
  g.wire(gold,[[x+side*t*t,y+t*h,w*.28*(1.-.94*t)] for t in np.linspace(0,.666,15)],.0021)
 short=key in ('Sword','Smith','General','Hunter','Archer','Shield','Sling')
 low=-.167 if short else -1.131
 top=.122 if short else .484 if key in ('Mace','Thunder','Colossus') else .623
 if key=='Reins':low=-.139;top=.273
 if key in ('Mace','Colossus','Thunder'):
  if r['name'] in ('Rishabha','Rabhasa','VanaraWarrior'):
   from garrison import weapon
   weapon(M,g,r['name'])
  else:
   from gada import mace
   mace(M,g,r,mats)
  g.finish(shaft,'Inlaid gada')
  return
 if r['name']=='Jambavan':
  low=-1.164
 elif key=='Staff':
  low=-1.183 if r['name'] not in ('Visitor','Gautama','Vishvamitra') else -1.193
 if hasattr(M,'walking_stick'):
  from ashrama import SHOE
  low=-M.walking_stick[2]
  g.oval(bronze,[0,low,0],SHOE,24,14)
  if key=='Staff':
   from danda import PATTERN
   hue,top,_,_=PATTERN[r['name']]
   wood=M.material('Oiled hardwood',tint(hue),.075,.518)
 if hasattr(M,'planted'):
  from ashrama import SHOE
  low=-M.planted[2]
  g.oval(bronze,[0.,low,0.],SHOE,24,14)
 if r['name']=='Jambavan':
  wood=M.material('Ironwood staff',tint('421f15'),.054,.514)
  pale=M.material('Sandalwood knot',tint('995026'),.118,.509)
  bar(wood,low,top,.0208)
  for j in range(19):
   p=j*2*pi/19.
   g.wire(pale if j%3==0 else hide,[[.02035*cos(p+.19*sin(10.*t+j)),t,.02035*sin(p+.19*sin(10.*t+j))]for t in np.linspace(low,top,72)],.00128 if j%2 else .00191,5)
  for h in [.14,.188,.499,low+.091]:
   for x in [-1.,1.]:ring(h+x*.011,.0241,.002)
   bar(bronze,h-.009,h+.009,.0226)
   ring(h,.0236,.0023)
  bar(hide,-.103,.102,.0248)
  g.wire(bronze,[[.0247*cos(t),-.106+.212*t/(18*pi),.0247*sin(t)] for t in np.linspace(0,18*pi,174)],.00166,6)
  for s in [-1.,1.]:
   for k in range(6):
    p=k*pi/3.
    g.wire(gold,[[s*(.023+.013*sin(u*pi))*cos(p),top-.11+u*.097,(.023+.013*sin(u*pi))*sin(p)]for u in np.linspace(0,1,14)],.00244,6)
 else:bar(wood,low,top,.0162)
 if r['name']=='GroveGuard':
  # The bronze shoe rolls around a fixed centre as she leans on the lance.
  g.oval(bronze,[0.,low-.004,0.],.0197,24,14)
 for y in [low,low+.021,-.109,-.091,.092,.11,top-.035,top]:
  ring(y,.0193)
 bar(hide,-.091,.092,.0175)
 g.wire(bronze,[[.0175*cos(t),-.09+.18*t/(18*pi),.0175*sin(t)] for t in np.linspace(0,18*pi,174)],.00188,6)
 if key=='Reins':
  from reins import craft
  craft(M,g,shaft,r,mats)
  # A driver's short goad with a cased grip and two loops of leather.
  if r['name']=='Matali':
   g.wire(bronze,[[0,.251,0],[.041,.273,.009],[.072,.268,.017],[.096,.218,.0]],[.011,.008,.006,.00031])
  else:
   from reins import crook
   crook(g,r['name'],mats)
  for h in (.181,.2,.212,.27):ring(h,.014)
  if r['name']=='Mahout':blade(0,.273,.092,.014)
 elif key=='Axe':
  from couture import open_sheet
  from armour import arc
  moon=M.material('Axe | sharpened edge',tint('cbd5da'),.86,.171)
  core=M.material('Axe | dark etching',tint('43515f'),.69,.37)
  for s in [-1,1]:
   # Different lengths on the poll and the forward cutting edge.
   reach=.228 if s<0 else .129
   radius=.21 if s<0 else .154
   def bit(u,v,z):
    edge=(.144+.428*(v-.44)**2)
    x=s*(.013+reach*u*(.815+.196*sin(pi*v)-.117*sin(2*pi*v)))
    y=top-.053+.084*(v-.5)+(.469+.531*u)*(2*v-1)*radius*u*u+.084*u*u*(v-.5)
    y-=.029*sin(u*pi)*cos(v*2.*pi)+.043*u**3
    d=.011*(1-u**2.78)*(.78+.28*sin(pi*v))+.001
    return [x,y,z*d]
   for z in [-1.,1.]:
    for x0,x1,material in [(0,.716,core),(.716,.88,steel),(.88,1,moon)]:
     open_sheet(g,material,[[bit(u,v,z)for u in np.linspace(x0,x1,12)] for v in np.linspace(0,1,37)])
    for v in (0.,1.):open_sheet(g,steel,[[bit(u,v,a)for u in np.linspace(0,1,34)]for a in (-1,1)])
    for u in [.636,.7,.722]:g.wire(gold if u!=.7 else bronze,[bit(u,v,z)for v in np.linspace(0.,1.,27)],.00189)
    for v in [.0,.098,.901,1.]:g.wire(bronze,[bit(u,v,z) for u in np.linspace(0,.734,26)],.0023)
    for v in [.21,.32,.43,.54,.65,.76]:
     arc(g,gold,[bit(.198,v,z),bit(.367,v-.055,z),bit(.502,v+.061,z),bit(.627,v,z)],[.001,.0034,.0021,.0007])
    signet(g,mats,np.array([s*reach*.29,top-.052,z*.017]),.028,8)
  for h1 in (-.122,-.084,-.021,.001):ring(top+h1,.027,.007)
  blade(0,top,.147,.027)
 elif key in ('Spear','Lance','Sky','Trident','Fire','Sea','Mountain'):
  from lance import point
  point(M,g,r,top,key,mats)
 elif key=='Oarsman':
  from rivercraft import paddle
  paddle(M,g,r['name'],mats,wood,top)
 elif key=='Staff' and hasattr(M,'walking_stick'):
  from danda import finial
  finial(M,g,r,wood,low,mats)
 elif key=='Staff' and r['name']!='Jambavan':
  from armour import arc
  end=r['name'] in ('Vishvamitra','Atri','Trijata')
  bamboo=M.material('Wood grain',tint('452319'),.089,.541)
  for j in range(14):
   phi=j*pi/7.
   g.wire(bamboo if j%3 else hide,[[.0162*sin(phi+.061*sin(k*11.+j)),k,.0162*cos(phi+.061*sin(k*11.+j))] for k in np.linspace(low,top,92)],.00091,5)
  for v in [-.826,-.563,-.322,.266,.481,.537]:
   bar(bamboo,v-.008,v+.01,.0178)
   ring(v-.008,.018,.0015)
  for i in range(3):
   tt=np.linspace(0,12*pi,84)
   g.wire(hide if i else bronze,[[.018*cos(t),top-.117+.051*i+t*.00126,.018*sin(t)] for t in tt],.00299,6)
  if end:
   for s in [-1,1]:
    arc(g,wood,[[0.,top,.0],[s*.029,top+.063,.013],[s*.063,top+.094,.007],[s*.072,top+.134,.0]],[.014,.009,.008,.002])
    g.oval(gold,[s*.072,top+.134,0],.005)
   g.wire(bronze,[[.056*cos(t),top+.147+.057*sin(t),.0] for t in np.linspace(0,2*pi,47)],.005)
   g.wire(gold,[[.031*cos(t),top+.147+.032*sin(t),.0] for t in np.linspace(0,2*pi,33)],.002)
   g.oval(wood,[0,top+.147,.0],[.014,.031,.013])
  else:
   arc(g,wood,[[0,top-.026,.0],[0,top+.037,.0],[.021,top+.082,.002],[.056,top+.084,.0],[.079,top+.067,.0]],[.015,.018,.022,.021,.015],14)
   g.oval(bronze,[.079,top+.067,.0],.016)
  def cord(a):
   return [.014+.024*sin(a),top-.064-.079*cos(a),.014+.024*sin(a*.5)]
  if r['name'] in ('Attendant04','Bearer','Trijata'):
   # Space the beads by length instead of angle. The long sides of the
   # ellipse would otherwise have gaps and the ends would be crowded.
   path=np.array([cord(t)for t in np.linspace(.0,2*pi,93)])
   g.wire(hide,path,.00185,7)
   dist=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
   beads=np.stack([np.interp(np.linspace(.0,dist[-1],26,endpoint=False),dist,p)for p in path.T],1)
   for j,p in enumerate(beads):g.oval(wood if j%5 else gold,p,.0064,11,7)
  else:
   for j in range(23):g.oval(wood if j%5 else gold,cord(pi*2*j/22),.0065,8,5)
 elif short:
  blade(0,top,.745 if key!='Sling' else .34,.044,-.092)
  g.wire(bronze,[[-.122,top+.044,0],[-.055,top+.006,0],[0,top,0],[.055,top+.006,0],[.122,top-.04,0]],[.009,.017,.026,.017,.009])
  signet(g,mats,np.array([0,top,.027]),.029,7)
  g.oval(gold,[0,low,0],.027)
 else:
  for layer in [0,1]:
   g.wire(gold,[[.043*sin(k),top+.038+.047*cos(k),.013*layer]for k in np.linspace(0,pi*2,32)],.004)
  for s in [-1,1]:g.oval(ruby,[s*.038,top+.04,0],.012)
  g.oval(wood,[0,top+.04,0],[.017,.04,.017])
 g.finish(shaft,key+' inlaid')

def perform(M,r,role,sample_count=17):
 source=json.loads(read(fit/(role+'.json')))
 times=np.linspace(0,5.2,sample_count)
 rig=Skeleton(M);key=tool_for(r) if r['kind']=='person' else ('Mace' if r['gear'] in ['Wind','Strike','Ox','Lion'] else '')
 if r['name']=='Jambavan':key='Staff'
 from wares import ware,equipment,carry
 from village import VILLAGE,LANKA,DRUMS,pose as village_pose
 resident=r['name'] in VILLAGE
 hinged=r['name'] in LANKA
 if hinged:
  from archers import plates,hinges
 goods=ware(r)
 from offering import BEARERS
 if r['name'] in BEARERS:
  from offering import carry
 from samagri import GOODS as ritual
 if r['name'] in ritual:
  from samagri import carry
 if goods=='Bansuri':
  from bansuri import equipment,carry
 if goods=='Veena':
  from gandharva import equipment,carry
 if r['name'] in DRUMS:
  from gandharva import equipment
  from dhol import carry
 from trade import TOOLS
 if r['name'] in TOOLS:
  from trade import equipment,carry
 from court_sari import FLOWERS
 if r['name'] in FLOWERS:
  from Principals.mala import mala,threading,string_motion
  def equipment(M,r,goods):
   M.offset=np.zeros(3)
   M.bends=[]
   mala(M,r['name'],M.nameid('KnightRig'))
  def carry(rig,r,goods,frame,t):
   threading(rig,t*9.6/5.2,r['name'])
   M.bends.append(rig.lei)
 if goods:
  key=None;frame=equipment(M,r,goods)
 aiming=hasattr(M,'bow_style')
 fighter=getattr(M,'fighter',False)
 if fighter:
  from battle import combat
  from archers import plates,hinges
 if aiming:
  from archers import equip,draw,plates,hinges
  flight=[]
  equip(M,r)
 elif r.get('mounted'):
  from saddle import grips
  grips(M)
 elif key:armament(M,r,key)
 samples=[];origins=[];keys=set()
 side=(1 if r['var']%2 else -1)
 for i,t in enumerate(times):
  rig.rot=rig.orig.copy();rig.lengths=rig.original_lengths.copy()
  for k,v in source.items():
   if k not in rig.rot:continue
   if len(v)==sample_count:
    rig.rot[k]=norm(np.array(v[i]))
   else:
    # Interpolate the reference performance before the prop and contact solves.
    cursor=(len(v)-1)*i/(sample_count-1)
    start=int(cursor)
    rig.rot[k]=blend(np.asarray(v[start]),np.asarray(v[min(start+1,len(v)-1)]),cursor-start)
  a=t*pi/2.6;act=sin(a)**2
  rig.orient("Head",mul(euler(-.5+1.84*sin(a)+r['mood']*2.4,side*(3.56+5.6*sin(a)),side*(.4+1.887*act)),rig.rest['Head'][1]))
  if r['kind']=='ape':
   if r['name']=='Tara':settle(rig,'Sita')
   twist=.32*sin(a)
   for j in range(8):
    bone='Tail0'+str(j)
    rig.turn(bone,euler(3.3*sin(a+j*pi*.16),4.16*cos(a+j*.46),twist))
  elif r['sex']=='F':
   settle(rig,'Sita')
   # Crescent of the lower hand follows the garment over the stomach.
   if r['var']%3==1:rig.arm('l',[.156,1.116+.024*act,.194],[.31,1.104,-.1],.81)
   if r['var']%3==2:rig.arm('r',[-.138,1.198+.017*sin(a),.249],[-.43,1.184,-.124],.88)
  else:settle(rig,'Lakshmana')
  if r['kind']=='person':
   from stature import posture
   posture(rig,r,t)
  if r['sex']=='M' and not fighter and not resident:
   for hand,d in [('l',1),('r',-1)]:
    if d==-1 and key:continue
    if d==1 and role=='RestJanaka' and r['var']%2:continue
    margin=.319 if r['w']<1.1 else .365
    gesture=(r['var']+d)%4
    if gesture<2:
     handgoal=[d*(margin+.021*sin(a)),.947+.025*act,.101+.028*cos(a)]
    else:handgoal=[d*(.176+.093*cos(a)),1.095+(.071 if gesture==2 else .117)*act,.269+.022*sin(a)]
    rig.arm(hand,handgoal,[d*.478,1.06,-.127],1.)
    for digit in ['index','middle','ring','pinky']:
     for n in range(1,4):
      bone=f'{digit}_0{n}_{hand}'
      rig.rot[bone]=mul(rig.orig[bone],euler((14.+3.*act) if digit!='index' else 9.))
  if r['kind']=='person' and r['gear']=='Thorns':
   for hand,d in [('l',1),('r',-1)]:
    if d==1:
     rig.arm(hand,[.348,1.471+.055*sin(a),.373],[.439,1.149,.12])
     rig.orient('hand_l',mul(euler(21+7*sin(a),-48.,54.),rig.rest['hand_l'][1]))
    else:rig.arm(hand,[-.413,1.076+.066*cos(a),.203],[-.614,1.233,-.047])
    grip(rig,hand,.321+.161*sin(a))
  if not aiming:stance(rig,'Sita' if r['sex']=='F' and r['kind']=='person' else 'Ravana' if r['w']>1.1 else 'Rama',t)
  if key and not aiming and not fighter and not resident:
   angle=-1.5*sin(a) if key in ('Sword','Hunter','Archer','General','Sling') else 0
   cuff=mul(euler(angle,-24,(12 if key in ("Sword","General","Axe") else 0)+angle),R_GRIP)
   hold=np.array([-.431,1.213,.269])
   rig.arm('r',hold-rotate(cuff,[-.076,-.024,-.005]),[-.59,1.01,.03])
   rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
   grip(rig,'r',.951)
  if r['kind']=='person':
   from armour import KIT,protect
   if not fighter and r['name'] in KIT and (r['gear'] in ['Shield','Dushana','General','Khara','Sword'] or r['name'] in ['Narantaka','Warden']):protect(rig,r,t)
   if key and not aiming and not fighter and (r['name'] in KIT or key in ('Archer','Hunter')):
    from martial import fight
    fight(rig,r,key,t)
    if r['sex']!='F' and (key in ('Archer','Hunter') or r['var']%3==1):stance(rig,'Lakshmana',t)
   from audience import listen
   listen(rig,r,t)
   if r['sex']=='F':
    from rasika import performance
    performance(rig,r,t,goods)
   if r['crest']=='halo' or r['name']=='Matali':
    from celestial import gesture
    gesture(rig,r,t)
  if r['kind']=='ape':
   from kishkindha import bearing
   bearing(rig,r,t)
  if r['name']=='Hanuman':
   from maruti import poise
   poise(rig,t)
  if r['name']=='Jambavan':
   from riksaraja import counsel
   counsel(rig,t)
  if r['kind']=='person':
   if resident:village_pose(rig,r,t)
   else:
    from pilgrimage import story
    story(rig,r,key,t)
  if goods:carry(rig,r,goods,frame,t)
  if hinged:plates(rig,t)
  if hasattr(M,'walking_stick'):
   from ashrama import shaft_pose
   shaft_pose(rig,r,t)
  elif (r['name'] in ritual or r['name']=='Father') and not resident:
   for leg,lift in [('l',.00119),('r',.00137)]:
    rig.shift('calf_'+leg,[0.,lift,0.])
  if aiming:
   flight.append(draw(rig,r,t))
   plates(rig,t)
  elif fighter:
   combat(rig,r,key,t)
   plates(rig,t)
  if r['name']=='Kumbhakarna':
   from colossus import weight
   weight(rig,r,t)
  if r['name'] in ('Bharata','Shatrughna','Vibhishana','Suparshva'):
   # Match the sole, including its rolled edge, after the court stance.
   from safar import ground
   turn,spread={'Bharata':(-5.,13.),'Shatrughna':(8.,17.),
                'Vibhishana':(6.,14.),'Suparshva':(-8.,13.)}[r['name']]
   ground(rig,turn,spread)
  if hasattr(M,'fist') and key in ('Mace','Colossus') and not getattr(M,'sword',False):
   from kushti import tighten
   tighten(rig)
  rig.joints()
  if r['kind']=='person' and hasattr(M,'pronation'):
   from court_fit import finish
   finish(rig,r)
  if hasattr(M,'tack'):
   from reins import swing
   swing(rig,t)
  samples.append(rig.rot.copy())
  origins.append(rig.lengths.copy())
  keys.update(k for k in rig.rot if np.linalg.norm(rig.rot[k]-rig.orig[k])>.000001)
 if r['name'] in FLOWERS:
  string_motion(M,times,period=5.2)
 if hasattr(M,'tack'):
  from reins import record
  record(M,times)
 if hasattr(M,'sling'):
  from gandharva import settle as lower
  lower(M,times)
 if aiming:
  from Principals.dhanush import archers_motion
  archers_motion(M,times,flight)
 if aiming or fighter or hinged:
  hinges(M,times)
 for k in sorted(keys):
  a=np.stack([r[k] for r in samples])
  a[-1]=a[0]
  for i in range(1,len(a)):
   if np.dot(a[i-1],a[i])<0:a[i]*=-1
  idx=M.nameid(k)
  M.j['nodes'][idx].setdefault('extras',{})['standing']=rig.orig[k].tolist()
  M.j['nodes'][idx]['rotation']=a[0].tolist()
  M.track(idx,'rotation',times,a)
 for k in rig.original_lengths:
  a=np.stack([sample[k]for sample in origins])
  if np.max(abs(a-rig.original_lengths[k]))<1.e-8:continue
  a[-1]=a[0]
  idx=M.nameid(k)
  M.j['nodes'][idx].setdefault('extras',{})['mount']=rig.original_lengths[k].tolist()
  M.j['nodes'][idx]['translation']=a[0].tolist()
  M.track(idx,'translation',times,a)
