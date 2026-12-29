"""Distinct facial studies on the mobile high-detail female portrait topology."""
from atelier import *
from anatomy import female,FEMALE
from Principals.face import expression,study
from math import sin,cos
def use(r):
 return r['name'] in FEMALE
# Face width, length, orbital width and height, glabella, nose length, chin width,
# upper-lip height, corner slope and signed lid tilt. Values are millimetre offsets.
LINES={
 'Tataka':(2.14,3.71,.66,-.39,2.3,2.9,.87,-.87,1.23,.54),
 'Lankini':(2.53,.066,.9,-.21,1.61,.76,2.62,.062,-1.43,1.9),
 'GroveGuard':(1.23,1.44,.51,-.75,-.37,.7,1.06,.63,-1.73,-.26),
 'Kaikeyi':(-1.2,1.6,.272,-.34,1.2,1.1,-.65,.3,.03,.45),
 'Kausalya':(2.1,.2,-.62,.18,.61,.4,1.4,.76,.3,-.63),
 'Sumitra':(.6,-2.,.61,-.11,-.67,-.73,-.3,1.17,.1,.6),
 'Manthara':(-1.6,3.6,-.8,-.76,2.6,2.8,-1.2,-.17,.28,-.87),
 'Ahalya':(.8,1.4,.7,-.42,.8,1.6,.6,.3,.1,.47),
 'Mandodari':(-.6,-.9,.38,-.22,-.38,-1.36,-1.3,.46,-.58,.81),
 'Ruma':(1.13,-1.46,.78,-.1,-.21,-1.22,1.38,1.31,.76,-.18),
 'Shurpanakha':(.15,.64,.71,-.67,1.37,.93,-1.27,.21,.93,1.47),
 'Shabari':(2.65,.01,.56,-1.21,.75,-1.28,1.9,-.49,.74,-.88),
 'Anasuya':(-.84,1.34,-.84,-1.01,1.13,1.03,1.04,-.25,-.26,-.61),
 'Malini':(-1.,-1.3,.21,.19,.12,-.41,.37,.42,.47,.84),
 'Swayamprabha':(-1.21,1.08,.16,-.37,.47,1.72,.3,.18,-.09,.34),
 'TrijataLanka':(1.74,2.6,-.9,-.43,.8,1.4,.98,.56,-.72,-.47)}
