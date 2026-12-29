"""Rishyamuka scouting parties, engineers, twins and healers.
Each role has a stance, jaw, age, coat, rank, head wrap and clasp of its own.
"""
from kishkindha import *
from face import tangents
from jewels import signet,colours
from couture import open_sheet
from wares import leaf
from seam import seal

# head topology, mass, hair arrangement, hair, complexion, crown, mantle, pose, expression and face landmarks
ROLES={
 'Jambavan':('janaka',.948,'sage','251517','573223','bear','robe','counsel',-.04,[0]*8),
 'Sushena':('janaka',.32,'sage','9c7256','a46646','leaf','robe','mix',.062,[4,1,3,4,1,1,1,5]),
 'Shatabali':('lakshmana',.65,'king','6f4632','9f5536','north','hide','call',-.24,[6,3,-1,-4,-1,6,-2,4]),
 'Vinata':('ketu',.49,'lion','7d2e17','ac6332','sun','silk','rise',-.111,[-5,4,-2,3,-2,-3,1,-4]),
 'Dadhimukha':('vishvamitra',.28,'silver','927354','8e542d','silver','robe','mix',.16,[2,5,3,3,1,1,2,3]),
 'Rishabha':('rama',.939,'lion','301310','8d4029','horn','hide','club',-.268,[6,7,-4,-4,2,5,-3,4]),
 'Gavaya':('lakshmana',.31,'rook','623726','9c5536','wrap','silk','watch',.187,[-4,3,-1,2,1,-5,3,4]),
 'Gandhamadana':('ketu',.870,'king','47261b','915331','leaf','hide','stone',-.29,[5,3,-3,1,2,3,-3,4]),
 'Sharabha':('rama',.355,'crest','733919','a55430','leaf','silk','scout',.134,[-5,-1,1,-3,1,-3,1,1]),
 'PramathiVanara':('lakshmana',.481,'knot','933614','9e4c27','fire','band','rise',-.241,[-2,4,1,-4,1,3,-2,1]),
 'Rabhasa':('ketu',.831,'king','3a1817','7f412a','north','hide','club',-.25,[4,-3,-4,-2,1,-3,-1,-2]),
 'VanaraScout':('lakshmana',.154,'rook','52251a','935334','wrap','band','watch',.077,[-1,-3,1,-1,1,-4,-1,-2]),
 'Nala':('rama',.47,'knot','7f4320','a15a35','scribe','robe','map',.137,[3,1,-1,3,1,-2,2,-2]),
 'Nila':('ketu',.733,'crest','341c1c','84513b','fire','hide','rope',-.128,[4,4,-3,-4,1,6,-2,2]),
 'Mainda':('lakshmana',.314,'crest','95421d','ae6537','sun','silk','twin',.18,[-1,3,-1,2,2,-1,2,3]),
 'Dvivida':('lakshmana',.374,'king','713a20','ac613c','moon','silk','twin',-.229,[3,2,-2,-2,1,0,-1,2]),
 'VanaraWorker':('rama',.287,'field','391d15','985b34','wrap','band','stone',-.04,[3,-2,-4,1,2,4,1,2]),
 'VanaraWarrior':('rama',.69,'king','632a17','9e4628','north','hide','club',-.31,[5,1,1,1,3,3,-2,3])}
def muzzle(q,r):
 base,power,style,dye,skin,crest,cloth,pose,mood,shape=ROLES[r['name']]
 x,y,z=q.T*1000;u=abs(x);side=np.tanh(x/13.)
 front=ramp(z,24.,89.)
 eye=bell(y-93,18)*bell(u-30,21)*front
 cheek=bell(y-58,17)*bell(u-51,29)*front
 jaw=bell(y-12,28)*bell(u-36,39)*front
 nose=bell(y-53,15)*bell(x,20)*front
 brow=bell(y-106,14)*bell(u-25,25)*front
 lip=bell(y-29,17)*bell(x,34)*front
 angle=.145 if mood<0 else -.061
 # Animated point deltas use the same non-linear mapping as the neutral head.
 power2=power-.26
 projection=.766+.29*power+(.149 if style in ['king','sage'] else .0)
 p=(q+(simian(q)-q)*projection)*1000.
 p[:,0]+=side*((7.3*power2+3.)*jaw+2.93*cheek+3.15*lip+(2.+power)*nose)
 p[:,1]+=angle*(u-28.)*brow+2.31*eye+3.*mood*brow-3.7*power2*jaw+(u-19.)*lip*mood*.61
 p[:,2]+=4.63*cheek+1.2*jaw-2.35*nose+brow*(2.16+3.*power)+2.4*lip
 p[:,0]+=side*(1.27*nose+.138*(u-29.)*eye+.197*(u-18.)*lip)
 p[:,1]+=mood*bell(u-28.,14)*lip*7.71-1.38*eye
 p[:,2]+=2.01*cheek+1.11*lip-1.3*eye-3.72*bell(y-43.,4)*bell(u-11.,10.)*front
 if r['name']=='Vinata':
  p[:,0]+=side*(4.6*jaw-1.9*cheek)
  p[:,1]+=brow*2.15+1.6*eye
  p[:,2]+=1.79*nose+1.61*lip
 if r['name']=='PramathiVanara':
  p[:,0]-=side*3.6*jaw
  p[:,1]+=brow*(4.87+.097*(u-30.))-2.1*lip
  p[:,2]+=3.2*lip-1.22*nose
 if r['name']=='VanaraWorker':
  p[:,1]+=brow*2.87-1.87*jaw
  p[:,2]+=2.6*brow+1.8*lip+1.47*cheek
 from search_party import profiles,portrait
 if r['name'] in profiles:
  p=portrait(r,p,x,y,z)
 return p*.001
