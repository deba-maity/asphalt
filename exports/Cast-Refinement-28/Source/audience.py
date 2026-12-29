"""Performances for the court. Hands and eyes turn to the partner before the torso."""
from action import *
from raj import PALACE
def listen(rig,r,t):
 who=r['name']
 if who not in PALACE and who!='Matali':return
 a=t*pi/2.6
 phase=.5-.5*cos(a)
 f=sin(a);g=cos(a)
 if who in ('BharataRegent','Bharata','Shatrughna'):
  # Turn from the sternum before moving the hands. The borrowed bow pose
  # cocked the left shoulder ahead of the right even during a formal greeting.
  head=rig.global_pose('Head')[1]
  rig.worldturn('spine_02',euler(0.,11.+1.3*f if who=='BharataRegent' else 7.,1.4))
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
  for hand,s in [('l',1.),('r',-1.)]:
   p=np.array([s*.0218,1.272+.081*phase,.293+.013*f])
   rig.arm(hand,p,[s*(.417+.043*phase),1.025,.029])
   q=mul(euler(25.-17.*phase,0.,0.),euler(0.,180.,s*90.))
   rig.orient('hand_'+hand,mul(q,rig.rest['hand_'+hand][1]))
   grip(rig,hand,.045)
   for j,(h,off) in enumerate([(.041,.038),(.069,.045),(.094,.047)]):
    a1='thumb_0'+str(j+1)+'_'+hand
    b1='thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+hand
    rig.align(a1,b1,p+rotate(q,np.asarray([s*h,-.006,off])))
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
  open_hand('r',[-.304-.035*phase,1.248+.138*phase,.357],[132.,58.,-7.+8*f],.193)
  open_hand('l',[.098,1.126+.026*f,.251],[17.,147.,-14.+7*f],.294)
  rig.worldturn('Head',euler(-4-4*f,-12+7*phase,-2*f))
 elif who=='Dasharatha':
  open_hand('l',[.226+.121*phase,1.206+.122*phase,.29],[151.,-74.,2+11*f],.186)
  open_hand('r',[-.058,1.094+.043*g,.278],[17.,-141.,26.-12*f],.257)
  rig.worldturn('Head',euler(2-4*phase,6.+9*phase,3*f))
 elif who=='Vibhishana':
  open_hand('r',[-.126+.094*phase,1.279+.089*phase,.274],[3.,-155.,-24.-19.*f],.137)
  open_hand('l',[.305,1.077+.044*f,.219],[38.,-53.,-47.],.317)
  rig.worldturn('Head',euler(2+6*phase,17-11*phase,-1.6))
 elif who=='Suparshva':
  open_hand('r',[-.017,1.135+.054*f,.312],[13.,-134.,-4.-7*f],.249)
  open_hand('l',[.129,1.071+.051*f,.327],[152.,142.,-7.],.354)
  rig.worldturn('Head',euler(6.+4*f,-13+4*f,-4))
 elif who=='Matali':
  hold('r',[-.354,1.236+.069*f,.36],[-1.,-11.,-21.-13.*phase])
  open_hand('l',[.152+.057*g,1.274+.069*phase,.363],[4.,-107.,29.],.723)