# Personal offsets in millimetres. Lower jaw, cheek pad, brow head and tail,
# bridge, alar width, philtrum, half mouth width, vermilion, chin projection.
PLANES = {
 'Kaikeyi': (1.21,-.42,.06,-1.2,.85,.33,.55,-1.82,.41,1.04),
 'Kausalya': (.55,.83,.67,-1.56,-.42,.41,-.4,-2.95,.13,.34),
 'Sumitra': (2.11,1.52,.39,-1.91,-.77,-.31,-.45,-2.11,.45,.28),
 'Mandodari': (.58,-.19,-.41,.56,.66,.76,.41,-1.32,.68,.88),
 'Malini': (1.65,1.97,1.01,-1.19,-1.05,-.27,-.45,-1.61,.73,.37),
 'Manthara': (1.23,-.67,1.47,-2.13,1.33,.91,1.47,-1.06,-.32,.76),
 'Shurpanakha': (-.35,1.36,-1.25,.71,.74,-.36,.47,-2.43,.89,.23),
 'Ruma': (.62,1.72,.5,-1.05,-.22,-.89,-.33,-2.09,.86,.86),
 'Swayamprabha': (1.84,1.19,-.62,-.44,1.13,.59,.16,-1.29,.67,.38),
 'Ahalya': (.19,.84,1.03,-.62,.91,.28,.65,-1.94,.22,.76),
 'Shabari': (1.89,-.56,1.54,-2.08,-.38,1.29,1.59,-2.51,-.29,1.72),
 'Dipika': (2.17,1.28,.28,-1.19,.53,-.74,-.21,-1.48,.64,.59),
 'Mother': (.27,-1.03,.98,-1.97,.89,.84,1.62,-1.47,-.49,.65),
 'Mala': (1.27,1.93,.91,.24,-.86,.47,-.46,-1.56,.73,.25),
 'StallKeeper': (2.28,.31,.11,-1.77,.16,1.12,.44,-1.14,.18,.82),
 'Guest01': (1.03,.79,-.48,.85,.86,-.41,-.16,-1.63,.47,.1),
 'Guest04': (1.53,1.49,.51,-1.56,-.52,.46,-.71,-2.17,.28,.86),
 'Resident': (.65,.66,-.34,-.91,-.53,1.2,.68,-1.23,.13,1.05),
 'GarlandMaker': (1.81,.65,.44,-.91,.05,.73,.21,-2.5,.86,1.12),
 'Guest07': (.34,1.93,-.73,.54,-.57,-.33,-.26,-1.43,.69,.46),
 'Mourner': (1.74,-.39,1.22,-1.87,.69,.38,.46,-1.36,-.19,.97),
 'Potter': (1.25,1.54,.95,-2.18,.47,1.29,-.21,-1.45,.38,.36),
 'Dyer': (1.23,1.36,-.18,.43,.29,1.34,-.35,-1.57,.55,.78),
 'IslandDyer': (2.43,1.05,.77,-1.05,.72,-.17,-.16,-.95,.43,.28),
 'Anasuya': (1.35,.48,1.16,-1.64,-.22,.41,1.18,-2.06,.26,1.19),
 'Refugee': (-.35,.13,1.36,-1.61,.53,.27,.14,-1.74,.83,.76),
 'LankaMother': (1.74,1.53,1.03,-.94,.19,1.02,.15,-1.41,.55,.98),
 'TrijataLanka': (1.49,-.51,.88,-1.93,.65,1.06,1.46,-2.23,.24,1.37),
 'Tataka': (3.59,-1.94,-2.7,1.67,2.12,1.64,-.84,1.26,-.76,2.48),
 'Lankini': (2.25,-.12,-1.83,.43,1.34,.88,.12,-1.84,.57,1.61),
 'GroveGuard': (-.86,1.27,-1.19,-.39,-.83,.54,-.66,-2.11,.72,.85),
}


def study_for(r):
 name=r['name']
 shapes=LINES.get(name,np.random.default_rng(r['var']+3100).uniform(-1.,1.,10)*[1.8,2.3,.96,.51,1.4,1.8,1.55,1.3,.73,.84])
 width,long,span,lid,bridge,nose,chin,mouth,slope,tilt=shapes
 age=r['grey']
 def surface(p,role):
  source=study(p,role)
  x,y,z=p.T*1000.
  side=np.tanh(x/14.);u=abs(x)
  crop=np.clip((z-24.)/48.,0.,1.)*np.clip((y+11.)/13.,0.,1.)
  def field(i,j,a,b):return np.exp(-((u-i)/a)**2-((y-j)/b)**2)*crop
  head=field(30.,77.,81.,87.)
  cheek=field(49.,63.,25.,24.)
  jaw=field(42.,24.,31.,22.)
  socket=field(30.,95.,23.,15.)
  tip=field(5.,58.,15.,13.)
  lip=field(14.,34.,23.,10.)
  corner=field(24.,37.,11.,8.)
  lower=field(19.,9.,31.,16.)
  # Keep the forehead socket and earrings fixed while changing the eye line.
  bone=female(p,p,dict(r,face='court'))-p
  sx=side*(width*(.9*cheek+.68*jaw+.31*head)+.87*chin*lower+.092*span*(u-30.)*socket)
  sy=-long*(head*.44+jaw*.39+lower*.54)+.16*lid*(y-95.)*socket
  sy+=.091*tilt*(u-30.)*socket-.83*nose*tip+.171*mouth*(y-34.)*lip
  sy+=slope*corner+.36*mouth*lip
  dz=.79*bridge*field(4.,88.,13.,26.)+.39*nose*tip+.87*mouth*lip+age*field(34.,78.,21.,6.)
  dz-=.7*chin*lower+.82*age*field(34.,84.,23.,5.)+.39*width*cheek
  if name in PLANES:
   gonion,pad,inner,outer,ridge,ala,groove,reach,full,point=PLANES[name]
   # Preserve the lid margins. Move all lip and smile targets in the same
   # space as the closed mouth, including the inner edge of the vermilion.
   sx+=side*(gonion*field(43.,25.,29.,26.)+reach*field(25.,35.,15.,14.))
   sx+=side*ala*field(12.,57.,11.,9.)
   sy+=inner*field(14.,110.,18.,8.)+outer*field(47.,110.,18.,9.)
   sy+=.194*full*(y-34.)*field(7.,34.,17.,8.)-.6*groove*lip
   sy+=.23*np.sin(r['var'])*side*corner-.4*age*jaw
   dz+=ridge*field(4.,77.,10.,22.)+point*field(5.,11.,25.,12.)
   dz+=pad*field(36.,57.,22.,19.)+full*field(10.,31.,15.,6.)
   dz+=.56*full*field(6.,39.,11.,4.)-.45*field(6.,23.,11.,5.)
   # A softer line from the tragi to the chin avoids a flat side plane.
   dz+=.58*field(51.,44.,20.,20.)-.47*field(40.,81.,23.,6.)
  gain=np.clip((y+11.)/16.,0.,1.)[:,None]
  result=source+bone*gain*[.747,.627,.57]+np.column_stack([sx,sy,dz])*.001
  # Carry the torso's taper across the open ring in head-local space.
  # The throat centre is 13 mm forward of the Head joint.
  turn=np.clip((4.-y)/23.,0.,1.)
  turn=turn*turn*(3.-2.*turn)
  result[:,0]-=result[:,0]*turn*.094
  result[:,2]-=(result[:,2]-.013)*turn*.056
  return result
 return surface
