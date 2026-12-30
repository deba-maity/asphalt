"""Deterministic joint and expression clips authored in the rig's bind space."""
from atelier import *
RAD=pi/180.
xyz=np.eye(3)
def inverse(q):
 return q*np.array([-1.,-1.,-1.,1.])
def rotate(q,v):
 t=2*np.cross(q[:3],v)
 return np.array(v)+q[3]*t+np.cross(q[:3],t)
def euler(pitch=0,yaw=0,roll=0):
 return mul(mul(quat(xyz[1],yaw*RAD),quat(xyz[0],pitch*RAD)),quat(xyz[2],roll*RAD))
def blend(a,b,t):
 b=b if np.dot(a,b)>0 else -b
 return norm((1-t)*a+t*b)
def rotation(a,b):
 a=norm(np.asarray(a));b=norm(np.asarray(b));c=np.dot(a,b)
 if c<-.999999:return quat(norm(np.cross(a,xyz[np.argmin(abs(a))])),pi)
 return norm(np.r_[np.cross(a,b),1.+c])
def ease(x):
 t=np.clip(x,.0,1.)
 return t*t*(3.-2.*t)
def curve(keys,t):
 if t<=keys[0][0]:return np.asarray(keys[0][1:],float)
 for left,right in zip(keys,keys[1:]):
  if t<=right[0]:
   u=ease((t-left[0])/(right[0]-left[0]))
   return (1-u)*np.asarray(left[1:])+u*np.asarray(right[1:])
 return np.asarray(keys[-1][1:],float)
def pulse(t,start,peak,end):
 if t<peak:return ease((t-start)/(peak-start))
 return ease((end-t)/(end-peak))

class Skeleton:
 def __init__(self,M):
  self.M=M
  self.nodes=M.j['nodes']
  self.names=[i.get('name',str(k)) for k,i in enumerate(self.nodes)]
  self.parent={self.names[j]:self.names[i] for i,n in enumerate(self.nodes) for j in n.get("children",[])}
  self.orig={a:np.array(n.get('rotation',[0.,0.,0.,1.])) for a,n in zip(self.names,self.nodes)}
  self.lengths={a:np.array(n.get('translation',[0.,0.,0.])) for a,n in zip(self.names,self.nodes)}
  self.rot=self.orig.copy()
  self.rest={a:self.global_pose(a) for a in self.names}
  self.trans={}
  self.original_lengths=self.lengths.copy()
 def shift(self,k,offset):
  r=self.global_pose(self.parent[k])[1]
  self.lengths[k]=self.lengths[k]+rotate(inverse(r),offset)
 def global_pose(self,a):
  t=self.lengths[a];q=self.rot[a]
  if a not in self.parent:return t,q
  p,r=self.global_pose(self.parent[a])
  return p+rotate(r,t),mul(r,q)
 def orient(self,a,q):
  _,par=self.global_pose(self.parent[a])
  self.rot[a]=norm(mul(inverse(par),q))
 def turn(self,a,delta):
  self.rot[a]=norm(mul(self.rot[a],delta))
 def worldturn(self,a,q):
  self.orient(a,mul(q,self.global_pose(a)[1]))
 def align(self,a,child,to,weight=1.):
  p,rot=self.global_pose(a)
  end=self.global_pose(child)[0]
  full=rotation(end-p,to-p)
  self.worldturn(a,blend(euler(),full,weight))
 def arm(self,s,goal,pole,weight=1.):
  top,el,wr=[b+'_'+s for b in ('upperarm','lowerarm','hand')]
  p=self.global_pose(top)[0]
  d=np.asarray(goal)-p
  l1,l2=[np.linalg.norm(self.lengths[b]) for b in (el,wr)]
  r=np.clip(np.linalg.norm(d),abs(l1-l2)+.0005,l1+l2-.0005)
  a=norm(d);plane=np.array(pole)-p;side=norm(plane-a*np.dot(a,plane))
  x=(l1*l1-l2*l2+r*r)/(2*r)
  target=p+a*x+side*np.sqrt(max(.0,l1*l1-x*x))
  self.align(top,el,target,weight)
  self.align(el,wr,p+a*r,weight)
 def joints(self):
  lead=getattr(self.M,'study',None) in ('Rama','Lakshmana','RamaForest','LakshmanaForest','RamaKing','RamaGroom')
  if lead:
   from deltoid import share_turn
   for side in 'lr':share_turn(self,side)
  for a in self.orig:
   if a.startswith('Mantle_upperarm_') and not lead:
    upper=a[7:]
    rest=self.orig[upper]
    delta=mul(self.rot[upper],inverse(rest))
    axis=norm(rotate(rest,self.original_lengths['lowerarm_'+a[-1]]))
    lateral=rotation(axis,rotate(delta,axis))
    target=blend(lateral,delta,.082)
    self.rot[a]=mul(blend(euler(),target,.735),rest)
   if a.startswith('Bend_') and a[5:] in self.orig:
    self.rot[a]=blend(self.orig[a[5:]],self.rot[a[5:]],.773 if 'upperarm' in a else .53)
  if hasattr(self.M,'pronation'):
   from radius import distribute
   distribute(self)
   for side in ('l','r'):
    # A skinned elbow loses volume on the outside of a fold. Move the
    # intermediate joint down the bend bisector, without moving the grip.
    upper,elbow,wrist=[self.global_pose(k+'_'+side)[0] for k in ('upperarm','lowerarm','hand')]
    curve=norm(elbow-upper)-norm(wrist-elbow)
    bulge=.016 if hasattr(self.M,'radius_gain') else .009
    self.shift('Bend_lowerarm_'+side,bulge*curve)
 def point(self,name,local):
  p,q=self.global_pose(name)
  return p+rotate(q,local)