def visage(M,F,r):
 name=r['name']
 base,power,style,dye,skin,crest,cloth,pose,mood,shape=ROLES[name]
 add_head(M,F,dict(r,face=base,shape=shape,shade=.987,mood=mood,crest='royal'),base)
 mesh=next(k for k in M.j['meshes']if k['name']==name+' expression mesh')
 for index,pr in enumerate(mesh['primitives']):
  at=pr['attributes'];q=M.arr(at['POSITION'])
  points=muzzle(q,r)
  for target in pr['targets']:
   src=target['POSITION']
   M.set(src,muzzle(q+M.arr(src),r)-points)
  M.set(at['POSITION'],points)
  tri=M.arr(pr['indices']).reshape(-1,3)
  if index==0:
   n=smooth(points,tri,M.arr(at['NORMAL']))
   M.set(at['NORMAL'],n);M.set(at['TANGENT'],tangents(points,n,M.arr(at['TEXCOORD_0']),tri))
   x,y,z=points.T*1000
   u=abs(x)
   muzzle_high=ramp(z,81,136)*(1.-ramp(y,33.,74.))*(1.-ramp(u,35,66))
   shade=1.-.21*bell(y-88.,15.)*bell(u-32,29)-.43*ramp(u,51,78.)*bell(y-31,53)
   ink=M.arr(at['COLOR_0'])*(np.array([1.,.91,.791])*(.797+.243*r['shade']))*shade[:,None]
   ink+=muzzle_high[:,None]*np.array([.109,.128,.095])
   if getattr(M,'turning_shoulder',False):
    # Soften the ends of the fur on the longer chin.
    shade=bell(y+16.-.004*u*u,10.)*ramp(z,93.,139.)
    ink*=1.-.351*shade[:,None]
    if name not in ('Rabhasa','Vinata','VanaraScout'):
     ink*=np.array([.962,.842,.831])
   M.set(at['COLOR_0'],np.clip(ink,0.,1.))
 seal(M,mesh)
 head=M.arr(mesh['primitives'][0]['attributes']['POSITION'])
 if getattr(M,'expedition',False):
  from search_mane import grow
  grow(M,r,F,head,style,dye,power)
 else:mane(M,r,F,head,style,dye)
 insignia(M,r,F,head)

