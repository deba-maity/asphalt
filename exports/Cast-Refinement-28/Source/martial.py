"""Rest poses and animated gestures around the weapon's grip, in metres."""
from action import *
from armour import KIT,arc
from couture import open_sheet
from jewels import colours,signet
from gada import turn,rim
def gear(M,r,k):
 name=r['name']
 if k not in ('Archer','Hunter','Sling','Banner'):return
 old,gold,light,stone,strap,border=mats=colours(M,r['gem'],r['skirt'])
 iron=M.material('Forge | steel edge',tint('a0abba'),.713,.291)
 red=M.material('Forge | silk',tint(r['sash']),.172,.518)
 dark=M.material('Forge | iron',tint('30313c'),.75,.391)
 horn=M.material('Forge | bone',tint('c6a583'),.174,.524)
 timber=M.material('Forge | strap',tint('602817'),.017,.59)
 g=Metalwork(M)
 if name=='Prince':
  from fletcher import case
  case(M,r,mats,red,timber,horn)
 if k in ['Archer','Hunter']:
  left=M.node('Spare arrow',None,M.attach('hand_l'),translation=[.076,-.024,-.005],rotation=inverse(L_GRIP).tolist(),extras={'reviewProp':True})
  turn(g,timber,[(-.379,.0054),(.43,.0052)],13)
  turn(g,old,[(.402,.0063),(.421,.0071),(.434,.0091),(.447,.005)],15)
  for y in [-.371,-.353,-.224,-.216,.413,.426]:
   rim(g,gold,y,.006,.00184,15)
  for i in range(3):
   t=i*2*pi/3
   def vane(u,v):
    w=.004+v*.022*sin(pi*(.081+.919*u))**.63
    return [w*sin(t+u*.241),-.351+.114*u+.013*v,w*cos(t+u*.241)]
   open_sheet(g,red if i==2 else light,[[vane(u,v)for v in [0,.5,1]]for u in np.linspace(0,1,15)])
   for u in np.linspace(.041,.91,12):
    g.wire(old,[vane(u,0),vane(u+.07,.98)],.00052,5)
  for s in (-1,1):
   def blade(u,v):
    width=.019*sin(pi*(.113+.884*v))**.81
    return [u*width,.429+.096*v-.011*abs(u)*sin(v*pi),s*(.00021+.007*(1-abs(u))*(1-v**1.72))]
   for lo,hi,mat in [(-1,-.62,iron),(-.62,.62,dark),(.62,1.,iron)]:
    open_sheet(g,mat,[[blade(x,v)for x in np.linspace(lo,hi,9)] for v in np.linspace(0.,1.,19)])
   g.wire(gold,[blade(0.,v)for v in np.linspace(.0,.83,17)],.00105,5)
  g.finish(left,'Plumed arrow')
 grip_point=[-.076,-.024,-.005]
 if getattr(M,'fighter',False):grip_point=M.shaft_offset.tolist()
 if name in ('Indrajit','Atikaya','Jambumali'):
  from Principals.mudra import hands,hilt
  skin=next(pr for pr in M.j['meshes'][0]['primitives'] if M.j['materials'][pr['material']]['name']=='Skin')
  hands(M,skin,.106)
  grip_point=hilt(M).tolist()
 h=M.node('Handpiece '+k,None,M.attach('hand_r'),translation=grip_point,rotation=inverse(R_GRIP).tolist(),extras={'reviewProp':True})
 g=Metalwork(M)
 if k=='Sling':
  for s in (-1,1):
   for j in range(2):
    t=np.linspace(0,1,64)
    d=.063*s*t+.003*np.cos(j*pi+99*t)
    g.wire(timber if j else old,np.column_stack([d,-.391*t,.034*np.sin(pi*t)+.003*np.sin(j*pi+99*t)]),.0033)
   arc(g,strap,[[0,.0,.0],[.019*s,.073,.009],[0,.106,.016]],[.004,.004,.0034])
  def pocket(u,v):
   return [u*.073,-.401-.036*cos(pi*.5*u)+.015*v*v,.039*v*(1.-u**2)]
  open_sheet(g,strap,[[pocket(u,v)for u in np.linspace(-1,1,16)]for v in np.linspace(-1,1,9)])
  for v in [-1,1]:g.wire(old,[pocket(u,v)for u in np.linspace(-1,1,18)],.0021)
  g.oval(horn,[0,-.394,.0],[.052,.041,.04],21,14)
  turn(g,timber,[(-.077,.018),(.077,.018)],22)
  g.wire(strap,[[.018*cos(t),-.073+.146*t/(19*pi),.018*sin(t)]for t in np.linspace(0,19*pi,241)],.00141,7)
 elif k=='Banner':
  turn(g,timber,[(-1.108,.017),(.882,.018)],20)
  from ashrama import SHOE
  g.oval(old,[0.,-1.108,0.],SHOE,24,14)
  turn(g,strap,[(-.095,.0181),(.095,.0181)],24)
  g.wire(old,[[.0181*cos(t),-.092+.184*t/(22*pi),.0181*sin(t)]for t in np.linspace(0,22*pi,241)],.00134,6)
  turn(g,old,[(.77,.02),(.792,.05),(.831,.037),(.861,.041),(.99,.001)],24)
  for y in [-1.096,-1.074,-.13,-.111,.103,.126,.351,.73,.793,.856]:rim(g,gold,y,.023,.004)
  # A linen sleeve runs all the way down the stave. Keep both cloth
  # corners in the seam and carry the gold thread along the actual fold.
  turn(g,red,[(.349,.0198),(.357,.021),(.748,.021),(.757,.0198)],24)
  for j in range(7):
   rim(g,old,.372+j*.06,.021,.0024,22)
  def flag(u,v):
   cut={'Herald':-.087,'Footman03':.061,'Yajnashatru':.32,
        'Hemamali':.149,'BannerBearer':.239}.get(name,.22)
   edge=1.-cut*(1.-(2.*v-1.)**2)
   ripple=.564 if name=='Yajnashatru' else .795 if name=='Hemamali' else 1.
   billow=ripple*(.114*sin(8.*u-1.16*v)*u+.053*sin(13.*u+v)*min(1.,3.*u))
   return np.array([-.014-.654*u*edge,.743-.382*v-(.157+.032*v)*u**1.7,billow])
  open_sheet(g,red,[[flag(u,v)for u in np.linspace(.0,1.,62)]for v in np.linspace(0,1,47)])
  for v in [.0,.041,.076,.923,.966,1.]:
   g.wire(gold if v in [.0,1.] else old,[flag(u,v)for u in np.linspace(0,1,67)],.0036)
  for u in (.061,.131,.931,1.):
   g.wire(old,[flag(u,v)for v in np.linspace(0,1,39)],.0047)
  petals={'BannerBearer':10,'Herald':6,'Footman03':12,'Yajnashatru':5,'Hemamali':16}.get(name,14)
  for t in np.arange(petals)*(2.*pi/petals):
   for side in (-1.,1.):
    line=[]
    for v in np.linspace(0.,1.,18):
     a=t+side*(1.94/petals)*sin(v*pi)
     x=.381+v*.619
     line.append(flag(.498+.221*sin(a)*x,.5+.298*cos(a)*x))
    for s in [-1,1]:g.wire(gold if side==1 else old,[q+[0.,0.,s*.0024]for q in line],.00341,6)
  for s in [-1.,1.]:
   for a in [.08,.113,.157]:
    g.wire(gold,[flag(.498+a*sin(t),.5+a*1.333*cos(t))+[0,0,s*.0048]for t in np.linspace(0,2*pi,41)],.0024,6)
   for j in range(petals):
    t=j*2*pi/petals
    g.oval(light,flag(.498+.24*sin(t),.5+.341*cos(t))+[0,0,s*.0043],.007)
  g.wire(gold,[flag(.498+.081*sin(t),.5+.119*cos(t))for t in np.linspace(0,pi*2,31)],.009)
  for j in range(2):
   p=flag(1,j)
   arc(g,gold,[p,p+[-.007,-.028,0],p+[.0,-.06,.005]],[.006,.003,.006])
   g.oval(gold,p+[0,-.067,.005],.012)
   for q in range(7):
    arc(g,red,[p+[0,-.076,.005],p+[-.018,-.114,.016],p+[-.016+.005*q,-.158,.024]],[.005,.005,.001])
 else:
  # The strung limbs curve away from the hand in two planes. Metal nocks and fine sinew bindings.
  sacred=name in ('Indrajit','Atikaya','MarichaHost')
  ylen=.934 if sacred else .859
  def curve(u):
   z=-(.267*u**1.48-.126*u**6)
   return np.array([-.043*u**3,ylen*u,z])
  for s in (-1,1):
   def limb(u):
    p=curve(u);p[1]*=s
    return p
   u=np.linspace(.078,1.,76)
   w=.018-.011*u**1.45+.003*np.sin(pi*u*3)
   for x in (-1.,1.):
    g.wire(dark if sacred else timber,[limb(t)+[.006*x,0,0]for t in u],w,13)
    g.wire(gold,[limb(t)+[.009*x,0,a*.93]for t,a in zip(u,w)],.0021,7)
    g.wire(old,[limb(t)+[x*(.005+a),0,.0]for t,a in zip(u,w)],.00225)
   for t in [.114,.137,.257,.276,.312,.521,.547,.839,.934,.952,.966]:
    a=np.interp(t,u,w)
    g.wire(old if t<.933 else gold,[limb(t)+[(a+.008)*sin(z),0,(a+.003)*cos(z)]for z in np.linspace(0,2*pi,21)],.0032)
   for j in range(5 if sacred else 2):
    p=limb(.135+.06*j)
    arc(g,old,[p,p+[-.027,.036*s,.004],p+[-.036,.065*s,.0],p+[-.021,.109*s,-.04]],[.009,.011,.006,.00013])
    g.oval(stone,p+[0,.008,.021],.006,9,5)
   p=limb(1)
   arc(g,old,[limb(.88),limb(.976),p,p+[-.004,.045*s,.04]],[.012,.014,.009,.00006],12)
   g.oval(gold,p,[.011,.018,.016])
  g.wire(light,[curve(1)*[1,-1,1],curve(1)],.0014)
  turn(g,strap,[(-.133,.019),(-.1,.017),(.101,.017),(.133,.019)],18)
  for t in np.linspace(-.123,.123,21):rim(g,old if abs(t)>.1 else timber,t,.0173,.00162,15)
 g.finish(h,k+' trimmings')