CLIPS={
 'Rama':('RestRama',[(0,1,-5,-2),(1.1,-2,-9,-1),(2.41,-2,-9,-1),(3.15,2,3,0),(3.81,1.2,52,-2.3),(4.93,1.2,52,-2.3),(5.37,1,46,-4),(6.66,-4,3,1),(8.2,-4,2,1),(9.6,1,-5,-2)]),
 'Sita':('RestSita',[(0,1,8,-3),(1.1,1.8,5,-3.86),(2.2,1.52,9,-3.96),(3.8,11.8,4,-2.2),(4.91,11.8,4,-2.2),(6.36,2.2,-8,3.5),(7.95,3.4,-8,3.9),(9.6,1,8,-3)]),
 'Lakshmana':('RestLakshmana',[(0,1,6,1),(1.1,-1,9,-1),(2.3,-2,9,-1),(3.86,3,-22,2),(4.91,4,-22,2),(6.38,-3,-8,-2),(7.96,-2,-8,-2),(9.6,1,6,1)]),
 'Ravana':('RestJanaka',[(0,4,0,2),(1.08,7.8,-5,-2.9),(2.5,7.1,-5,-2.9),(4.03,3,19,2.8),(5.25,3,22,2.8),(6.83,-4.6,-9,-1.4),(8.11,-4.5,-9,-1.4),(9.6,4,0,2)])
}
def settle(rig,name):
 rig.lengths={k:v.copy() for k,v in rig.original_lengths.items()}
 if name=='Rama':
  rig.shift('neck_01',[0,-.006,0])
  rig.shift('Head',[0,-.007,0])
 if name=='Ravana':
  rig.shift('Head',[0,-.012,.0])
  rig.shift('neck_01',[.0,-.014,.0])
 if name=='Lakshmana':
  rig.shift('neck_01',[0,-.008,0])
  rig.shift('Head',[0,-.007,0])
 if name!='Sita':return
 for side,k in [('l',1),('r',-1)]:
  clav='clavicle_'+side
  p=rig.global_pose('upperarm_'+side)[0]
  u=rig.global_pose('neck_01')[0]
  medial=u-p;medial[1]=0
  dress=getattr(rig.M,'edition','')
  rig.shift(clav,norm(medial)*(.021 if dress else .026)-[0.,-.001 if dress else .002,.0])
 rig.shift('neck_01',[0,-.014,0])
 rig.shift('Head',[0,-.015 if dress else -.012,0])