def insignia(M,r,F,Q):
 name=r['name']
 base,power,style,dye,skin,crest,cloth,pose,mood,shape=ROLES[name]
 g=Metalwork(M)
 old,gold,light,gem,hide,lining=mats=colours(M,r['gem'],r['skirt'])
 ivory=M.metal[9];red=M.metal[10];seed=M.metal[-1]
 polar=crest in ['north','silver','moon'] and name!='VanaraWarrior'
 top=crest in ['sun','fire','north','moon','horn'] and name!='VanaraWarrior'
 if polar:
  light=M.material('Forge | moon',tint('e0e0de'),.82,.23)
  gold=M.material('Forge | moon',tint('bebfc5'),.76,.33)
 silk=M.material('Forge | silk',tint(r['skirt']),.09,.47)
 edge=M.material('Forge | silk',tint(r['skirt'])*.434,.11,.61)
 mat=silk if not top else old
 def circ(t,h,b=.0):
  if getattr(M,'expedition',False):
   from search_mane import rim
   if h>1. and top:
    # Stand the pierced crest clear of the forelock.
    b+=min(.017,.014*(h-1.))
   return rim(t,h,b)
  return np.array([(.103+b-.004*h)*sin(t),(.145 if name in ["Vinata","VanaraWorker","PramathiVanara"] else .136)+.033*h-.024*abs(sin(t))-.039*(1.-cos(t)),.002+(.131+b-.011*h)*cos(t)])
 for j in range(6):
  t=j*.191
  g.wire(mat if j%3 or not top else edge,[circ(a,t+.158*sin(a+.169*j),.003*sin(pi*t))for a in np.linspace(.0,2*pi,66)],.00565,7)
 for sign in (-1.,1.):
  inset=.0068 if name=='VanaraWarrior' else .003
  g.wire(gold if crest!='wrap' else edge,[circ(t,.461+.583*sign+.151*sin(t),inset)for t in np.linspace(0,2*pi,81)],.00286,7)
  x=sign*(.101+.004*power)
  if getattr(M,'expedition',False):
   # Follow the actual lobe. Width, ear height and forward depth differ
   # between the face sources and the hoop needs a post through the skin.
   zone=(Q[:,0]*sign>.064)&(Q[:,1]>.034)&(Q[:,1]<.063)&(Q[:,2]<.029)
   near=Q[zone]
   source=near[np.argmin(np.linalg.norm(near-[x,.05,.017],axis=1))]
   x=.74*source[0]+.26*x
   arc(g,gold,[source-[sign*.003,0.,0.],source+[sign*.003,.0,.004],[x,.05,.017]],
       [.0027,.00317,.00293],8,10)
   g.oval(old,source,.0047,11,7)
  g.oval(gold,[x,.05,.017],.0083,9,7)
  g.oval(gem,[x,.05,.023],.0056,10,8)
  g.wire(gold,[[x+sign*.004*sin(t),.033+.016*cos(t),.017+.014*sin(t)]for t in np.linspace(0,pi*2,31)],.0032,7)
  if top or crest=='silver':
   g.oval(light,[x,.015,.017],.0051,10,6)
   g.oval(gem,[x,.008,.017],[.0047,.008,.0047])
 def at(x,y):
  mask=(abs(Q[:,0]-x)<.006)&(abs(Q[:,1]-y)<.006)
  return [x,y,(Q[mask,2]-.32*np.hypot(x-Q[mask,0],y-Q[mask,1])).max(initial=.092)+.0016]
 if name=='VanaraWorker':
  for i in range(-5,6):
   b=.081*i
   g.oval(old,circ(b,.14+.33*(i%2),.008),.0041,8,6)
  for i in range(-1,2):
   g.wire(ivory,[at(.026*t,.12+i*.005+.003*t*t)for t in np.linspace(-1,1,19)],.00149)
  g.oval(red,at(.0,.118),[.0047,.008,.0047])
 if name=='Dadhimukha' and getattr(M,'expedition',False):
  from honey import circlet
  circlet(g,circ,[old,gold,light,gem,hide,lining])
  g.oval(red,at(.0,.119),[.0039,.0091,.00187],12,11)
 elif pose=='stone' and getattr(M,'expedition',False):
  from quarry import brow
  brow(g,circ,mats,silk,edge,name)
  if name=='Gandhamadana':
   for d in (-1.,1.):
    path=[at(d*(.004+.011*v),.114+.021*v)for v in np.linspace(.0,1.,13)]
    g.wire(ivory,path,np.linspace(.00133,.00257,13),7)
   g.oval(red,at(.0,.123),[.0031,.0052,.0018])
 elif pose in ('watch','scout') and getattr(M,'expedition',False):
  from pathfinders import band
  band(g,circ,mats,silk,edge,name)
  if name=='VanaraScout':
   for h in (0.,.0063):
    g.wire(ivory,[at(t*.021,.12+h+.0036*t*t)for t in np.linspace(-1.,1.,17)],.00197,7)
   g.oval(red,at(.0,.124),[.003,.006,.002],13,9)
  else:
   for d in (-1.,1.):
    path=[at(d*(.005+.01*v),.118+.018*v)for v in np.linspace(.0,1.,13)]
    g.wire(red if name=='Sharabha' else ivory,path,np.linspace(.00137,.00252,13),7)
   g.oval(red,at(.0,.123),[.00283,.0057,.00219])
 elif pose in ('call','rise') and getattr(M,'expedition',False):
  from signals import brow
  brow(g,circ,[old,gold,light,gem,hide,lining],name)
  for d in (-1.,1.):
   path=[at(d*(.004+.007*v+.004*v*v),.116+.019*v)for v in np.linspace(.0,1.,13)]
   g.wire(red if name=='Vinata' else ivory,path,np.linspace(.00143,.00261,13),7)
  g.oval(red,at(.0,.125),[.0031,.0064,.00181])
 elif pose=='club' and getattr(M,'expedition',False):
  from garrison import insignia as badge
  badge(g,circ,[old,gold,light,gem,hide,lining],name)
  for d in (-1.,1.):
   path=[at(d*(.005+.012*v),.115+.021*v)for v in np.linspace(.0,1.,14)]
   g.wire(ivory if name!='VanaraWarrior' else red,path,np.linspace(.0018,.0031,14),8)
  g.oval(red if name!='VanaraWarrior' else ivory,at(.0,.124),[.0036,.0062,.0019])
 elif name in ('Mainda','Dvivida') and getattr(M,'expedition',False):
  from ashvin import diadem
  diadem(g,circ,[old,gold,light,gem,hide,lining],name=='Mainda')
  for side in (-1.,1.):
   points=[at(side*(.004+.009*v),.115+.021*v)for v in np.linspace(.0,1.,11)]
   g.wire(red if crest=='sun' else ivory,points,np.linspace(.00142,.00231,11),8)
  g.oval(ivory if crest=='sun' else red,at(.0,.12),[.0028,.0047,.00179])
 elif crest in ['sun','moon','north','fire','horn']:
  for j in range(-11,12):
   t=.237*j
   g.oval(gold,circ(t,.511,.009),[.009,.013,.007],10,6)
   g.oval(gem if j%3==0 else light,circ(t,.521,.015),.0045,8,5)
   h=(1.+.289*cos(2*t)) if crest!='fire' else 1.41+.57*cos(t)
   if crest=='moon':h=.46+.5*abs(sin(2.*t))
   if crest=='horn':h=.32+1.21*sin(t)**4
   if name=='Nila' and getattr(M,'expedition',False) and j%2==0:
    p0=circ(t,1.02,.003)
    p1=circ(t,1.+h*.885,.003)
    leaf(g,gem if j%4 else gold,p0,p1,.0086,.005,[sin(t),.0,cos(t)])
    g.wire(light,[p0,p0*.518+p1*.482+[.0012*sin(t),.003,.0012*cos(t)],p1],.00073,5)
   for s in (-1,1):
    arc(g,gold if s>0 else light,[circ(t+s*.111*sin(v*pi),1.+h*v,.001-.006*v)for v in np.linspace(0,1,7)],[.0036,.0033,.0011],6,10)
   g.oval(light,circ(t,1.+h,-.007),.0031,7,5)
  signet(g,mats,circ(0,.48,.013),.023,10)
  for side in [-1.,1.]:
   delta=.008 if crest=='north' else .004
   if getattr(M,'expedition',False):
    points=[at(side*(delta+.011*v),.112+.022*v)for v in np.linspace(.0,1.,11)]
    g.wire(ivory if crest not in ('sun','fire') else red,points,np.linspace(.00147,.00238,11),8)
   else:g.wire(ivory if crest not in ['sun','fire'] else red,[at(side*(delta+.012*v),.107+.033*v)for v in np.linspace(0.,1.,11)],.00192,7)
 elif crest=='scribe' and getattr(M,'expedition',False):
  from causeway import compass
  compass(g,circ,mats)
  g.oval(red,at(0.,.115),[.004,.009,.003])
 elif crest in ['leaf','silver','scribe']:
  for j in range(-11,12):
   t=.21*j
   g.oval(seed,circ(t,.4,.008),.0078,9,6)
   g.oval(light,circ(t+.105,.4,.008),.005,8,6)
  if name=='Sushena':
   stone=[M.material('Veined jade',tint(h),.123,.258)for h in ('50a378','116946')]
  for j in range(7):
   t=(j-3)*.319
   x=circ(0,.49,.016)
   if name=='Sushena':
    jade=stone[j%2]
    tip=x+[.047*sin(t),.041*cos(t),-.008]
    leaf(g,gold,x,tip,.0089,.003,[0.,0.,1.])
    leaf(g,jade,x+[0.,0.,.0011],tip+[0.,0.,.0011],.0061,.003,[0.,0.,1.])
    g.wire(light,[x+(tip-x)*u+[0.,.003*sin(pi*u),.0018]for u in np.linspace(.0,.872,11)],.00072,5)
   else:leaf(g,gem if j%2 else gold,x,x+[.047*sin(t),.042*cos(t),-.013],.007,.003,[0.,0.,1.])
  signet(g,mats,circ(0,.37,.016),.0135,8)
  g.oval(red,at(0.,.115),[.004,.009,.003])
 else:
  # The ends of the rough-dyed head scarf fall to the nape.
  for s in (-1.,1.):
   for k in range(3):
    points=[circ(-1.3,.17+k*.194,.004),[-.115,.038,-.011],[-.126,-.019,-.047],
            [-.1+s*.012,-.106,-.117],[-.164+s*.028,-.142-k*.009,-.191]]
    arc(g,silk if k<2 else edge,points,[.009,.015,.009,.001],7,22)
  for j in (-1,1):g.wire(ivory,[at(x,.115+j*.003)for x in np.linspace(-.011,.011,8)],.0018,6)
 g.finish(F,'Search party circlet')

