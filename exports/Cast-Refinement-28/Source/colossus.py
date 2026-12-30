"""The waking giant. A load-bearing grip, split vambraces and the slung chains of his war girdle."""
from action import *
from vesture import skin
from armour import badge,arc
from jewels import colours
from couture import open_sheet

def wrists(M,r):
 from kushti import hands
 skinpr=next(pr for pr in M.j['meshes'][0]['primitives']if M.j['materials'][pr['material']]['name']=='Skin')
 hands(M,skinpr,.243 if r['name']=='Kumbhakarna' else .163)
 old,gold,shine,gem,leather,lining=mats=colours(M,r['gem'],r['skirt'])
 metal=M.material('Forge | plate',tint('4b3938' if r['name']=='Kumbhakarna' else '4d3a2a'),.81,.316)
 black=M.material('Forge | iron',tint('35292c'),.641,.461)
 horn=M.material('Forge | bone',tint('dbc697'),.136,.42)
 g=Metalwork(M)
 if r['name']=='Kumbhakarna':
  from vayu import smooth
  cloth=next(pr for pr in M.j['meshes'][0]['primitives'] if M.j['materials'][pr['material']]['name']=='RoadSaffron')
  at=cloth['attributes']
  p=M.arr(at['POSITION']).copy();f=M.arr(cloth['indices']).reshape(-1,3)
  x,y,z=p.copy().T
  weight=np.clip((y-.356)/.101,0,1)*np.clip((1.016-y)/.183,0,1)
  centre=np.sign(x)*(.126-.088*(y-.41))
  dx=x-centre
  dz=z+.012
  angle=np.arctan2(dx,dz)
  radius=np.maximum(.03,np.hypot(dx,dz))
  phi=angle*10.+6.*y+1.46*np.sin(angle*3.+y*12.)
  wrinkle=.0072*np.sin(phi)+.0051*np.cos(angle*4.-y*49.)+.0027*np.sin(17.*angle-13.*y)
  grow=weight*(.389*radius+wrinkle)*np.clip(abs(x)/.085,0,1)
  p[:,0]+=grow*dx/radius
  p[:,2]+=grow*dz/radius
  p[:,1]+=.0141*np.sin(3.*angle+6.*y)*weight
  M.set(at['POSITION'],p)
  M.set(at['NORMAL'],smooth(p,f,M.arr(at['NORMAL'])))
 for s in [-1.,1.]:
  giant=r['name']=='Kumbhakarna'
  def wrist(u,t,lift=0):
   if giant:
    # Elbow at .515. Clear the flexion crease, then follow the measured
    # taper to the narrow part of the forearm beside the sliding cuff.
    x=.562+.098*u+.004*cos(3.*t+pi*.5)*(1.-u)
    radius=np.interp(u,[0.,.22,.44,.69,1.],[.061,.058,.054,.049,.042])+lift
    return np.array([s*x,1.445+radius*cos(t),radius*sin(t)-.01-.003*u])
   xx=.495+.161*u+.006*cos(3.*t+pi*.5)*(1.-u)
   radius=np.interp(u,[0.,.263,.484,.653,1.],[.067,.069,.065,.059,.045])+lift
   return np.array([s*xx,1.446+radius*cos(t),radius*sin(t)-.006-.007*u])
  ts=np.arange(56)*pi/28
  rows=[(0,1,leather),(.0,.117,metal),(.883,1.,metal),(.273,.703,black),(.189,.254,old),(.751,.848,old)]
  for a,b,mat in rows:
   p=np.array([[wrist(u,t,.0 if mat==leather else .003+.003*sin(pi*(u-a)/(b-a)))for t in ts]for u in np.linspace(a,b,9)])
   g.grid(mat,p,norm(np.cross(np.roll(p,-1,axis=1)-p,np.gradient(p,axis=0)))*s)
   for u in (a,b):g.wire(old if mat!=old else gold,[wrist(u,t,.004)for t in np.linspace(0,2*pi,49)],.00249,8)
  for u in (0.,1.):
   edge=np.array([wrist(u,t,.0046) for t in ts])
   inset=edge.copy()
   blend=.254 if giant else .395
   inset[:,1:]=inset[:,1:]*(1.-blend)+np.array([1.446,-.006-.007*u])*blend
   q=np.stack([edge,(edge+inset)*.5+[s*(u-.5)*.01,.0,.0],inset])
   g.grid(black if giant else leather,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0)))*s*(u*2.-1.))
   g.wire(black,np.vstack([q[2],q[2,0]]),.0053,8)
  for t in np.arange(14)*pi/7:
   for k in [-1,1]:
    arc(g,old,[wrist(u,t+k*.181*sin((u-.261)*pi/.447),.0068)for u in np.linspace(.265,.719,10)],[.0021,.0036,.0021],7,17)
   g.oval(gold,wrist(.49,t,.01),.0061,9,6)
   g.oval(gem,wrist(.49,t,.014),.0039,8,5)
   for u in (.061,.946):g.oval(shine,wrist(u,t,.009),.0031,8,5)
  if r['name']=='Kumbhakarna':
   for t in (-1.96,-1.57,-1.19):
    p=wrist(.212,t,.01)
    g.oval(black,p,[.018,.012,.012])
    arc(g,horn,[p,p+[-.012*s,.014*cos(t),.014*sin(t)],p+[-.031*s,.028*cos(t),.028*sin(t)]],[.008,.006,.00032])
 def sleeve(q,bones):
  L=q[:,0]>0
  j=np.zeros((len(q),4),dtype='<u2')
  j[:,0]=np.where(L,bones['lowerarm_l'],bones['lowerarm_r'])
  w=np.zeros_like(j,dtype=float);w[:,0]=1.
  return j,w
 skin(M,g,'Split iron bracers',sleeve)
 if r['name']=='Kumbhakarna':
  gauntlets(M,mats,metal,black,horn)