def stance(rig,name,t):
 if getattr(rig.M,'study',None) in ('Rama','Lakshmana','RamaForest','LakshmanaForest'):
  from stance import plant
  return plant(rig,rig.M.study,t)
 # Relax the toes, turn the feet out and plant both heels. Rotation is
 # recorded in the original bind basis, keeping the feet still during a look.
 lean={'Rama':-.085,'Sita':.028,'Lakshmana':.12,'Ravana':.038}[name]
 spread={'Rama':.218,'Sita':.108,'Lakshmana':.233,'Ravana':.275}[name]
 edition=getattr(rig.M,'edition','')
 # Keep ceremonial greetings compact. Give an archer a deeper base, with the bow foot leading.
 outward=0.
 if edition=='RamaGroom':spread=.173;lean=-.038;outward=5.
 if edition=='RamaKing':spread=.197;lean=-.067;outward=3.
 if edition=='SitaCourtyard':spread=.098;lean=.067;outward=12.
 if edition=='SitaForest':spread=.102;lean=.061;outward=5.
 if edition=='FalseSita':spread=.123;lean=-.072;outward=6.
 if edition=='RamaForest':spread=.237;lean=-.119;outward=14.
 if edition=='LakshmanaForest':spread=.226;lean=-.117;outward=6.
 for side,direction in [('l',1),('r',-1)]:
  thigh,knee,foot,toe=[n+'_'+side for n in ('thigh','calf','foot','ball')]
  h=rig.global_pose(thigh)[0]
  k=rig.rest[knee][0]
  foot_goal=np.array([direction*spread,.15,-.053-direction*lean])
  leg=norm(foot_goal-h)
  full=h+.850*leg
  target=.50*(h+full)+np.array([direction*.011,-.003,.058])
  rig.align(thigh,knee,target)
  rig.align(knee,foot,full)
  turn=outward+(16 if name!='Sita' else 7)*direction + (12 if name=='Lakshmana' else -6)
  rig.orient(foot,mul(euler(-11.96,turn,0),rig.rest[foot][1]))
  rig.rot[toe]=rig.orig[toe]
  sole={'Rama':(.001,-.003),'Lakshmana':(-.019,-.009),'Sita':(-.001,.003),'Ravana':(.001,.006)}[name]
  if edition=='LakshmanaForest':sole=(.0007,-.0053)
  elif edition=='RamaForest':sole=(-.0005,-.007)
  elif edition=='RamaGroom':sole=(.0053,.0049)
  elif edition=='RamaKing':sole=(.0045,.0018)
  elif edition=='SitaCourtyard':sole=(-.0047,.0025)
  elif edition=='SitaQueen':sole=(.00081,.0053)
  elif edition=='SitaForest':sole=(-.0036,.0031)
  elif edition=='FalseSita':sole=(.0063,.0035)
  rig.shift(knee,[0,sole[0 if direction>0 else 1],0])

def grip(rig,side,amount=1.):
 # Curl around the grip in the metacarpal plane, closing little finger first.
 sign=1 if side=='l' else -1
 for digit,k in zip(['index','middle','ring','pinky'],range(4)):
  for i,ang in enumerate([52+3*k,81.,60.]):
   key=f'{digit}_0{i+1}_{side}'
   rig.rot[key]=rig.orig[key]
   rig.turn(key,euler(ang*amount,0,0))
 # Drive the thumb from its base across the index and middle fingers.
 for i in range(1,4):
  k=f'thumb_0{i}_{side}'
  rig.rot[k]=rig.orig[k]
 h,r=rig.global_pose("hand_"+side)
 q=mul(r,inverse(rig.rest["hand_"+side][1]))
 for i,p in enumerate([[.036,-.038,.031],[.059,-.053,.023],[.078,-.052,.009]]):
  key=f'thumb_0{i+1}_{side}'
  end=f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_'+side
  rig.align(key,end,h+rotate(q,np.asarray(p)*[sign,1,1]),amount)