def dress(M,r,Q):
 from vesture import skin as rig_skin
 from plume import tuft
 name=r['name']
 base,power,style,dye,skin,crest,cloth,pose,mood,shape=ROLES[name]
 old,gold,light,gem,hide,lining=mats=colours(M,r['gem'],r['skirt'])
 ivory=M.metal[9];seed=M.metal[-1]
 if name=='Nala' and getattr(M,'expedition',False):
  gem=M.material('Survey enamel',tint('14594f'),.167,.231)
  mats=[old,gold,light,gem,hide,lining]
 if name!='Jambavan':tuft(M,name)
 g=Metalwork(M)
 silk=M.material('Party mantle',tint(r['skirt']),.024,.66,fit/'silk-leaf.webp')
 belt=M.material('Forge | strap',tint('5d2c1b' if cloth=='hide' else '421a13'),.03,.663)
 dark=M.material('Forge | iron',tint('493b38'),.714,.375)
 if cloth=='hide':silk=belt
 if crest in ['north','silver','moon'] and name!='VanaraWarrior':
  light=M.material('Forge | nickel',tint('e0e0de'),.82,.23)
  gold=M.material('Forge | nickel',tint('bebfc5'),.76,.33)
  if name=='Dvivida' and getattr(M,'expedition',False):
   gem=M.material('Moonstone',tint('8bcade'),.26,.157)
   mats=[old,gold,light,gem,hide,lining]
  if name=='Shatabali' and getattr(M,'expedition',False):
   gem=M.material('Polar sapphire',tint('274b68'),.167,.212)
   mats=[old,gold,light,gem,hide,lining]
  if name=='Rabhasa' and getattr(M,'expedition',False):
   gem=M.material('Wave enamel',tint('124657'),.37,.218)
   mats=[old,gold,light,gem,hide,lining]
 def band(t,h,pad=0.):
  if name=='Jambavan':
   f=.5*(1.+h)
   width=.221-.024*f+.006*f*f
   radius=.148+.019*f*ramp(cos(t),-.4,.61)
   return [(width+pad)*sin(t),.042+.037*h-.011*cos(t),.032+.019*f+(radius+pad)*cos(t)]
  if getattr(M,'expedition',False):
   f=.5*(1.+h)
   width=.218-.035*f
   radius=.145-.018*f+.007*f*ramp(cos(t),-.3,.7)
   # Carry the top seam over the glutes at each side of the tail base.
   radius+=.021*f*f*ramp(-cos(t),.12,.89)
   # Add clearance for the folded braid where the sash tucks inside.
   radius+=.014*f*ramp(-cos(t),.52,.8)*ramp((-1 if r['var']%2 else 1)*sin(t),.0,.28)
   return [(width+pad)*sin(t),.042+.036*h-.011*cos(t),.031+.013*f+(radius+pad)*cos(t)]
  return [(.201-.019*h+pad)*sin(t),.053+.039*h-.016*cos(t),.016+(.18-.055*ramp(-cos(t),.0,.85)+pad)*cos(t)]
 for h in np.linspace(-1.,1.,9):
  g.wire(belt if cloth=='hide' else silk,[band(t,h) for t in np.linspace(0,2*pi,61)],.008,7)
 for h in [-1.,-.78,.78,1.]:
  g.wire(old if abs(h)==1 else gold,[band(t,h,.007) for t in np.linspace(0,2*pi,68)],.004,7)
 for t in np.linspace(-2.3,2.3,27):
  g.oval(gold if cloth!='band' else seed,band(t,.0,.011),[.008,.012,.008],9,6)
  if name=='Nala' and getattr(M,'expedition',False):
   g.oval(gem,band(t,.0,.017),.00532,10,7)
  if cloth=='hide':
   g.wire(old,[band(t+u*.16,.64*sin(pi*u),.009)for u in np.linspace(0,1,11)],.0031,6)
   g.wire(old,[band(t+u*.16,-.64*sin(pi*u),.009)for u in np.linspace(0,1,11)],.0031,6)
 def fall(u,v):
  offset=.088 if cloth=='band' else -.038 if cloth=='hide' else 0.
  # Let the leather point hang clear of the forward thigh on the long step.
  if pose in ('club','call','rise'):offset=-.007
  length=.306 if cloth=='band' else .264 if cloth=='hide' else .428
  return [offset*v+u*(.089-.052*v),.015-v*(length+.047*cos(u*pi/2)),.204-.011*v-.019*v*v+.013*(1.-v)*cos(3.9*pi*u)]
 open_sheet(g,silk,[[fall(u,v)for u in np.linspace(-1.,1.,32)]for v in np.linspace(0.,1.,23)])
 for s in (-1.,1.):
  for k in (.861,1.):
   g.wire(gold if k==1 else old,[fall(s*k,v)for v in np.linspace(.0,1.,28)],.0034 if k==1 else .0025)
  if pose in ('club','call','rise') and s<0.:continue
  for k in ((.897,1.) if pose in ('club','call','rise') else (.897,.961)):
   g.wire(gold,[fall(u,k) for u in np.linspace(-1.,1.,31)],.003)
 if name=='Jambavan':
  jade=M.material('Green onyx',tint('086054'),.26,.261)
  signet(g,[old,gold,light,jade,hide,lining],[.0,.029,.223],.044,14)
 else:signet(g,mats,[0.,.036,.218],.046 if cloth!='band' else .034,10)
 index=g.finish(M.attach('pelvis'),'Woven girdle')
 if silk!=belt:
  # First nine wire strips follow the belt. The open-sheet panel is last.
  for prim in M.j['meshes'][M.j['nodes'][index]['mesh']]['primitives']:
   if prim['material']!=silk:continue
   xy=[]
   for n,(vertices,_,_) in enumerate(g.geometry[silk]):
    if n<9:
     u,v=np.meshgrid(np.linspace(.0,5.,61),(n+np.arange(7)/7.)/9.,indexing='ij')
    else:
     v,u=np.meshgrid(np.linspace(.0,2.,23),np.linspace(.0,1.,32),indexing='ij')
    assert v.size==len(vertices)
    xy.append(np.column_stack([u.ravel(),v.ravel()]))
   prim['attributes']['TEXCOORD_0']=M.put(np.vstack(xy))
 if name=='Jambavan':
  from riksha_paws import bindings
  bindings(M,mats,seed)
  return
 if getattr(M,'expedition',False):
  from search_silk import costume
  costume(M,r,cloth,mats)
  return
 from Principals.torque import Contact
 contact=Contact(M,(Q[:,1]>.987)&(Q[:,1]<1.58)&(abs(Q[:,0])<.23))
 # Left or right shoulder wrap. A cut leather strap over each shoulder for the heavy guards.
 for side in ([1,-1] if cloth=='hide' else [1] if r['var']%2 else [-1]):
  g=Metalwork(M)
  points=np.array([[.19,1.117,-.038],[.128,1.241,-.134],[.05,1.379,-.157],[-.078,1.498,-.133],[-.126,1.568,-.061],[-.129,1.579,.002],
    [-.131,1.544,.071],[-.114,1.502,.129],[-.077,1.45,.195],[-.041,1.402,.209],[0.,1.347,.207],
    [.067,1.267,.198],[.128,1.187,.165],[.176,1.128,.134],[.198,1.076,.049],[.19,1.109,-.057]])
  points[:,0]*=-side
  # Follow the shallower torso of scouts and the narrower chest at the waist.
  points[:,2]*=1.-.161*(1.-power)
  points[7:14,2]-=(1.-power)*.013
  points[7:14,2]+=.017 if cloth=='hide' and side<0 else .005
  for idx,target in enumerate(points):
   x,y,z=target
   if idx in [4,5]:
    near=(abs(Q[:,0]-x)<.013)&(abs(Q[:,2]-z)<.018)
    target[1]=Q[near,1].max(initial=1.531)+.009
   elif 6<=idx<=13:
    near=(abs(Q[:,0]-x)<.016)&(abs(Q[:,1]-y)<.014)
    u,v,w=Q[near].T
    depth=(w-.26*np.hypot(x-u,y-v)).max(initial=.021)
    pad=.026 if cloth=='hide' and side<0 else .014
    target[2]=max(target[2]-.008,depth+pad)
  points[12:,0]*=1.015
  points[10:14,2]+=[.004,.008,.014,.002]
  points[13,1]-=.056
  points[13,2]+=.026
  points[14,1]-=.068
  points[12:,0]*=.86
  points[12,2]-=.009
  points[13,2]-=.021
  points[14,2]-=.011
  points[14,0]*=.889
  points[15,0]*=.853
  t=np.linspace(.0,1.,91)
  track=sample(points,t)
  a=norm(np.gradient(track,axis=0))
  n=norm(np.cross(a,[-1.,0.,0.]))
  width=norm(np.cross(n,a))
  w=dict(robe=.051,band=.033,silk=.049,hide=.029)[cloth]
  # Measure each row across the shoulders and down the abdomen. Relax only
  # the normal offset so a tangential slide cannot fold the weave over itself.
  guide=np.linspace(-1.,1.,11)
  sheet=track[:,None,:]+width[:,None,:]*guide[None,:,None]*w
  _,_,near,unit=contact.fit(sheet.reshape(-1,3),.00351,True)
  near=near.reshape(sheet.shape);unit=unit.reshape(sheet.shape)
  pad=.0158 if cloth!='hide' else .0096
  if cloth=='hide' and side<0:pad=pad+.0144*bell(t-.665,.089)[:,None]
  gap=np.sum((sheet-near)*unit,axis=2)
  field=unit*np.clip(pad-gap,-.051,.028)[:,:,None]
  bottom=(1.-ramp(sheet[:,:,1],1.027,1.163))[:,:,None]
  field*=1.-.52*bottom
  for _ in range(8):
   field[1:-1]=.54*field[1:-1]+.23*(field[2:]+field[:-2])
   field[:,1:-1]=.54*field[:,1:-1]+.23*(field[:,2:]+field[:,:-2])
  def point(i,h):
   off=.0062*sin(9.*h+t[i]*4.1)+.00181*sin(14.*h+t[i]*17.1) if cloth!='hide' else -.003*h*h
   xyz=track[i]+width[i]*h*w+n[i]*off+[.0,.005*abs(h)*(1.-ramp(abs(t[i]-.32),.0,.115)),.0]
   xyz[2]-=h*side*.013*bell(t[i]-.816,.083)
   u=(h+1.)*5
   k=min(9,int(u))
   q=xyz+field[i,k]*(1.-u+k)+field[i,k+1]*(u-k)
   # Tuck the last centimetres under the waist wrap.
   q[[0,2]]*=1.-.142*(1.-ramp(q[1],1.042,1.095))
   return q
  fabric=np.array([[point(i,h)for h in np.linspace(-1,1,26)]for i in range(91)])
  open_sheet(g,silk,fabric)
  for h in [-1.,-.81,.81,1.]:
   g.wire(gold if abs(h)==1. else old,[point(i,h) for i in range(91)],.0028 if abs(h)==1 else .0019,7)
  for i in range(41,76,3):
   signet_pos=point(i,0.)
   g.oval(light if i%2 else gem,signet_pos,.0053,9,5)
  if cloth!='band':signet(g,mats,point(47,0.)+[.0,.0,.008],w*.757,10)
  start=len(M.j['meshes'][0]['primitives'])
  rig_skin(M,g,'Shoulder wrap',lambda q,b:contact.fit(q,.00548,False)[:2])
  if cloth!='hide':
   for pr in M.j['meshes'][0]['primitives'][start:]:
    if pr['material']==silk:pr['attributes']['TEXCOORD_0']=M.put(np.array([[u,v]for v in t for u in np.linspace(0,1,26)]))
 for side,d in [('l',1),('r',-1)]:
  for upper in [False,True]:
   if upper and cloth=='band':continue
   if upper and cloth=='robe' and side=='r':continue
   g=Metalwork(M)
   length=(.036 if cloth=='hide' else .024) if upper else (.043 if cloth=='hide' else .03)
   center=.146 if upper else .131
   from kushti import armband
   rim=armband(Q,d,upper,center,length)
   def ring(t,h,pad=0.):
    return rim(t,h,pad-(.0061 if upper else .00227))
   for h in np.linspace(-1,1,13):g.wire(belt if cloth=='hide' else old if cloth!='robe' else seed,[ring(t,h) for t in np.linspace(.0,pi*2,39)],.0057,6)
   for h in [-.98,-.767,.767,.98]:
    g.wire(gold if abs(h)>.88 else light,[ring(t,h,.005) for t in np.linspace(.0,pi*2,41)],.0047 if abs(h)>.88 else .0021,6)
   for t in np.linspace(0,pi*2,14,endpoint=False):
    g.oval(light if cloth=='hide' else gem,ring(t,.0,.005),.0059,8,5)
    g.wire(gold,[ring(t-.22,-.661,.006),ring(t,.661,.006),ring(t+.22,-.661,.006)],.0023,6)
   if upper and cloth=='hide':signet(g,mats,ring(pi*.5,.0,.007),.029,9)
   g.finish(M.attach(('upperarm_' if upper else 'lowerarm_')+side),'Guard band')
  g=Metalwork(M)
  for j in range(3):g.wire(old if j==1 else gold,[[.052*sin(t),-.315-.011*j,-.032+.054*cos(t)] for t in np.linspace(0,pi*2,39)],.005,7)
  g.finish(M.attach('calf_'+side),'Ankle chain')