def gauntlets(M,mats,metal,black,horn):
 # The forearm tapers to the true wrist joint at x=.719. A sliding
 # cuff at x=.704 sits below the shorter hinged shell on the hand.
 old,gold,shine,gem,leather,lining=mats
 g=Metalwork(M)
 for s in [-1.,1.]:
  def wrap(u,t,d=0.):
   a=.647+.073*u
   y=1.445+(.042-.009*u+d)*cos(t)
   z=-.011+(.047-.005*u+d)*sin(t)
   return np.array([s*a,y,z])
  for l,h,mat,d in [(0,1.,leather,.0),(.104,.801,black,.001),(.73,.887,metal,.002),(.204,.343,metal,.003)]:
   ts=np.arange(44)*pi/22
   grid=np.array([[wrap(u,t,d)for t in ts]for u in np.linspace(l,h,7)])
   g.grid(mat,grid,norm(np.cross(np.roll(grid,-1,axis=1)-grid,np.gradient(grid,axis=0)))*s)
   for u in [l,h]:
    g.wire(old if mat!=metal else gold,[wrap(u,t,d)for t in np.linspace(0.,2*pi,59)],.0023,6)
  for t in np.arange(18)*pi/9:
   g.oval(old,wrap(.526,t,.003),.005,10,6)
   g.oval(shine,wrap(.526,t,.005),.0029,9,5)
  def shell(u,v,h=0.):
   # An arched saddle, narrower at the wrist and scalloped behind knuckles
   x=.708+.108*u-.009*u*v*v
   z=-.012+(.035+.012*u)*v
   y=1.479-.021*u-.028*v*v+.0041*sin(pi*u)+h
   return np.array([s*x,y,z])
  for i in range(4):
   a=.242*i
   b=min(a+.321,1.)
   # three rolled rims on the back, with a shorter scallop over each finger
   def plate(u,v):
    return shell(a+(b-a)*u,v,.002+.0038*sin(pi*u)+i*.0005)
   open_sheet(g,metal if i!=3 else black,[[plate(u,v) for v in np.linspace(-1,1,18)]for u in np.linspace(0,1,9)])
   g.wire(old,[plate(.0,t)for t in np.linspace(-1.,1.,29)],.0036,7)
   g.wire(gold,[plate(.91,t)for t in np.linspace(-1.,1.,29)],.0025,7)
   for t in [-1.,1.]:
    g.wire(old,[plate(u,t) for u in np.linspace(0.,1.,13)],.0033,6)
    g.oval(shine,plate(.47,.811*t),.0039,9,6)
   g.oval(old,plate(.464,.0),[.012,.0037,.009],12,7)
   g.oval(gem,plate(.464,.0)+[0,.003,.0],[.007,.003,.0046],12,7)
  for j in range(4):
   v=(j-1.5)*.48
   p=shell(.861,v,.002)
   # Blunt studs sit behind each knuckle, leaving the joints free to flex.
   g.oval(metal,p,[.015,.009,.011],16,9)
   g.oval(old,p+[0,.006,0],[.009,.005,.007],12,8)
   g.oval(horn,p+[0,.009,0],[.005,.004,.004],12,8)
 def hinge(q,bones):
  l=q[:,0]>0.
  j=np.zeros((len(q),4),dtype='<u2')
  j[:,0]=np.where(l,bones['lowerarm_l'],bones['lowerarm_r'])
  j[:,1]=np.where(l,bones['hand_l'],bones['hand_r'])
  w=np.zeros_like(j,dtype=float)
  w[:,1]=np.clip((abs(q[:,0])-.697)/.022,0.,1.)
  w[:,0]=1.-w[:,1]
  return j,w
 skin(M,g,'Sliding wrist hinges and knuckle scales',hinge)