L_GRIP=np.array([-.5,-.5,-.5,.5])
R_GRIP=mul(L_GRIP,euler(0,0,180))
LEFT_CENTER=np.array([.073,-.0365,-.005])
def archery(rig,t,high,angles=None):
 # A nocked arrow, the grip, the bracing hand and the draw fingers share
 # one frame. Solve draw distance against the reach of the leading arm.
 settle=pulse(t,5.52,7.45,9.6)
 pitch=12.-high*10.2-8.*settle
 yaw=48.+high*6.-settle*4.
 tilt=-16.+high*18.-settle*8.
 axis=euler(pitch,yaw,tilt) if angles is None else euler(*angles)
 right,up,forward=[rotate(axis,u) for u in xyz]
 pose=rig.global_pose('Head')[0]
 field=angles is not None
 guide=[-.09,-.017,.115] if field else [-.094,.003,.108]
 if getattr(rig.M,'study',None)=='Indrajit':
  # Carry the serving past the projecting rim of the blue chest plate.
  guide=[-.124,-.012,.130]
 anchor=pose+rotate(axis,guide)
 low=np.array([.018,1.266,.26])+np.array([.007,.054,-.008])*settle
 nock=(1.-high)*low+high*anchor
 # Rest on inner edge of the thumb, with two fingers under the shaft.
 rel=rotate(axis,[.027,-.049,.0])
 left=mul(axis,L_GRIP)
 hand=nock+rel-rotate(left,LEFT_CENTER)
 shoulder=rig.global_pose('upperarm_l')[0]
 dist=hand-shoulder
 # Compute reach in this costume's rig. Keep a slight bend under tension.
 reach=sum(np.linalg.norm(rig.lengths[bone+'_l']) for bone in ('lowerarm','hand'))
 study=getattr(rig.M,'study',None) in ('Rama','RamaForest','LakshmanaForest','Indrajit')
 reserve=.00235 if study else .0041
 maxdraw=-np.dot(dist,forward)+np.sqrt(max(.001,(reach-reserve)**2-np.linalg.norm(np.cross(dist,forward))**2))
 desired=.417+.327*high+.061*settle
 draw=min(maxdraw,desired)
 if study:
  # Ease into the reach limit. A sharp change in length is amplified
  # by the elbow when the arm is almost straight.
  draw-=max(0.,.013-abs(maxdraw-desired))**2/.052
 left_wrist=hand+forward*draw
 elbow=left_wrist-.38*forward+.072*right-.06*up
 if study:
  # Hold a continuous elbow plane while aiming. A reference behind the
  # wrist can cross the shoulder axis and flip the bend during recovery.
  roll=np.deg2rad(9.+67.*ease((high-.33)/.67))
  elbow=shoulder+.24*(sin(roll)*right-cos(roll)*up)
 rig.arm("l",left_wrist,elbow)
 rig.orient("hand_l",mul(left,rig.rest['hand_l'][1]))
 if __package__:
  from .nocking import bow_hand,draw_hand
 else:
  from nocking import bow_hand,draw_hand
 bow_hand(rig,axis,nock+rel+forward*draw)
 right_hand=mul(mul(axis,euler(-5.5*high,0.,0.)),R_GRIP)
 right_wrist=nock-rotate(right_hand,[-.079+.0065*high,-.035,.015])
 pole=right_wrist-.47*forward-.049*right+up*(-.143+.160*high)
 if field:
   pole-=high*(.101*up+.007*right)
 rig.arm("r",right_wrist,pole)
 rig.orient("hand_r",mul(right_hand,rig.rest['hand_r'][1]))
 draw_hand(rig,axis,nock,draw,high)
 return nock,axis,draw