def build_head(M,frame,r):
 M.edition='SitaForest'
 index=expression(M,'Sita',frame,study_for(r))
 owner=M.j['nodes'][index]
 shape=M.j['meshes'][owner['mesh']]
 shape['name']=owner['name']=r['name']+' expression mesh'
 M.j['materials'][shape['primitives'][0]['material']]['name']='Court study '+r['name']
 act(M,index,shape,r)
 return M.arr(shape['primitives'][0]['attributes']['POSITION'])
def act(M,index,shape,r):
 names=shape['extras']['targetNames']
 t=np.array([0.,.312,.654,.862,.958,1.049,1.238,1.632,2.22,2.791,3.31,3.492,3.597,3.745,3.973,4.442,4.836,5.2])
 vals=np.zeros((len(t),len(names)))
 key=r['name'];age=r['grey'];j=r['var'];glad=max(r['mood'],0.);fear=max(0.,-r['mood'])
 for i,x in enumerate(t):
  a=2*pi*x/5.2
  h=.5-.5*cos(a)
  blink=max(0,1.-abs(x-.958)/.137,1.-abs(x-3.597)/.137)
  if blink>.87:blink=1.
  listen=sin(a+.381*j)
  happy=glad*(1.+.32*listen)
  panic=fear*(1.-.41*listen)
  s=sin(.021*j)
  down=age*.051+(.134*h if key in ('Shabari','Anasuya','Dipika','Ahalya','Mourner') else .012)
  expr=dict(Blink=blink,Breath=.059+.04*sin(a),LookDown=down,LookLeft=max(0.,s*.127+.096*listen),LookRight=max(0.,-s*.127-.096*listen),Welcome=.028+happy*.364,Squint=.163+.096*h+age*.119,Focus=.063+.146*panic,Smile=.042+happy*.492,Notice=.022,Steady=.079+panic*.3,Concern=panic*.341,Loss=panic*.17,jawOpen=.026+.04*h,browInnerUp=.032+.23*panic+.019*listen)
  if key in ('Tataka','Lankini','GroveGuard'):
   force=.94 if key=='Tataka' else (.66 if key=='Lankini' else .37)
   expr.update(Smile=.024,Welcome=.0,Steady=.37+.16*h,LookDown=0.,LookLeft=.029,LookRight=.063+.117*h,Focus=.145+.461*force,Squint=.121+.19*force,jawOpen=(.038+.171*h)*force,mouthUpperUpLeft=.18*force,mouthUpperUpRight=.078*force,Loss=0.,Concern=.0)
  if key=='Kaikeyi':expr.update(browInnerUp=.006,LookRight=.193-.068*h,LookLeft=.0,Steady=.206+.211*h,Squint=.233+.09*h,Smile=.048,Concern=.0)
  if key=='Kausalya':expr.update(browInnerUp=.158,LookLeft=.036+.068*h,LookRight=.0,Loss=.223,Smile=.071+.042*h,Concern=.087,LookDown=.085*h)
  if key=='Sumitra':expr.update(Smile=.163+.056*h,LookDown=.061+.147*h,Welcome=.113,LookRight=.0,LookLeft=.037+.018*h,Squint=.147)
  if key=='Mandodari':expr.update(Smile=.026,Loss=.132+.062*h,Focus=.229,LookDown=.077-.061*h,browInnerUp=.114+.07*h,LookLeft=.124*h,LookRight=.0)
  if key=='Shurpanakha':expr.update(Smile=.096+.279*h,Squint=.318,LookRight=.147,LookLeft=0.,mouthDimpleLeft=.261)
  if key=='Manthara':expr.update(LookUp=.174,LookDown=.0,Focus=.233+.162*h,Steady=.297,browInnerUp=.077,Concern=.112,Smile=0.,mouthFrownRight=.191)
  if key=='TrijataLanka':expr.update(LookDown=.119+.077*h,LookRight=.104,LookLeft=0.,Steady=.136,Concern=.221-.093*h,browInnerUp=.163,Smile=.045+.158*h)
  if key=='Tataka':expr.update(browInnerUp=.0,LookDown=.12-.058*h,Squint=.217+.092*h,jawOpen=.069+.117*h,Focus=.54+.169*h)
  for side,pole in [('Left',1.),('Right',-1.)]:
   k=.5+.5*pole*s
   expr['cheekSquint'+side]=.051+.127*happy
   expr['mouthPress'+side]=.046+.049*k+panic*.094
   expr['browOuterUp'+side]=.017+.089*k+.041*h
   expr['browDown'+side]=.016+.047*k+(.144+.138*h if key in ['Kaikeyi','Manthara'] else 0.)
   if key in ('Tataka','Lankini','GroveGuard'):expr['browDown'+side]=force*(.36+.164*h)
   expr['mouthSmile'+side]=.161*k*happy
   expr['eyeBlink'+side]=(.037+age*.058+.027*k)*(1.-blink)
  if key=='Malini':
   from bansuri import breath
   u=breath(x)
   expr.update(mouthPucker=.41*u,mouthFunnel=.24*u,Smile=.24-.21*u,
               jawOpen=.034+.018*u,Welcome=.15-.12*u,LookDown=.1+.22*u,
               Squint=.179+.11*u,LookRight=.069,LookLeft=.0)
   for side in ['Left','Right']:
    expr['mouthSmile'+side]*=1.-u
    expr['eyeBlink'+side]+=.23*u
  for name,value in expr.items():
   if name in names:vals[i,names.index(name)]=value
 vals[-1]=vals[0]
 shape['weights']=vals[0].tolist()
 M.track(index,'weights',t,vals.ravel())

