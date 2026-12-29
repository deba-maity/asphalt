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
  for a in self.orig:
   if a.startswith('Mantle_upperarm_'):
    upper=a[7:]
    rest=self.orig[upper]
    delta=mul(self.rot[upper],inverse(rest))
    axis=norm(rotate(rest,self.original_lengths['lowerarm_'+a[-1]]))
    lateral=rotation(axis,rotate(delta,axis))
    target=blend(lateral,delta,.082)
    self.rot[a]=mul(blend(euler(),target,getattr(self.M,'cap_swing',.735)),rest)
   if a.startswith('Bend_') and a[5:] in self.orig:
    self.rot[a]=blend(self.orig[a[5:]],self.rot[a[5:]],.773 if 'upperarm' in a else .53)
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
  rig.shift(clav,norm(medial)*.026-[0,.002,0])
 rig.shift('neck_01',[0,-.014,0])
 rig.shift('Head',[0,-.012,0])

def stance(rig,name,t):
 # Relax the toes, turn the feet out and plant both heels. Rotation is
 # recorded in the original bind basis, keeping the feet still during a look.
 lean={'Rama':-.085,'Sita':.028,'Lakshmana':.12,'Ravana':.038}[name]
 spread={'Rama':.218,'Sita':.108,'Lakshmana':.233,'Ravana':.275}[name]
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
  turn=(16 if name!='Sita' else 7)*direction + (12 if name=='Lakshmana' else -6)
  rig.orient(foot,mul(euler(-11.96,turn,0),rig.rest[foot][1]))
  rig.rot[toe]=rig.orig[toe]
  sole={'Rama':(.001,-.003),'Lakshmana':(-.019,-.009),'Sita':(-.001,.003),'Ravana':(-.011,-.006)}[name]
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
LEFT_CENTER=np.array([.076,-.024,-.005])
def archery(rig,t,high):
 # A nocked arrow, the grip, the bracing hand and the draw fingers share
 # one frame. Solve draw distance against the reach of the leading arm.
 settle=pulse(t,5.52,7.45,9.6)
 pitch=6.-high*4.2-9.*settle
 yaw=62.-high*8.-settle*2.
 tilt=-10.+high*12.-settle*6.
 axis=euler(pitch,yaw,tilt)
 right,up,forward=[rotate(axis,u) for u in xyz]
 pose=rig.global_pose('Head')[0]
 anchor=pose+rotate(axis,[-.105,.007,.135])
 low=np.array([.008,1.198,.301])+np.array([.007,.102,.0])*settle
 nock=(1.-high)*low+high*anchor
 # Rest on inner edge of the thumb, with two fingers under the shaft.
 rel=rotate(axis,[.027,-.049,.0])
 left=mul(axis,L_GRIP)
 hand=nock+rel-rotate(left,LEFT_CENTER)
 shoulder=rig.global_pose('upperarm_l')[0]
 dist=hand-shoulder
 maxdraw=-np.dot(dist,forward)+np.sqrt(max(.001,.469**2-np.linalg.norm(np.cross(dist,forward))**2))
 draw=min(maxdraw,.344+.425*high+.101*settle)
 left_wrist=hand+forward*draw
 rig.arm("l",left_wrist,[.60,1.036,-.26])
 rig.orient("hand_l",mul(left,rig.rest['hand_l'][1]))
 grip(rig,"l")
 right_hand=mul(axis,R_GRIP)
 right_wrist=nock-rotate(right_hand,[-.086,-.033,.015])
 pole=(1.-high)*np.array([-.68,1.019,.046])+high*(nock-.70*forward-.33*right+.176*up)
 rig.arm("r",right_wrist,pole)
 rig.orient("hand_r",mul(right_hand,rig.rest['hand_r'][1]))
 grip(rig,"r",1.)
 return nock,axis,draw

def offering(rig,t):
 # The thumb and the proximal pads enclose the base of the lotus.
 # Both palms cradle the same mark throughout the lift.
 lift=ease((t-1.71)/2.04)*ease((6.23-t)/1.63)
 offer=ease((t-5.01)/1.68)*ease((9.51-t)/1.42)
 center=np.array([-.026+.018*sin(t*pi/4.8),1.166+.131*lift+.045*offer,.307+.023*lift+.077*offer])
 for s,d in [('l',1),('r',-1)]:
  up=d*.009
  wrist=center+np.array([d*.126,-.051+up*.456,-.057])
  pole=[d*.408,1.012,.018]
  rig.arm(s,wrist,pole)
  hand='hand_'+s
  q=euler(-12.,d*36.,d*171.)
  rig.orient(hand,mul(q,rig.rest[hand][1]))
  grip(rig,s,.307)
  for j,k in enumerate(['index','middle','ring','pinky']):
   for u,angle in enumerate([7.+1.9*j,17.+2.8*j,15.+j]):
    finger=f'{k}_0{u+1}_{s}'
    rig.rot[finger]=rig.orig[finger]
    rig.turn(finger,euler(angle,0,0))
 return center,euler(11.-lift*7.,15*sin(t*pi/4.8),-5.+2*offer)