def offering(rig,t):
 # The thumb and the proximal pads enclose the base of the lotus.
 # Both palms cradle the same mark throughout the lift.
 lift=ease((t-1.71)/2.04)*ease((6.23-t)/1.63)
 offer=ease((t-5.01)/1.68)*ease((9.51-t)/1.42)
 center=np.array([-.026+.018*sin(t*pi/4.8),1.166+.131*lift+.045*offer,.307+.023*lift+.077*offer])
 basis=euler(4.3-lift*5.3,5.5*sin(t*pi/4.8),-1.9+2.81*offer)
 from karatala import cradle
 cradle(rig,center,basis,lift,offer)
 return center,basis

def sentinel(rig,t):
 # Raise the hilt to the sternum, cover the flank with the back of the blade,
 # open the empty hand and settle into a guarding stance.
 alarm=ease((t-2.23)/1.37)*ease((6.44-t)/1.56)
 block=ease((t-5.03)/1.51)*ease((9.55-t)/1.19)
 steady=1.-alarm-block
 rig.worldturn('clavicle_l',euler(-1.,8.*alarm,-4.7*alarm))
 rig.worldturn('spine_02',euler(4.*alarm,7.7*alarm,-1.6*alarm))
 up=rig.global_pose('upperarm_r')[0]
 target=steady*np.array([-.269,1.055,.212])+alarm*np.array([-.203,1.319,.382])+block*np.array([-.294,1.048,.142])
 pole=steady*np.array([-.369,1.014,-.04])+alarm*np.array([-.464,.927,-.087])+block*np.array([-.386,1.034,-.251])
 rig.arm("r",target,pole)
 # All three beats use the same grip point on the weapon.
 pitch,yaw,roll=curve([(0,44,6,113),(1.3,46,12,113),(2.1,46,12,113),(3.31,28,7,22),(3.93,18,-11,-45),(4.84,15,-12,-46),(5.86,45,-18,10),(6.79,34,7,127),(8.21,35,7,127),(9.6,44,6,113)],t)
 turn=euler(pitch,yaw,roll)
 # Carry the hilt with the forearm. Limit the lateral break at the wrist
 # while retaining the roll that turns the cutting edge towards the threat.
 cuff=mul(turn,R_GRIP)
 wrist=rig.global_pose('hand_r')[0]
 forearm=norm(wrist-rig.global_pose('lowerarm_r')[0])
 palm=rotate(cuff,[-1.,-.069,-.021])
 turn_in=rotation(palm,forearm)
 cuff=mul(blend(euler(),turn_in,.37+.32*alarm),cuff)
 rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
 from mudra import tighten
 tighten(rig)
 # Keep the other hand at the belt in repose. The palm turns out to signal a halt.
 other=steady*np.array([.243,1.093,.169])+alarm*np.array([.302,1.236,.340])+block*np.array([.426,1.431,.321])
 # Recover past the outside of the girdle. Lifting directly to the hip
 # steepens the crease when the palm rolls in after the stop signal.
 other+=block*steady*np.array([.054,-.046,.062])
 rig.arm("l",other,[.369,1.03,.013-.146*alarm-.069*block])
 repose=mul(euler(0,0,18),euler(-66,187,0))
 caution=mul(euler(0,-96.,9.),euler(-71.,7.,-4.))
 halt=mul(euler(0.,17.,61.),euler(-94.,-11.,0.))
 orientation=blend(blend(repose,caution,alarm),halt,block)
 palm=rotate(orientation,[1.,-.069,-.021])
 line=other-rig.global_pose('lowerarm_l')[0]
 orientation=mul(blend(euler(),rotation(palm,line),.723-.164*block),orientation)
 rig.orient("hand_l",mul(orientation,rig.rest['hand_l'][1]))
 grip(rig,"l",.255*steady+.404*alarm+.097*block)
 # Let the little finger close first. The index reaches for the scabbard.
 for k,digit in enumerate(('index','middle','ring','pinky')):
  for j,gain in enumerate((.78,1.,.66)):
   rig.turn(f'{digit}_0{j+1}_l',euler((k-1.17)*gain*(5.65*alarm+3.*steady),0.,(2.-k)*1.8*alarm if j==0 else 0.))
 if block>0.:
  for k,u in zip(['index','middle','ring','pinky'],[5.,1.,-2.6,-8.2]):
   rig.turn(k+'_01_l',euler(0,0,u*block))
   rig.turn(k+'_02_l',euler(max(0.,1.5-u*.633)*block,0,0))
  # The thumb spreads from its saddle joint in the palm's own plane.
  # A fixed world direction hyperextends the web as the wrist turns out.
  for i,tip in enumerate(([.045,-.025,.043],[.069,-.031,.069],[.089,-.034,.091])):
   bone=f'thumb_0{i+1}_l'
   end=f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_l'
   rig.align(bone,end,other+rotate(orientation,tip),block)

