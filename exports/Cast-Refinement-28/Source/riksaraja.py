"""Jambavan. An elder bear with an ivory muzzle and a crescent of guard hairs."""
from vayu import *
from action import stance,euler,grip,mul,R_GRIP,rotate,blend
from armour import arc
from coif import Curl
from jewels import colours,signet
from locks import sample
from kushti import folds
from couture import open_sheet
from math import sqrt

def sculpt(M,F,r):
 old,gold,shine,gem,strap,inner=mats=colours(M,'b96918','292212')
 def material(name,colour,rough=.71):
  return M.material(name,tint(colour),.019,rough)
 black=material('Coal','0e0a0b',.5)
 lip=material('Lip','211012',.47)
 pelt=material('Sloth bear | mask','422b23')
 skin=material('Sloth bear | eyes','462823')
 silver=material('Sloth bear | silver','987957')
 muzzle=material('Sloth bear | ivory','c1aa8c')
 ear=material('Sloth bear | inner ear','271213')
 charcoal=material('Sloth bear | jet','201414')
 iris=material('Honey amber','5d3417',.204)
 wet=material('Gloss','110e0d',.13)
 ivory=material('Fang','eddbbe',.31)
 glint=material('Corneal glint','fffcf1',.076)
 g=Metalwork(M)
 # Each row records the height, half width, frontal and occipital depth.
 # Draw the rostrum into the skull, with a gradual break below the orbits.
 rows=np.array([[-71,4,46,29],[-65,51,100,-21],[-48,85,145,-62],[-22,109,187,-91],[-5,118,189,-104],[9,122,201,-109],
   [28,127,217,-117],[52,126,222,-123],[70,124,208,-121],[91,118,161,-119],
   [112,116,138,-117],[135,116,136,-111],[151,113,127,-99],[171,99,112,-82],[191,76,91,-59],[206,51,67,-32],[212,2,19,16]],float)
 curve=sample(rows,np.linspace(.0,1.,104))
 def point(t,y):
  rx,front,back=[np.interp(y,curve[:,0],curve[:,i]) for i in (1,2,3)]
  x=rx*np.sin(t)
  z=(front+back)*.5+(front-back)*.5*np.cos(t)
  forward=ramp(np.cos(t),-.12,.77)
  xsign=np.tanh(x/19.)
  u=np.abs(x)
  cheek=bell(y-52.,31.)*bell(u-87.,37.)
  stop=bell(y-89.,47.)*bell(u-48.,27.)
  brow=bell(y-122.+.25*(35.-u),14.)*bell(u-49.,32.)
  muzzle_plane=bell(y-42,52.)*ramp(u,12.,76.)
  socket=bell(y-101.+.095*(41.-u),14.2)*bell(u-49.,24.)
  chin=bell(y+15,24.)*bell(u-25,22.)
  gum=bell(y-9.-.007*u*u,4.6)*bell(u,51.)
  z+=forward*(9.*cheek+14.*brow-23.*stop-12.*socket-54.*muzzle_plane+7.*chin-14.*gum)
  return np.stack([x+xsign*cheek*6.,y,z],-1)*.001
 ts=np.linspace(-pi,pi,128,endpoint=False)
 ys=np.linspace(-71,212,109)
 shape=np.asarray([point(ts,np.full_like(ts,v))for v in ys])
 normals=norm(np.cross(np.gradient(shape,axis=1),np.gradient(shape,axis=0)))
 g.grid(pelt,shape,normals)
 def front(x,y):
  rx=np.interp(y,curve[:,0],curve[:,1]);t=np.arcsin(np.clip(x/rx,-.978,.978))
  return point(t,np.array(y))[2]*1000
 def pt(x,y,h=0.):
  return np.array([x,y,front(x,y)+h])*.001
 # A soft crescent shaped pad below each eye, a visible tear border and wet pupil.
 for s in (-1.,1.):
  c=pt(s*48.,101.,11.5)
  g.oval(charcoal,c,[.02,.013,.012],31,19)
  g.oval(wet,c+[.0,0,.006],[.017,.010,.012],27,17)
  g.oval(iris,c+[-s*.0028,-.0009,.015],[.0107,.0102,.0046],22,17)
  g.oval(wet,c+[-s*.002,.0002,.017],[.0072,.0079,.0043],23,16)
  g.oval(glint,c+[-s*.002-.003,.0037,.021],[.00179,.00144,.001],11,7)
  g.oval(glint,c+[-s*.002+.0026,.0033,.021],.00078,8,6)
  for sign in (-1,1):
   line=[c+[s*t*.018,.0041*t+sign*(1.-t*t)*.00891,(1.-t*t)*.014]for t in np.linspace(-1,1,27)]
   g.wire(charcoal,line,.0054 if sign==1 else .0037)
   g.wire(black,np.asarray(line)+[0.,-sign*.0025,.0022],.0019)
  # Low rounded ears with a recessed inner concha.
  c=np.array([s*.107,.168,-.022])
  g.oval(charcoal,c,[.048,.049,.028],24,16)
  g.oval(ear,c+[s*.004,.003,.017],[.036,.039,.017],20,14)
  g.wire(pelt,[c+[s*(.003+.039*cos(t)),.003+.041*sin(t),.018]for t in np.linspace(0,2*pi,39)],.0076)
 # Broad, textured rhinarium with an articulated lower lip.
 nose=np.array([.0,.061,.216])
 mat=material('Wet nose','251c1e',.569)
 rings=np.array([[.031,.002,.198,.011],[.035,.017,.213,.018],[.047,.032,.219,.022],[.057,.04,.219,.024],[.067,.041,.216,.022],[.076,.039,.212,.019],[.082,.026,.201,.017],[.085,.001,.196,.011]])
 grid=[]
 for y,rx,depth,rz in sample(rings,np.linspace(0,1,43)):
  t=np.linspace(-pi,pi,83,endpoint=False)
  x=rx*np.sin(t)
  z=depth+rz*np.cos(t)
  hole=bell((abs(x)-.026)/.007,1.27)*bell(y-.059+(abs(x)-.022)*.38,.0051)*ramp(np.cos(t),.0,.432)
  z+=.003*bell(y-.068,.011)*bell(abs(x)-.028,.006)-.011*hole
  z-=.0015*bell(x,.002)
  grid.append(np.stack([x,y+0*x,z],1))
 grid=np.array(grid)
 g.grid(mat,grid,norm(np.cross(np.gradient(grid,axis=1),np.gradient(grid,axis=0))))
 for s in (-1.,1.):
  g.oval(black,nose+[.025*s,-.004,.0149],[.009,.0057,.005],21,15)
  path=[pt(s*u,6.+.0031*u*u-.66*sin(u*.136),2.21)for u in np.linspace(0,67,23)]
  g.wire(black,path,.0023,7)
  g.wire(lip,np.array(path)+[0.,-.0029,-.00076],.00269)
  for j in range(12):
   x=26+9*(j%4);y=17+6*(j//4)+1.59*(j%2)
   g.oval(charcoal,pt(s*x,y,.2),.0015,7,4)
   arc(g,silver,[pt(s*x,y),pt(s*(x+22),y-2.,13.),pt(s*(x+56),y-13.,53.)],[.00058,.0003,.00005],4,8)
 g.wire(black,[pt(.0,y,2.)for y in np.linspace(8.,39.,19)],.00171)
 # A split beard, cheek fur, temple fur and soft grey brows.
 c=Curl(M,dict(var=613,grey=.41));rng=c.seed
 c.mats=[charcoal,pelt,silver,muzzle]
 for side in (-1.,1.):
  for j in range(224):
   u=j/223.;xx=(43+71*u+rng.uniform(-7.,8.))*side
   y=rng.uniform(2,56)+u*39
   z=front(xx,y)
   h=rng.uniform(17,72)+u*28
   tip=xx+side*(11+17*u)
   bend=rng.uniform(-9.,9.)
   path=[[xx,y,z-6],[xx+6*side,y-.19*h,z+2],[tip,y-.54*h,z+7+bend],[tip+side*bend,y-.82*h,z+1],[tip+side*(bend-5),y-h,z-rng.uniform(11.,26.)]]
   c.lock(path,[1.,2.8,2.4,1.74,.028],2,16,int(rng.choice([0,1,2,3],p=[.25,.33,.31,.11])),7)
  for j in range(46):
   u=j/45;t=1.19+u*1.73
   y=rng.uniform(72,163)
   p=point(t,np.array(y))*1000.;p[0]*=side
   h=156.+31*sin(t)+rng.uniform(-21.,22.)
   path=[p+[side*(9.*sin(v*pi)+26.*v)*sin(t),-v*h,(12.+35*v)*cos(t)-44*v*v]for v in np.linspace(0,1.,8)]
   c.lock(path,[7.,12.,15.,9.,3.,.07],2,21,int(rng.choice([0,1,2],p=[.41,.49,.1])),7)
  # A second shorter coat breaks the ragged edge below the ear and
  # softens the transition from the eye mask to the cheek whiskers.
  for j in range(533):
   x=side*rng.uniform(27.,111.)
   y=rng.uniform(15.,81.)+.133*(abs(x)-50.)
   if (abs(x)-47.)**2+(y-103.)**2<501.:continue
   dx=side*rng.uniform(1.,12.)
   l=rng.uniform(7.,36.)*(1.-.61*bell(abs(x)-29.,15.))
   path=[]
   for t in (0.,.326,.65,1.):
    xx=x+dx*t;yy=y-t*l
    path.append([xx,yy,front(xx,yy)-2.1+5.3*sin(t*2.39)+rng.uniform(-.78,.78)])
   c.lock(path,[.21,.53,.43,.013],0,7,int(rng.choice([0,1,2,3],p=[.18,.28,.41,.13])),4)
  for j in range(31):
   xx=(18+j*1.68)*side;y=116+8*sin(j*pi/36)+rng.uniform(-3.,3.)
   path=[pt(xx,y,-.9)*1000,pt(xx+side*9,y+3,6.)*1000,pt(xx+side*16,y+1,8.)*1000,pt(xx+side*31,y-6,12.)*1000]
   c.lock(path,[.86,2.9,1.1,.062],2,14,j%4,5)
  for j in range(71):
   x=j*.84*side;y=-14.-11.*sin(.47*j);z=front(x,y)
   h=37.+27.*abs(sin(.189*j))+rng.uniform(-12.,19.)
   c.lock([[x,y,z-6],[x+5*side,y-7,z+4],[x+11*side,y-h*.56,z-5],[x+8*side,y-h,z-31]],[2.1,4.27,3.54,1.88,.027],2,16,(j+1)%4,6)
  # Gold lobes tucked into the fur.
  g.wire(gold,[[side*(.131+.009*sin(t)),.034+.023*cos(t),.038+.021*sin(t)]for t in np.linspace(0,2*pi,34)],.0041)
  g.oval(gem,[side*.13,.057,.043],.009,10,8)
  g.oval(ivory,[side*.129,.007,.035],[.006,.011,.006])
 c.finish(F)
 # A low embossed band with a fire opal centre.
 def circ(t,k,d=0.):
  return np.array([(.134-.006*k+d)*sin(t),.151+.024*k-.014*abs(sin(t))-.012*(1.-cos(t)),.001+(.132-.007*k+d)*cos(t)])
 for row in np.linspace(.0,1.,7):
  g.wire(old,[circ(t,row)for t in np.linspace(0.,pi*2,81)],.004,6)
 for h in (.0,.139,.84,1.):
  g.wire(gold if h in (.0,1.) else shine,[circ(t,h,.003)for t in np.linspace(0,2*pi,81)],.00325,7)
 for i in range(-13,14):
  t=.233*i
  g.oval(shine,circ(t,.44,.006),.004,8,5)
  g.wire(gold,[circ(t+.11*cos(a),.5+.308*sin(a),.006) for a in np.linspace(0,2*pi,17)],.00197,6)
 signet(g,mats,circ(.0,.5,.009),.023,11)
 g.finish(F,'Crescent bear')

def bear(r):
 from searchers import dress
 M=Model(actor/'hanuman.glb')
 M.idle('Watch')
 M.metal=palette(M)
 source=M.j['meshes'][0]['primitives']
 skin,q=anatomy(M,.948)
 at=skin['attributes']
 q=M.arr(at['POSITION']).copy()
 u,y,z=q.T.copy()
 paw=ramp(abs(u),.65,.79)*ramp(y,1.27,1.361)
 q[:,1]+=.221*paw*(y-1.445)
 q[:,2]+=.243*paw*(z+.014)
 barrel=bell(y-1.216,.255)*bell(u,.263)*ramp(y,.949,1.03)
 q[:,2]+=.033*barrel*ramp(z,.03,.1)
 q[:,0]+=.023*barrel*np.tanh(u/.044)
 M.set(at['POSITION'],q)
 coat=M.material('Sloth bear | coat',tint('35271f'),.0,.74,actor/'vanara-fur.webp')
 skin['material']=coat
 breeches=folds(M,source[1])
 dye=M.j['materials'][breeches['material']]['pbrMetallicRoughness']
 dye.update(baseColorFactor=[*tint('18504a'),1.],roughnessFactor=.711)
 M.j['meshes'][0]['primitives']=[skin,breeches]
 M.j['meshes'][0]['name']='Jambavan'
 M.j['nodes'][M.nameid('Hanuman')]['name']='Jambavan'
 sculpt(M,M.attach(),r)
 from ursine import fleece
 fleece(M,skin)
 dress(M,r,q)
 winter(M,r,q)
 perform(M,dict(r,mood=-.037),'RestRama')
 return M

def winter(M,r,Q):
 from wares import circ
 from searchers import colours
 g=Metalwork(M);frame=M.attach('spine_03')
 old,gold,shine,gem,strap,inner=mats=colours(M,'d08a58','34211b')
 c=Curl(M,dict(var=721,grey=.2));rng=c.seed
 c.mats=[M.material('Sloth bear | '+label,tint(h),.02,.798) for label,h in zip(['black','brown','silver','blaze'],['241819','442926','817067','b39874'])]
 g.oval(c.mats[0],[0,.199,-.031],[.139,.138,.135],34,24)
 # Three interleaving lengths with a centre break and sideward flow.
 for i in range(1330):
  a=i*2.39996+rng.uniform(-.095,.095)
  x=sin(a);z=cos(a)
  h=rng.uniform(79.,181.)
  span=rng.uniform(.58,1.04)
  slope=rng.uniform(.48,.91)
  length=rng.uniform(66.,145.)*(.73+.41*abs(z))
  flow=sin(a)*(.069+.13*abs(z))+rng.uniform(-.124,.071)
  lift=rng.uniform(9.,24.)
  p=[]
  for t in np.linspace(0.,1.,7):
   bend=a+flow*t+.041*sin(t*4.+i)
   run=(.39+.61*span*t)
   xx=sin(bend)*(row:=run*312.)
   zz=cos(bend)*(121.+91.*span*(1.-(1.-t)**1.57))-16.
   yy=h+53.-row*abs(x)*.12-length*t*(slope+t*.337)
   p.append([xx,yy+lift*sin(pi*t),zz+z*lift*sin(pi*t)])
  scale=rng.uniform(.55,1.22) if i<438 else rng.uniform(.067,.29)
  c.lock(p,np.array([2.1,6.2,6.87,4.3,2.33,.046])*scale,1 if i<438 else 0,14 if i<438 else 9,int(rng.choice([0,1,2],p=[.34,.53,.13])),6 if i<438 else 4)
 for s in (-1.,1.):
  for i in range(139):
   u=i/138
   x=s*(1+147*u)+rng.uniform(-4.,4.)
   y=24+95.*u+rng.uniform(-6.,9.)+5.*sin(18*u)
   z=232.-39.*u**2+rng.uniform(-4.,4.)
   c.lock([[x,y+22,z-19],[x,y+19,z+7],[x-13*s,y,z+9],[x-21*s,y-rng.uniform(26.,58.),z+4]],
     [1.7,3.76,3.1,.027],2,13,3 if i%4 else 2,6)
  path=sample(np.asarray([[s*145,141,197],[s*121,74,242],[s*71,1,263],[.0,-46,263]])*.001,np.linspace(.0,1.,31))
  g.wire(old,path,.0048)
  for j,pt in enumerate(path[::2]):g.oval(shine if j%3==1 else gold,pt,.0086,8,6)
 signet(g,mats,[0.,-.054,.264],.043,10)
 c.finish(frame)
 g.finish(frame,'Crescent and chain')
 claw=M.material('Old ivory',tint('be9977'),.09,.394)
 black=M.material('Sloth bear | paw',tint('291b1b'),.0,.66)
 sk=M.j['skins'][0]
 assign=sk['joints']
 for s,d in [('l',1),('r',-1)]:
  for finger in ['index','middle','pinky','ring','thumb']:
   id=finger+'_04_leaf_'+s
   if not any(v.get('name')==id for v in M.j['nodes']):continue
   g=Metalwork(M)
   arc(g,claw,[[.0,0.,0.],[.012*d,-.002,.0],[.019*d,-.007,.0],[.025*d,-.022,.0]],[.008,.006,.003,.0002],9,12)
   g.finish(M.attach(id),'Hook')
  g=Metalwork(M)
  g.oval(black,[.0,-.035,.05],[.081,.046,.132],32,21)
  for i in range(5):
   x=.028*(i-2);z=.157-.004*(i-2)**2
   g.oval(black,[x,-.043,z],[.024,.027,.04],16,9)
   arc(g,claw,[[x,-.036,z+.017],[x,-.036,z+.039],[x,-.05,z+.052],[x,-.06,z+.061]],[.011,.009,.006,.0001],7,10)
  g.finish(M.attach('foot_'+s),'Paw')
def counsel(rig,t):
 from kushti import hilt,tighten
 a=t*pi/2.6
 lift=.5-.5*cos(a)
 stance(rig,'Ravana',t)
 rig.worldturn('spine_03',euler(4.1,8.-16.*lift,.97))
 rig.orient('Head',mul(euler(4.-6.*lift,12.-24*lift,-1.64*cos(a)),rig.rest['Head'][1]))
 q=mul(euler(6.,-31.,2.),R_GRIP)
 palm=[-.463,1.225,.203]
 rig.arm('r',palm-rotate(q,hilt(rig.M)),[-.582,1.093,-.007])
 rig.orient('hand_r',mul(q,rig.rest['hand_r'][1]))
 tighten(rig)
 rig.arm('l',[.401-.196*lift,1.022+.182*lift,.208+.169*lift],[.531,1.037,-.078])
 q=blend(euler(-9.,18.,-67.),mul(euler(.0,-18.,141.),euler(93.,0.,0.)),lift)
 rig.orient('hand_l',mul(q,rig.rest['hand_l'][1]))
 grip(rig,'l',.487-.316*lift)