def chain(g,mats,chest,plate):
 old,gold,light,gem,leather,edge=mats
 for y in [.126,.256,.35]:
  for t in np.linspace(-1.32,1.32,15):
   p=chest(t,y,.015)
   g.oval(old,p,.0059,10,7)
   g.oval(light,chest(t,y,.019),.003,7,5)
 for side in [-1.,1.]:
  for j in range(2):
   pts=[]
   for u in np.linspace(0,1,25):
    a=side*(.071+1.22*u)
    h=.224+.151*u-(.13-.034*j)*sin(pi*u)+j*.074
    pts.append(chest(a,h,.02+.018*sin(pi*u)))
   for i,p in enumerate(pts):
    ax=norm(pts[min(i+1,24)]-pts[max(i-1,0)])
    across=norm(np.cross(ax,[0.,1.,0.]))
    up=norm(np.cross(across,ax))
    rot=.36+1.37*(i%2)
    g.wire(old if i%2 else gold,[p+.0118*ax*cos(t)+.0062*(across*cos(rot)+up*sin(rot))*sin(t)for t in np.linspace(0,pi*2,15)],.00244,6)
   g.oval(old,pts[-1],.012)
 for u in (.207,.367):
  g.oval(plate,chest(0,u,.023),[.017,.021,.012])
  g.oval(gem,chest(0,u,.033),[.009,.014,.009])
 for j in [-1.,1.]:
  pts=[chest(j*t,u,.021)for t,u in ((.016,.137),(.147,.299),(.097,.411),(.03,.509))]
  arc(g,old,pts,[.009,.012,.009,.014])
 badge(g,mats,chest(0.,.268,.045),.034,'bull')

def mass(p):
 # Bring the triceps into the shoulder plate and soften the transition
 # between the humerus and the elbow above the heavy iron cuff.
 from Principals.proportions import ramp
 x,y,z=p.T
 u=abs(x)
 zone=ramp(y,1.21,1.334)
 arm=ramp(u,.246,.337)*(1.-ramp(u,.421,.512))
 point=np.exp(-((u-.482)/.033)**2)
 fore=np.exp(-((u-.521)/.035)**2)
 depth=(z+.01)*(.061*arm+.044*point)
 depth+=(.0091*point-.0074*fore)*(1.-ramp(z,-.041,.003))
 height=(y-1.445)*(.109*arm+.066*point)-.0038*arm
 return zone[:,None]*np.stack([0.*x,height,depth],1)

def joint_field(p):
 from Principals.proportions import ramp
 x,y,z=p.T
 u=abs(x)
 elbow=ramp(y,1.313,1.365)*(1.-ramp(abs(u-.502),.018,.068))
 return .227*elbow