def dominion(rig,t):
 # Plant the sceptre on the floor. Both the hand and the prop solve from
 # this line even as the upper body turns to address a second person.
 s=ease((t-2.26)/1.43)*ease((6.21-t)/1.51)
 n=ease((t-4.91)/1.71)*ease((9.39-t)/1.16)
 stand=1.-s-n
 pole=np.array([-.631,1.082,.062])
 shaft=euler(-2.14+3.2*n,-31.+6.*n,2.21+.87*s-2.32*n)
 point=np.array([-.483,.079,.319])
 hold=point+rotate(shaft,[.0,1.191,.0])
 cuff=mul(shaft,R_GRIP)
 from mudra import hilt,tighten
 wrist=hold-rotate(cuff,hilt(rig.M))
 rig.arm('r',wrist,pole)
 rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
 tighten(rig)
 # Offer the choice with one hand. Close the same hand into a fist.
 goal=stand*np.array([.321,1.075,.14])+s*np.array([.214,1.319,.428])+n*np.array([.307,1.156,.221])
 rig.arm('l',goal,[.521,1.019,.017-.016*s])
 relax=mul(euler(43,2.,-5.),L_GRIP)
 grasp=mul(euler(23.1,-17.,4.6),euler(16.,64.,156.))
 fist=mul(euler(19,-22,-14),L_GRIP)
 left=blend(blend(relax,grasp,s),fist,n)
 rig.orient("hand_l",mul(left,rig.rest['hand_l'][1]))
 grip(rig,'l',.436*stand+.232*s+.878*n)
 for j,digit in enumerate(['index','middle','ring','pinky']):
  for i in [1,2,3]:
   key=f'{digit}_0{i}_l'
   rig.turn(key,euler(s*(j-1.5)*2.63,0.,s*(1.5-j)*4.71 if i==1 else 0.))

