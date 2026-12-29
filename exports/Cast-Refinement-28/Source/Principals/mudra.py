"""Scale a hand about its socket and solve each individual phalanx around a cylindrical shaft."""
from atelier import *
from math import atan2,acos
def hands(M,pr,gain):
 # Change each finger and the palm in bind space, with equivalent changes in
 # the skeleton and inverse binds. The wrist remains at the original socket.
 skin=M.j['skins'][0]
 inv=M.arr(skin['inverseBindMatrices']).copy()
 at=pr['attributes'];q=M.arr(at['POSITION']).copy()
 side_gain=.82*gain
 M.fist=1.+gain
 for side,s in [('l',1.),('r',-1.)]:
  joint=M.nameid('hand_'+side)
  hand=np.linalg.inv(inv[skin['joints'].index(joint)].reshape(4,4).T)[:3,3]
  x=q[:,0]*s
  zone=(x>.596)&(q[:,1]>1.264)
  delta=q[zone]-hand
  k=np.clip((x[zone]-.604)/.117,0,1)
  scale=np.stack([gain*k,side_gain*k,side_gain*k],1)
  q[zone]+=delta*scale
  def stretch(j):
   data=M.j['nodes'][j]
   key=skin['joints'].index(j)
   translation=np.asarray(data['translation'])
   matrix=np.linalg.inv(inv[key].reshape(4,4).T)
   old=matrix[:3,3].copy()
   matrix[:3,3]+=(old-hand)*[gain,side_gain,side_gain]
   offset=matrix[:3,3]-old
   pending.append((j,matrix,offset,translation))
   for child in data.get('children',[]):
    if child in skin['joints']:stretch(child)
  pending=[]
  for child in M.j['nodes'][joint].get('children',[]):
   if child in skin['joints']:stretch(child)
  parents={i:k for k,n in enumerate(M.j['nodes'])for i in n.get('children',[])}
  changed={j:(matrix,delta) for j,matrix,delta,_ in pending}
  changed[joint]=np.linalg.inv(inv[skin['joints'].index(joint)].reshape(4,4).T),np.zeros(3)
  for j,mat,offset,translation in pending:
   par,delta=changed[parents[j]]
   M.j['nodes'][j]['translation']=(translation+par[:3,:3].T@(offset-delta)).tolist()
   inv[skin['joints'].index(j)]=np.linalg.inv(mat).T.flatten()
 M.set(skin['inverseBindMatrices'],inv)
 M.set(at['POSITION'],q)

def hilt(M):
 if hasattr(M,'shaft_offset'):return M.shaft_offset
 if getattr(M,'sword',False):
  return np.array([-.066,-.0355,-.005])*M.fist
 return np.array([-.0715,-.0294,-.005])*M.fist
def tighten(rig,side='r'):
 from action import rotate,inverse,mul,R_GRIP,L_GRIP,grip
 from math import acos,atan2
 M=rig.M
 if not hasattr(M,'fist'):return
 hand='hand_'+side
 origin,q=rig.global_pose(hand)
 rot=mul(q,inverse(rig.rest[hand][1]))
 centre=origin+rotate(rot,hilt(M) if side=='r' else M.shield_offset)
 axis=mul(rot,inverse(R_GRIP if side=='r' else L_GRIP))
 mirror=1. if side=='r' else -1.
 grip(rig,side,.69)
 for i,key in enumerate(['index','middle','ring','pinky']):
  for j in range(3):
   segment=key+'_0'+str(j+1)+'_'+side
   end=key+'_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+side
   x,y,z=rotate(inverse(axis),rig.global_pose(segment)[0]-centre)
   length=np.linalg.norm(rig.lengths[end])
   dist=np.hypot(x,z)
   radius=.0265-.00105*j-.00050*i
   if getattr(M,'sword',False):
    radius=(.0355,.0325,.029)[j]-.00063*i
   radius+=getattr(M,'knuckle_fit',{}).get(side,(0.,0.,0.))[j]
   theta=atan2(z,x)-mirror*acos(np.clip((dist*dist+radius*radius-length**2)/(2.*dist*radius),-1.,1.))
   goal=centre+rotate(axis,[radius*cos(theta),y,radius*sin(theta)])
   rig.align(segment,end,goal)
 targets=getattr(M,'thumb_fit',{}).get(side,[[.022,.036,-.029],[.032,.023,-.013],[.032,.001,.009]])
 for k,point in enumerate(targets):
  goal=np.asarray(point)*[mirror,1.,1.]
  rig.align('thumb_0'+str(k+1)+'_'+side,'thumb_0'+str(k+2)+('_leaf' if k==2 else '')+'_'+side,centre+rotate(axis,goal))

def rings(M,mats):
 from sections import section
 from keyura import fitted
 for side,sign in [('l',1.),('r',-1.)]:
  w=Metalwork(M)
  # A narrow kankan above the palm. The flatter front nestles against the radius.
  wrist='lowerarm_'+side
  cable=section(M,wrist,np.linspace(.191,.205,6),[0.,.0068],.036,.00135)
  for shift,z,mat in [(0.,.00334,0),(.003,.00171,2),(-.003,.00188,1)]:
   path=[cable(t,.197+shift)for t in np.linspace(0.,2*pi,48)]
   w.wire(mats[mat],path,z,8)
  fitted(w,M,wrist,'Cable bangle '+side)
  for finger,band,d in [('index',.0039,.01132),('ring',.00297,.01066)]:
   g=Metalwork(M)
   f=M.attach(finger+'_01_'+side)
   def ellipse(t,lift=0,offset=0):
    return np.array([sign*(.015+offset),-.006+(.01245+lift)*cos(t),(.00044 if finger=='index' else -.0017)+(d+lift)*sin(t)])
   for pad,k,width in [(0.,0,band),(-band*.74,1,.00095),(band*.74,2,.00091)]:
    g.wire(mats[k],[ellipse(t,0,pad) for t in np.linspace(0,2*pi,25)],width,8)
   g.oval(mats[1],ellipse(0,.0035),[band*2.21,.00392,band*1.94],16,8)
   g.oval(mats[3],ellipse(0,.0058),[band*1.58,.00291,band*1.44],16,8)
   g.finish(f,'Royal seal '+finger+side)
