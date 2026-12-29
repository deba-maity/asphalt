"""The grove elder's invitation and the forest spirit's hooked fingers."""
import numpy as np
from action import grip, euler, mul, rotation, blend, rotate


def reach(rig,side,goal,pole,yaw,roll,turn,align,curl,spread,thumb):
    d = 1 if side=='l' else -1
    hand = 'hand_'+side
    rig.arm(side,goal,pole)
    wrist = rig.global_pose(hand)[0]
    forearm = wrist-rig.global_pose('lowerarm_'+side)[0]
    metacarpal = rig.rest['middle_01_'+side][0]-rig.rest[hand][0]
    q = mul(euler(.0,yaw,roll),euler(turn,.0,.0))
    relax = rotation(rotate(q,metacarpal),forearm)
    q = mul(blend(euler(),relax,align),q)
    rig.orient(hand,mul(q,rig.rest[hand][1]))
    grip(rig,side,.1)
    for i,digit in enumerate(('index','middle','ring','pinky')):
        for j,angle in enumerate(curl):
            bone = digit+'_0'+str(j+1)+'_'+side
            rig.rot[bone] = rig.orig[bone]
            rig.turn(bone,euler(angle*(.82+.138*i),d*spread*(1.5-i) if j==0 else 0.,0.))
    for i,pt in enumerate(thumb):
        joint = 'thumb_0'+str(i+1)+'_'+side
        tip = 'thumb_0'+str(i+2)+('_leaf' if i==2 else '')+'_'+side
        rig.rot[joint] = rig.orig[joint]
        rig.align(joint,tip,wrist+rotate(q,np.asarray(pt)*[d,1,1]*.001))


def offer(rig,u,s):
    reach(rig,'r',[-.134-.082*u,1.199-.071*u,.268+.172*u],[-.395,1.039,-.013],
          105.-13.*u,-12.+6.*u,148.+17.*u,.56,[7.2-5.*u,19.-7.*u+1.6*s,11.6],3.31,
          [(38,-18,41),(60,-33,62),(84,-36,78)])


def rake(rig,u,s):
    # The outer hand opens in anticipation. Leave space between the tips
    # of the long thorns even as the inner two finger joints close.
    thumb = [(36,-19,38),(49,-44,58),(64,-64,49)]
    reach(rig,'l',[.34+.046*s,1.239+.189*u,.35+.081*u],[.565,1.064,.043],
          -99.+11.*s,28.-11.*u,-27.-31.*u,.67,
          [-13.-5.*u,27.+19.*u,13.+7.*u],7.95,thumb)
    reach(rig,'r',[-.339-.023*s,1.341-.182*u,.413-.14*u],[-.528,1.068,.014],
          84.+8.*u,-31.+24.*u,61.-22.*s,.55,
          [-16.+6.*u,56.-12.*u,24.-8.*u],8.67,thumb)
