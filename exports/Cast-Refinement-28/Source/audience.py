"""Performances for the court. Hands and eyes turn to the partner before the torso."""
from action import *
from raj import PALACE
def listen(rig,r,t):
 who=r['name']
 if who not in PALACE and who!='Matali':return
 a=t*pi/2.6
 phase=.5-.5*cos(a)
 f=sin(a);g=cos(a)
 if who in PALACE:
  # Turn from the sternum before moving the hands. The borrowed bow pose
  # cocked the left shoulder ahead of the right even during a formal greeting.
  head=rig.global_pose('Head')[1]
  turn={'Janaka':5.,'Dasharatha':9.,'Vibhishana':12.,'Suparshva':10.,
        'BharataRegent':11.+1.3*f}.get(who,7.)
  rig.worldturn('spine_02',euler(0.,turn,1.4))
  for side in 'lr':
   key='clavicle_'+side
   rig.rot[key]=blend(rig.orig[key],rig.rot[key],.165)
  rig.orient('Head',head)
 def open_hand(side,target,axis,curl=.153,elbow=None):
  sign=1. if side=='l' else -1.
  pose=euler(*axis)
  wrist=np.array(target)-rotate(pose,[sign*.071,-.007,.0])
  rig.arm(side,wrist,[sign*.483,1.012,.037] if elbow is None else elbow)
  rig.orient('hand_'+side,mul(pose,rig.rest['hand_'+side][1]))
  grip(rig,side,curl)
 def hold(side,target,axis):
  q=mul(euler(*axis),R_GRIP if side=='r' else L_GRIP)
  rig.arm(side,np.array(target)-rotate(q,[-.076 if side=='r' else .076,-.024,-.005]),[-.59 if side=='r' else .463,1.023,.001])
  rig.orient('hand_'+side,mul(q,rig.rest['hand_'+side][1]))
  grip(rig,side,.919)
 if who=='BharataRegent':
  # The regent inclines his palms before lowering his head. Keep the hands
  # touching throughout the bow and line the thumbs up with his sternum.
  from Principals.anjali import palms
  for hand,s in [('l',1.),('r',-1.)]:
   p=[0.,1.284+.081*phase,.293+.013*f]
   palms(rig,hand,p,[s*(.417+.043*phase),1.025,.029],25.-17.*phase)
  rig.worldturn('Head',euler(11*phase+3,1.*g,-1))
 elif who=='Bharata':
  open_hand('l',[.036,1.32+.04*phase,.255],[5.,148.+f*5,32.+6*f],.156,[.371,1.06,.071])
  open_hand('r',[-.297,.897+.007*g,.151],[15.,25.,84.+2*f],.257,[-.381,1.09,-.081])
  rig.worldturn('Head',euler(3-6*phase,-12+8*phase,2*f))
 elif who=='Shatrughna':
  hold('r',[-.318,1.041+.081*phase,.326],[-9.+11*sin(a),-7.-9*phase,32.-24.*phase])
  open_hand('l',[.293,.925+.015*f,.157],[21.,-37.,-62.],.314,[.411,1.074,-.117])
  rig.worldturn('Head',euler(-.5,-17+13*phase,-2*f))
  stance(rig,'Lakshmana',t)
 elif who=='Janaka':
  open_hand('r',[-.325-.061*phase,1.22+.143*phase,.395],[147.,65.,-9.+9*f],.167,[-.45,1.02,.044])
  open_hand('l',[.109,1.131+.024*f,.312],[12.,142.,9.+6*f],.281,[.457,1.027,.063])
  rig.worldturn('Head',euler(-4-4*f,-12+7*phase,-2*f))
 elif who=='Dasharatha':
  open_hand('l',[.268+.117*phase,1.195+.113*phase,.412],[159.,-95.,2+8*f],.155,[.456,1.036,.021])
  open_hand('r',[-.078,1.14+.034*g,.304],[17.,-143.,12.-8*f],.249,[-.432,1.045,.061])
  rig.worldturn('Head',euler(2-4*phase,6.+9*phase,3*f))
 elif who=='Vibhishana':
  open_hand('r',[-.113+.104*phase,1.252+.089*phase,.273],[4.,-143.,-25.-13.*f],.117,[-.386,1.054,.053])
  open_hand('l',[.307,1.005+.023*f,.243],[28.,-49.,-52.],.263,[.38,1.083,-.068])
  rig.worldturn('Head',euler(2+6*phase,17-11*phase,-1.6))
 elif who=='Suparshva':
  open_hand('r',[-.064,1.167+.047*f,.317],[13.,-141.,-7.-7*f],.249,[-.417,1.032,.047])
  open_hand('l',[.164,1.058+.044*f,.343],[151.,-130.,-8.],.322,[.45,1.026,.054])
  rig.worldturn('Head',euler(6.+4*f,-13+4*f,-4))
 elif who=='Matali':
  hold('r',[-.354,1.236+.069*f,.36],[-1.,-11.,-21.-13.*phase])
  open_hand('l',[.152+.057*g,1.274+.069*phase,.363],[4.,-107.,29.],.723)