def formation(r):
 from kushti import folds
 name=r['name']
 base,power,style,dye,skin,crest,cloth,pose,mood,shape=ROLES[name]
 M=Model(actor/'hanuman.glb');M.idle('Watch')
 M.metal=palette(M)
 source=M.j['meshes'][0]['primitives']
 follower=tail(M,source[4])
 from search_party import profiles,prepare,proportion,finish
 if name in profiles:prepare(M,r,follower)
 body,Q=anatomy(M,power)
 if name in profiles:Q=proportion(M,body)
 wrap=folds(M,source[1])
 textile=M.j['materials'][wrap['material']]['pbrMetallicRoughness']
 textile.update(baseColorFactor=[*tint(r['skirt']),1.],roughnessFactor=.62,baseColorTexture=dict(index=M.texture(fit/'silk-leaf.webp')))
 from tailcoat import bristles
 M.j['meshes'][0]['primitives']=[body,wrap,follower,bristles(M,follower,2580)]
 M.j['materials'][follower['material']]['pbrMetallicRoughness']['baseColorFactor']=[*np.clip(np.array(tint(dye))*.53+[.316,.262,.222],0.,1.),1.]
 M.j['nodes'][M.nameid('Hanuman')]['name']=name
 M.j['meshes'][0]['name']=name
 visage(M,M.attach(),r)
 dress(M,r,Q)
 perform(M,dict(r,mood=mood),'RestRama',sample_count=65 if name in profiles else 17)
 tail_pose(M)
 if name in profiles:finish(M,r,body,wrap)
 return M