def direct(rig,name,t):
 extra=getattr(rig.M,'edition','')
 pitch,yaw,tilt=curve(CLIPS[name][1],t)
 if extra:
  from appearances import glance
  pitch,yaw,tilt=glance(extra,t,[pitch,yaw,tilt])
 attention=np.sin(t/9.6*pi*2)
 high=ease((t-2.26)/1.46)*ease((6.22-t)/1.42) if name=='Rama' or extra=='LakshmanaForest' else 0.
 if (name=='Rama' or extra=='LakshmanaForest') and extra not in ('RamaGroom','RamaKing'):
  rig.worldturn('spine_01',euler(0,-8.5*high,0))
  rig.worldturn('spine_02',euler(-3.2*high,-13.2*high,2.1*high))
  rig.worldturn('spine_03',euler(-.6*high,-8.*high,1.3*high))
  rig.worldturn('clavicle_l',euler(0,-9*high,4.5*high))
  rig.worldturn('clavicle_r',euler(0,-1*high,-7*high))
 # Spread turns down the spine and keep surrounding shoulder weights active.
 rig.worldturn('spine_02',euler(0,yaw*.155,attention*.4))
 rig.worldturn('spine_03',euler(.6*attention,yaw*.11,.2*attention))
 if extra in ('RamaGroom','RamaKing'):
  # Square the upper body over the two hips for the ceremonial greeting.
  delta=rig.global_pose("upperarm_l")[0]-rig.global_pose("upperarm_r")[0]
  rig.worldturn('spine_02',euler(0.,np.degrees(np.arctan2(delta[2],delta[0]))*.895,-np.degrees(np.arctan2(delta[1],delta[0]))*.831))
 n=rig.global_pose('neck_01')[1]
 rig.worldturn('neck_01',euler(.4*pitch-3.6,.27*yaw,.24*tilt))
 rig.orient('Head',mul(euler(pitch,yaw,tilt),rig.rest['Head'][1]))
 if extra=='SitaCourtyard':
  rig.worldturn('spine_02',euler(1.8,-4.2,-2.18*attention))
  rig.worldturn('spine_03',euler(1.6,-5.2,1.09*attention))
  rig.orient('Head',mul(euler(pitch,yaw,tilt),rig.rest['Head'][1]))
 if extra=='FalseSita':
  tense=pulse(t,.16,1.46,4.56)
  rig.worldturn('spine_02',euler(-3.6*tense,-4.0,3.27))
  rig.worldturn('clavicle_l',euler(.0,1.9,2.7*tense))
  rig.worldturn('clavicle_r',euler(.0,2.4,-5.7*tense))
  rig.orient('Head',mul(euler(pitch,yaw,tilt),rig.rest['Head'][1]))
 settle(rig,name)
 stance(rig,name,t)
 if extra:
  from appearances import gesture
  gesture(rig,t,high,extra)
 elif name=='Rama':
  rig.shot=archery(rig,t,high)
 elif name=='Sita':
  rig.lotus=offering(rig,t)
 elif name=='Lakshmana':
  sentinel(rig,t)
 elif name=='Ravana':
  dominion(rig,t)
 rig.joints()
def acting(name,t):
 blink=max(pulse(t,2.73,2.82,2.981),pulse(t,5.74,5.82,5.999),pulse(t,8.62,8.727,8.897))
 change=pulse(t,2.42,4.16,6.48)
 calm=.5+.5*sin(t*pi/4.8)
 result=dict(Blink=blink,Breath=.041+.048*calm,Focus=.033,Notice=.053)
 if name=='Rama':
  result.update(Welcome=.131*(1.-change),Smile=.026+.071*(1.-change),Squint=.171+.106*change,Steady=.116+.149*change,LookLeft=.035+.062*change,LookUp=.004,browDownRight=.021+.211*change,browDownLeft=.013+.196*change,browOuterUpRight=.118,browOuterUpLeft=.098,mouthSmileLeft=.071*(1.-change),mouthSmileRight=.082*(1.-change),mouthDimpleRight=.027*(1.-change),mouthPressRight=.063*change,mouthPressLeft=.044*change,jawOpen=.048*(1.-change),cheekSquintLeft=.147,cheekSquintRight=.151)
 elif name=='Sita':
  shut=ease((t-3.46)/.55)*ease((5.5-t)/.55)
  awake=1.-shut
  result.update(Blink=max(shut,blink),LookDown=.12*change,Welcome=.273+.152*change,Squint=.264-.123*change,Smile=.372-.164*change,browInnerUp=.076+.019*change,jawOpen=.044+.006*change,eyeBlinkLeft=.045*awake*(1.-blink),eyeBlinkRight=.053*awake*(1.-blink),mouthSmileLeft=.068*awake,mouthSmileRight=.092*awake,Notice=.019*awake,Focus=.018,LookLeft=.007*awake,LookUp=.019*awake,cheekSquintRight=.049*awake,cheekSquintLeft=.037*awake,browOuterUpLeft=.012*awake,browOuterUpRight=.019*awake,mouthDimpleRight=.084*awake,mouthPressLeft=.059*awake,mouthPressRight=.037*awake)
 elif name=='Lakshmana':
  result.update(Welcome=.072*(1.-change),Smile=.157-.139*change,Concern=.021+.041*change,LookLeft=.066*(1.-change),LookRight=.17*change,LookUp=.061*(1.-change),Focus=.361+.123*change,Steady=.333+.154*change,Squint=.517+.112*change,Mouth06=.089+.076*change)
 elif name=='Ravana':
  from defiance import expression
  result.update(expression(t,blink))
 return result