# The upper arms and fingers lead the look. Keep both hands inside the
# garment's outline in a quiet pose and break it for a deliberate gesture.
def performance(rig,r,t,occupied):
 from action import euler,mul,grip,rotate
 key=r['name']
 if not use(r):return
 a=t*pi/2.6
 u=.5-.5*cos(a);s=sin(a)
 shy=key in ['Guest04','Anasuya','Ahalya','Resident','Dipika','Shabari','TrijataLanka']
 tilt=2.4*sin(r['var'])
 facing=1 if r['var']%2 else -1
 stop=key in ['Mother','LankaMother','Mourner','Refugee']
 pitch=3.7+(9.3*u if shy else 2.4*s)+(10.1 if stop else 0.)
 yaw=facing*(9.6-14.*u)
 roll=tilt+1.7*s
 if key=='Tataka':pitch=11.-6.*u;yaw=-13.+27.*u;roll=4.-11.*u
 if key=='TrijataLanka':pitch=7.4+11.2*u;yaw=-8.1-11.*u;roll=-1.-3.8*s
 if key in ('GroveGuard','Lankini'):pitch=2.6+2.7*s;yaw=-13.+19.*u;roll=-1.-2.*u
 if key=='Kaikeyi':pitch=2.6-4.3*u;yaw=-10.-12.*u;roll=-2.6+2.2*u
 if key=='Kausalya':pitch=5.+6.*u;yaw=11.-8.*u;roll=-3.8-.84*s
 if key=='Sumitra':pitch=.6+4.5*u;yaw=6.-21.*u;roll=2.+1.7*s
 if key=='Manthara':
  rig.worldturn('spine_01',euler(9.1+2.*u,-3.,2.))
  rig.worldturn('spine_02',euler(11.2,5.,3.9+1.3*s))
  pitch=2.5+5.2*s;yaw=13.+6.*u;roll=-4.1+2.1*s
 if key=='Mandodari':pitch=8.7-6.9*u;yaw=-17.+10.*u;roll=-3.6*u
 if key=='Shurpanakha':pitch=7.2-6.*u;yaw=-12.+28.*u;roll=4.3-7.3*u
 if key=='GarlandMaker':pitch=16.-6.1*u;yaw=6.5-10.*u;roll=-2.-2.5*s
 if key=='Guest07':pitch=8.4-9.3*u;yaw=-4.6+24.*u;roll=1.2+2.1*s
 if key=='Mourner':pitch=17.+5.4*u;yaw=-7.2+3.6*s;roll=3.6-1.4*s
 if key=='Potter':pitch=6.1+10.6*u;yaw=-11.5+8.3*u;roll=2.8*s
 if key=='Dyer':pitch=9.3+4.2*s;yaw=-18.+22.*u;roll=3.8*u
 if key=='IslandDyer':pitch=10.2-8.5*u;yaw=11.+15.*u;roll=-3.7-1.9*s
 if key=='Anasuya':pitch=11.-9.2*u;yaw=10.-12.*u;roll=1.8-3.*s
 if key=='Refugee':pitch=12.-7.5*u;yaw=7.+28.*u;roll=1.-4.*s
 if key=='LankaMother':pitch=14.+6.*u;yaw=-18.+14.*u;roll=4.3+.75*s
 rig.worldturn('spine_03',euler(1.+2.*u,.32*yaw,.24*roll))
 rig.worldturn('neck_01',euler(.36*pitch-1.8,.28*yaw,.27*roll))
 rig.orient('Head',mul(euler(pitch,yaw,roll),rig.rest['Head'][1]))
 if key in ('Lankini','GroveGuard'):
  from haft import guard
  guard(rig,key,u,s)
  return
 if occupied:return
 def hand(side,p,ang,curl=.13):
  d=1. if side=='l' else -1.
  wrist=np.array(p)
  rig.arm(side,wrist,[d*.386,1.114,.043])
  orientation=mul(euler(.0,ang[0],ang[1]),euler(ang[2],.0,.0))
  rig.orient('hand_'+side,mul(orientation,rig.rest['hand_'+side][1]))
  grip(rig,side,curl)
  for i,k in enumerate(['index','middle','ring','pinky']):
   rig.turn(k+'_01_'+side,euler(i*1.72,.0,(4.9-3.2*i)*d))
 if key=='Tataka':
  from grove import rake
  rake(rig,u,s)
 elif key=='Manthara':
  hand('l',[.163,1.142+.027*u,.371],[-132.,-18.,-76.],.31)
  hand('r',[-.241,1.243+.089*u,.413],[84.,-42.,-56.],.385-.114*u)
 else:
  from court_sari import gesture
  gesture(rig,r,t)
