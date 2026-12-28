"""Performances for the court. Hands and eyes turn to the partner before the torso."""
from action import *
from raj import PALACE
def listen(rig,r,t):
 who=r['name']
 if who not in PALACE and who!='Matali':return
 a=t*pi/2.6
 phase=.5-.5*cos(a)
 f=sin(a);g=cos(a)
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
  # Folded hands, fingertips placed together and wrists parted slightly.
  for hand,s in [('l',1.),('r',-1.)]:
   open_hand(hand,[s*.0169,1.317+.055*phase,.303+.02*f],[-1.2,180.,s*86.65],.023,[.416*s,1.037,.057])
   p=rig.global_pose('hand_'+hand)[0]
   for j,(h,off) in enumerate([(.042,.046),(.072,.049),(.094,.051)]):
    a1='thumb_0'+str(j+1)+'_'+hand
    b1='thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+hand
    rig.align(a1,b1,np.array([s*.015,p[1]+h,p[2]-off]))
  rig.worldturn('Head',euler(11*phase+3,1.*g,-1))
 elif who=='Bharata':
  open_hand('l',[.047,1.31+.055*phase,.239],[4.,148.+f*5,18.+7*f],.09,[.417,1.08,.066])
  open_hand('r',[-.283,.948+.009*g,.048],[15.,25.,84.+2*f],.257)
  rig.worldturn('Head',euler(3-6*phase,-12+8*phase,2*f))
 elif who=='Shatrughna':
  hold('r',[-.318,1.041+.081*phase,.326],[-9.+11*sin(a),-7.-9*phase,32.-24.*phase])
  open_hand('l',[.263,.978+.042*f,.091],[25.,-33.,-66.],.396)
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