def record(M,name,face):
 source=json.loads(read(fit/(CLIPS[name][0]+'.json')))
 times=np.linspace(0,9.6,97 if name in ('Rama','Lakshmana','Ravana') or hasattr(M,'handwork') else 49)
 if M.study in ('Rama','RamaForest','LakshmanaForest'):
  # Subdivide the two fast turns. Preserve the exact original pose times.
  times=np.unique(np.rint(np.r_[times*80.,np.arange(180,309),np.arange(381,501)]))/80.
 rig=Skeleton(M)
 samples=[];flight=[];flowers=[];origins=[];head_motion=[]
 keys=set()
 for t in times:
  rig.rot=rig.orig.copy()
  for bone,ts in source.items():
   if bone not in rig.rot:continue
   mark=t*(len(ts)-1)/9.6
   i=min(int(mark),len(ts)-2)
   rig.rot[bone]=blend(np.array(ts[i]),np.array(ts[i+1]),mark-i)
  direct(rig,name,t)
  if name=='Ravana':
   point,q=rig.global_pose('Head')
   head_motion.append((point,mul(q,inverse(rig.rest['Head'][1]))))
  samples.append(rig.rot.copy())
  origins.append(rig.lengths.copy())
  if hasattr(rig,'shot'):flight.append(rig.shot)
  if hasattr(rig,'lotus'):flowers.append(rig.lotus)
  if hasattr(rig,'lei'):
   if not hasattr(M,'bends'):M.bends=[]
   M.bends.append(rig.lei)
  keys.update(k for k in rig.rot if np.linalg.norm(rig.rot[k]-rig.orig[k])>.000001)
 M.idle('The court')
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
 if hasattr(M,'bends'):
  from mala import string_motion
  string_motion(M,times)
 if flowers:
  for i,k in enumerate(['translation','rotation']):
   a=np.stack([mark[i]for mark in flowers])
   if i==0:a+=M.offset
   a[-1]=a[0]
   M.j['nodes'][M.flower][k]=a[0].tolist()
   M.track(M.flower,k,times,a)
 if flight:
  from dhanush import archers_motion
  archers_motion(M,times,flight)
 if name=='Ravana':
  from maharaja import hinges
  from defiance import beard,pendants
  hinges(M,times)
  beard(M,times)
  pendants(M,times,head_motion)
 if face is not None:
  mesh=M.j['meshes'][M.j['nodes'][face]['mesh']]
  keys=mesh['extras']['targetNames']
  ts=np.unique(np.r_[times,2.73,2.82,2.981,5.74,5.82,5.999,8.62,8.727,8.897])
  def performance(t):
   row=acting(name,t)
   if getattr(M,'edition',''):
    from appearances import expression
    expression(M.edition,t,row)
   return [row.get(k,0.) for k in keys]
  weights=np.array([performance(t) for t in ts])
  mesh['weights']=weights[0].tolist()
  M.track(face,'weights',ts,weights.ravel())