def sentinel(rig,t):
 # Raise the hilt to the sternum, cover the flank with the back of the blade,
 # open the empty hand and settle into a guarding stance.
 alarm=ease((t-2.23)/1.37)*ease((6.44-t)/1.56)
 block=ease((t-5.03)/1.51)*ease((9.55-t)/1.19)
 steady=1.-alarm-block
 up=rig.global_pose('upperarm_r')[0]
 target=steady*np.array([-.286,1.089,.209])+alarm*np.array([-.194,1.344,.34])+block*np.array([-.313,1.086,.133])
 pole=steady*np.array([-.45,1.02,-.016])+alarm*np.array([-.578,1.029,-.041])+block*np.array([-.481,1.086,-.298])
 rig.arm("r",target,pole)
 # All three beats use the same grip point on the weapon.
 pitch,yaw,roll=curve([(0,44,6,113),(1.3,46,12,113),(2.1,46,12,113),(3.31,28,7,22),(3.93,18,-11,-45),(4.84,15,-12,-46),(5.86,45,-18,10),(6.79,34,7,127),(8.21,35,7,127),(9.6,44,6,113)],t)
 turn=euler(pitch,yaw,roll)
 rig.orient('hand_r',mul(mul(turn,R_GRIP),rig.rest['hand_r'][1]))
 grip(rig,'r')
 # The shorter little finger needs to reach around the bottom of the hilt.
 wrist,wr=rig.global_pose('hand_r')
 ctr=wrist+rotate(mul(wr,inverse(rig.rest["hand_r"][1])),[-.076,-.024,-.005])
 for digit,y,arc in [
  ("index",.029,[(.002,.025),(.021,.012),(.022,-.008)]),
  ("middle",.010,[(.003,.026),(.023,.011),(.021,-.012)]),
  ("ring",-.010,[(-.003,.023),(.019,.015),(.021,-.005)]),
  ("pinky",-.027,[(-.010,.017),(.009,.021),(.020,.006)])]:
  for k,(x,z) in enumerate(arc):
   start=f'{digit}_0{k+1}_r'
   end=f'{digit}_0{k+2}_r' if k<2 else f'{digit}_04_leaf_r'
   rig.align(start,end,ctr+rotate(turn,[x,y,z]))
 # Keep the other hand at the belt in repose. The palm turns out to signal a halt.
 other=steady*np.array([.197,1.125,.169])+alarm*np.array([.316,1.183,.229])+block*np.array([.509,1.379,.354])
 rig.arm("l",other,[.585,1.056,.244-.218*alarm-.297*block])
 repose=mul(euler(0,0,18),euler(-66,187,0))
 caution=mul(euler(0,-7.,9),mul(euler(7.,-11.,-7.),L_GRIP))
 halt=mul(euler(0.,17.,61.),euler(-94.,-11.,0.))
 orientation=blend(blend(repose,caution,alarm),halt,block)
 rig.orient("hand_l",mul(orientation,rig.rest['hand_l'][1]))
 grip(rig,"l",.23*steady+1.019*alarm+.069*block)
 if block:
  for k,u in zip(['index','middle','ring','pinky'],[9.,2.,-4.,-12.5]):
   rig.turn(k+'_01_l',euler(0,0,u*block))
   rig.turn(k+'_02_l',euler(max(0.,1.5-u*.633)*block,0,0))
  rig.align('thumb_01_l','thumb_02_l',other+np.array([-.018,.045,.024]),block)
  rig.align('thumb_02_l','thumb_03_l',other+np.array([-.025,.066,.029]),block)
  rig.align('thumb_03_l','thumb_04_leaf_l',other+np.array([-.025,.09,.041]),block)

def dominion(rig,t):
 # Plant the sceptre on the floor. Both the hand and the prop solve from
 # this line even as the upper body turns to address a second person.
 s=ease((t-2.26)/1.43)*ease((6.21-t)/1.51)
 n=ease((t-4.91)/1.71)*ease((9.39-t)/1.16)
 stand=1.-s-n
 pole=np.array([-.631,1.082,.062])
 shaft=euler(-2.14+3.2*n,-31.+6.*n,2.21+.87*s-2.32*n)
 point=np.array([-.526,.079,.292])
 hold=point+rotate(shaft,[.0,1.19,.0])
 cuff=mul(shaft,R_GRIP)
 wrist=hold-rotate(cuff,[-.076,-.024,-.005])
 rig.arm('r',wrist,pole)
 rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
 grip(rig,'r',.977)
 # Offer the choice with one hand. Close the same hand into a fist.
 goal=stand*np.array([.321,1.075,.14])+s*np.array([.166,1.299,.383])+n*np.array([.307,1.156,.221])
 rig.arm('l',goal,[.521,1.019,.017-.016*s])
 relax=mul(euler(43,2.,-5.),L_GRIP)
 grasp=mul(euler(0.,-9.,13.),euler(-2.0,61.,157.))
 fist=mul(euler(19,-22,-14),L_GRIP)
 left=blend(blend(relax,grasp,s),fist,n)
 rig.orient("hand_l",mul(left,rig.rest['hand_l'][1]))
 grip(rig,'l',.465*stand+.363*s+1.09*n)
 for j,digit in enumerate(['index','middle','ring','pinky']):
  for i in [1,2,3]:
   key=f'{digit}_0{i}_l'
   rig.turn(key,euler(s*(j-1.5)*7.,s*(j-1.5)*4.5 if i==1 else 0.,0.))