def fight(rig,r,k,t):
 name=r['name']
 a=t*pi/2.6
 phase=.5-.5*cos(a)
 variety=r['var']%5
 if k in ('Hunter','Archer'):
  q=euler(13.+7*sin(a),-42+9*phase,14+4.*sin(a))
  right=[-.357-.06*phase,1.11+.046*phase,.37+.014*sin(a)]
  lh=euler(2.+11*phase+1.75*variety,-8.+3.4*variety,46.+22*phase+variety*3.1)
  cuff=mul(lh,L_GRIP)
  pos=np.array([.271-.075*phase,1.103+.193*phase,.396])
  # Apply twist about the shaft, leaving the arrow pointing forwards.
  for it in range(3):
   rig.arm('l',pos-rotate(cuff,[.076,-.024,-.005]),[.62,1.12,-.046])
   fore=rig.global_pose('hand_l')[0]-rig.global_pose('lowerarm_l')[0]
   shaft=rotate(lh,[0.,1.,0.])
   axis=norm(rotate(cuff,[1.,0.,0.]))
   axis=norm(axis-shaft*np.dot(axis,shaft))
   aim=norm(fore-shaft*np.dot(fore,shaft))
   angle=np.arctan2(np.dot(np.cross(axis,aim),shaft),np.dot(axis,aim))
   cuff=mul(mul(lh,euler(0,np.degrees(.69*angle),0)),mul(inverse(lh),cuff))
  rig.arm('l',pos-rotate(cuff,[.076,-.024,-.005]),[.62,1.12,-.046])
  rig.orient('hand_l',mul(cuff,rig.rest['hand_l'][1]))
  grip(rig,'l',.986)
 elif k in ('Mace','Colossus','Thunder'):
  giant=name=='Kumbhakarna'
  q=euler(6.+7.*sin(a),-23.,15.9-9.9*phase)
  right=[-.411 if giant else -.373,1.102+.066*phase,.341]
  if name in ('Kumbhakarna','Viradha','Devantaka','Mahodara'):
   rig.arm('l',[.454,1.014+.023*sin(a),.158],[.627,1.112,.022])
   grip(rig,'l',.88+.093*phase)
 elif k in ('Sword','General','Shield'):
  q=euler(18.+4.*variety-14.*phase,-13+19*phase,31.-19.*phase+variety*1.8)
  right=[-.395,1.083+.12*phase,.347]
 elif k=='Sling':
  q=euler(1.34,25.,-11.+sin(a)*7.81)
  right=[-.428,1.195+.10*phase,.382]
 elif k in ('Lance','Spear','Sky','Trident','Banner','Axe','Sea','Mountain','Fire'):
  q=euler(-4.+variety*2.+2.33*sin(a),-30.+9*variety,.1+2.65*variety+1.61*cos(a))
  right=[-.397-variety*.015,1.193+.022*sin(a),.30+.024*cos(a)]
 else:return
 cuff=mul(q,R_GRIP)
 rig.arm('r',np.array(right)-rotate(cuff,[-.076,-.024,-.005]),[-.62,1.021,.036])
 rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
 grip(rig,'r',.942)
 if k=='Archer' and hasattr(rig.M,'fist'):
  from Principals.mudra import tighten
  tighten(rig)