def tools(g,r,key):
 import math
 from wares import box
 M=g.model
 if key=='Stone':
  mats=[M.material('Quarry slab',tint(c),.0,.867) for c in ('76594a','977967','5a4e46')]
  # Unequal cleaved planes, quartz veins and chisel scars on the quarried blocks.
  def point(t,u):
   x=cos(t);z=sin(t)
   f=(1.-.36*abs(u)**4)
   x=math.copysign(abs(x)**.59,x)*f
   z=math.copysign(abs(z)**.77,z)*f
   rock=1.+.031*cos(7*t+3*u)+.044*sin(5*t-1.71*u)+.01*cos(18*t+9.13*u)
   return np.array([.203*x*rock,.142*u+.028*x+.012*sin(t*4.6)*f,.146*z*rock])
  grid=np.array([[point(t,h)for t in np.linspace(0,2*pi,41,endpoint=False)]for h in np.linspace(-1,1,21)])
  for k in (0,-1):grid[k,:,::2]*=.008
  g.grid(mats[0],grid,norm(np.cross(np.gradient(grid,axis=0),np.gradient(grid,axis=1))))
  for i in range(15):
   t=i*2.4;u=.67*sin(19*i)
   arc(g,mats[1+i%2],[point(t+v,u+.11*sin(v*9.8)+v*.391)for v in np.linspace(0,.651,9)],[.001,.0047,.00021],5,15)
 else:
  grey=M.material('Vellum',tint('e2ba7d'),0,.9)
  ink=M.material('Indigo charcoal',tint('1f2234'),0,.91)
  teak=M.material('Oiled teak',tint('5c3424'),.087,.62)
  bronze=M.material('Temple gold',tint('dc9d52'),.64,.34)
  box(g,teak,[0,0,0],[.357,.027,.24],.009)
  box(g,grey,[0,.014,0],[.342,.003,.221],.002)
  for sign in [-1,1]:
   u=.105*sign
   for y in [.019,.027,.035]:
    g.wire(grey,[[-.17,y,u],[.17,y,u]],.013,12)
   for x in [-.174,.174]:
    g.oval(bronze,[x,.028,u],[.006,.015,.015],10,7)
   for j in range(3):
    track=[[-.144+.288*v,.017,(.009+.022*j)*sign-.023*cos(v*1.7*pi)]for v in np.linspace(.0,1.,27)]
    g.wire(ink,track,.0012,5)
  for x in np.linspace(-.13,.13,9):
   delta=.023*cos((x+.144)*5.903*pi)
   g.wire(ink,[[x,.017,-.061-delta],[x,.017,.061-delta]],.0012,4)
   for s in (-1,1):g.oval(ink,[x,.017,.052*s-delta],[.004,.001,.004],6,4)
  g.wire(ink,[[-.116,.019,-.073],[.117,.019,.029]],.0041,8)
  g.wire(bronze,[[-.116,.019,-.073],[-.127,.019,-.078]],[.004,.0006],7)