def direct(rig,name,t):
 pitch,yaw,tilt=curve(CLIPS[name][1],t)
 attention=np.sin(t/9.6*pi*2)
 high=ease((t-2.26)/1.46)*ease((6.22-t)/1.42) if name=='Rama' else 0.
 if name=='Rama':
  rig.worldturn('spine_01',euler(0,-8.5*high,0))
  rig.worldturn('spine_02',euler(-3.2*high,-13.2*high,2.1*high))
  rig.worldturn('spine_03',euler(-.6*high,-8.*high,1.3*high))
  rig.worldturn('clavicle_l',euler(0,-9*high,4.5*high))
  rig.worldturn('clavicle_r',euler(0,-1*high,-7*high))
 # Spread turns down the spine and keep surrounding shoulder weights active.
 rig.worldturn('spine_02',euler(0,yaw*.155,attention*.4))
 rig.worldturn('spine_03',euler(.6*attention,yaw*.11,.2*attention))
 n=rig.global_pose('neck_01')[1]
 rig.worldturn('neck_01',euler(.4*pitch-3.6,.27*yaw,.24*tilt))
 rig.orient('Head',mul(euler(pitch,yaw,tilt),rig.rest['Head'][1]))
 settle(rig,name)
 stance(rig,name,t)
 if name=='Rama':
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
  result.update(Welcome=.466*(1.-change),Smile=.034+.394*(1.-change),Squint=.112+.18*change,Steady=.122+.132*change,LookLeft=.104*change,LookUp=.029,browDownRight=.083+.144*change,browDownLeft=.077+.161*change,browOuterUpRight=.118,browOuterUpLeft=.098,mouthSmileLeft=.131*(1.-change),mouthSmileRight=.124*(1.-change),jawOpen=.052*(1.-change),cheekSquintLeft=.066,cheekSquintRight=.061)
 elif name=='Sita':
  shut=ease((t-3.46)/.55)*ease((5.5-t)/.55)
  awake=1.-shut
  result.update(Blink=max(shut,blink),LookDown=.12*change,Welcome=.502-.018*change,Squint=.309-.154*change,Smile=.491-.298*change,browInnerUp=.084+.026*change,jawOpen=.061+.002*change,eyeBlinkLeft=.024*awake,eyeBlinkRight=.026*awake,mouthSmileLeft=.084*awake,mouthSmileRight=.071*awake,Notice=.004,Focus=.024,LookLeft=.066*awake,LookUp=.043*awake,cheekSquintRight=.09*awake,cheekSquintLeft=.058*awake,browOuterUpLeft=.044*awake,browOuterUpRight=.067*awake,mouthDimpleRight=.057*awake)
 elif name=='Lakshmana':
  result.update(Welcome=.28-.23*change,Smile=.272-.238*change,Concern=.048+.099*change,LookRight=.24*change,Focus=.16+.098*change,Steady=.16+.24*change,Squint=.335+.172*change,Mouth06=.132*change)
 else:
  result.update(Focus=.24,Steady=.351,Squint=.286+.17*calm,Smile=.055+.33*change,LookUp=.15*(1.-change),LookLeft=.12*change,Concern=.054,Mouth04=.125*change)
 return result

def record(M,name,face):
 source=json.loads(read(fit/(CLIPS[name][0]+'.json')))
 times=np.linspace(0,9.6,97 if name in ('Rama','Lakshmana','Ravana') else 49)
 rig=Skeleton(M)
 samples=[];flight=[];flowers=[];origins=[]
 keys=set()
 for t in times:
  rig.rot=rig.orig.copy()
  for bone,ts in source.items():
   if bone not in rig.rot:continue
   mark=t*(len(ts)-1)/9.6
   i=min(int(mark),len(ts)-2)
   rig.rot[bone]=blend(np.array(ts[i]),np.array(ts[i+1]),mark-i)
  direct(rig,name,t)
  samples.append(rig.rot.copy())
  origins.append(rig.lengths.copy())
  if hasattr(rig,'shot'):flight.append(rig.shot)
  if hasattr(rig,'lotus'):flowers.append(rig.lotus)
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
 if face is not None:
  mesh=M.j['meshes'][M.j['nodes'][face]['mesh']]
  keys=mesh['extras']['targetNames']
  ts=np.unique(np.r_[times,2.73,2.82,2.981,5.74,5.82,5.999,8.62,8.727,8.897])
  weights=np.array([[acting(name,t).get(k,0.) for k in keys] for t in ts])
  mesh['weights']=weights[0].tolist()
  M.track(face,'weights',ts,weights.ravel())