def waist(M):
 # Attach pleats to the belt progressively from mid-thigh. The cloth
 # must remain below the nine hip plates as the giant bends his knees.
 from Principals.proportions import ramp
 sk=M.j['skins'][0]
 hip,left,right=[sk['joints'].index(M.nameid(k)) for k in ('pelvis','thigh_l','thigh_r')]
 for pr in M.j['meshes'][0]['primitives']:
  if M.j['materials'][pr['material']]['name'] not in ('RoadSaffron','RoadJourneyBrocade'):continue
  a=pr['attributes']
  v,j,w=[M.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
  x,y,z=v.T
  fall=ramp(y,.505,.653)*ramp(z,-.22,-.067)
  rows=np.flatnonzero(fall>0.)
  weight=np.zeros((len(rows),len(sk['joints'])))
  np.add.at(weight,(np.arange(len(rows))[:,None],j[rows]),w[rows])
  weight*=1.-fall[rows,None]
  u=np.clip((y[rows]-.581)/.37,0.,1.)
  lift=u*(.587+.413*u*(3.-2.*u))
  l=ramp(x[rows],-.071,.071)
  weight[:,hip]+=fall[rows]*lift
  weight[:,left]+=fall[rows]*(1.-lift)*l
  weight[:,right]+=fall[rows]*(1.-lift)*(1.-l)
  ids=np.argsort(-weight,axis=1)[:,:4]
  keep=np.take_along_axis(weight,ids,axis=1)
  w[rows]=keep/keep.sum(1,keepdims=True)
  j[rows]=ids
  M.set(a['WEIGHTS_0'],w)
  M.set(a['JOINTS_0'],j)

def giant(M,frame):
 from Principals.proportions import sculpt,chest_and_elbow
 body=M.j['meshes'][0]['primitives'][0]
 sculpt(M,body,mass)
 chest_and_elbow(M,body,surface=joint_field)
 from Principals.field_arm import ease_joint,HEAVY
 ease_joint(M,body,HEAVY)
 waist(M)
 from Principals.radius import setup
 setup(M,soften_web=True)
 M.sword=True
 M.shaft_offset=np.array([-.086,-.052,-.0064])
 M.handle_radius=.02435
 M.knuckle_fit={'r':(.008,.008,.006)}
 M.thumb_fit={'r':np.array([[28.,44.,-39.],[43.,30.,-18.],[44.,1.,10.]])*.001}
 # The campaign scale is deliberately much wider across the back. Fit
 # the mounted face, beard and horns together in the skull's own axes.
 node=M.j['nodes'][frame]
 basis=np.array(node['matrix']).reshape(4,4).T
 from nape import FIT
 basis=basis@np.diag([*FIT,1.])
 node['matrix']=basis.T.ravel().tolist()

def weight(rig,r,t):
 # Turn slowly from a crouched listening stance to a lowered, forward guard.
 a=t*pi/2.6
 phase=.5-.5*cos(a)
 from Principals.mudra import hilt
 if r['name']=='Kumbhakarna':
  for side in 'lr':
   rig.shift('calf_'+side,[0,.01865,0])
   rig.orient('foot_'+side,mul(euler(-11.53,(16 if side=='l' else -16)-6,0.),rig.rest['foot_'+side][1]))
  rig.shift('neck_01',[0,.013,-.002])
  rig.worldturn('spine_01',euler(2.+2.86*phase,-7.+14.*phase,-1.8))
  rig.worldturn('spine_03',euler(1.4+1.7*phase,3.*sin(a),.88))
  rig.orient('Head',mul(euler(7.6+5.81*phase,10.4-24.*phase,-2.3-.78*phase),rig.rest['Head'][1]))
  rig.arm('l',[.379+.016*phase,1.017+.146*phase,.127+.18*phase],[.495,1.018,-.088])
  # Lower arm hangs heavy on the first beat. Reach forward with relaxed
  # fingers as the gaze descends. No sideways bend at the wrist.
  direction=norm(rig.global_pose('hand_l')[0]-rig.global_pose('lowerarm_l')[0])
  base=mul(euler(5.,-81.,-7.),euler(11.-7.*phase,0.,0.))
  left=mul(rotation(rotate(base,xyz[0]),norm(direction+[.067,-.131,.012])),base)
  rig.orient('hand_l',mul(left,rig.rest['hand_l'][1]))
  grip(rig,'l',.792-.419*phase)
  for j,key in enumerate(('index','middle','ring','pinky')):
   rig.turn(key+'_01_l',euler((j-1)*5.01,3.36*(1.65-j),1.3))
  # Keep enough bend at the elbow to carry the haft through the turn.
  axis=euler(9.-12.*phase-1.41*sin(a),-20.+1.8*phase+1.31*sin(a),5.+3.*phase)
  right=[-.453-.013*phase,1.216+.071*phase,.338+.04*phase]
  cuff=mul(axis,R_GRIP)
  rig.arm('r',np.array(right)-rotate(cuff,hilt(rig.M)),[-.616,1.003,.016])
  rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
