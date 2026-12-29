"""Shouldering and hand placement for the southern porters."""
from math import cos, pi, sin

import numpy as np

from action import euler, grip, mul, rotate
from causeway import set_hand
from vanara_pectoral import roll


def posture(rig,name,lift,sway):
    rig.shift('neck_01',[.0,-.011,.003])
    rig.shift('Head',[.0,-.005,.002])
    if name=='Dadhimukha':
        # The elder shelters the vessel, then looks toward an arrival on his right.
        rig.worldturn('spine_03',euler(-3.1-4.2*lift,6.21-11.9*lift,-1.3+1.7*sway))
        return 7.3-13.6*lift,-7.8-18.4*lift+3.63*sway,3.1-5.8*lift
    if name=='Gandhamadana':
        # Lean back to bring the ridge stone up to the lower ribs.
        rig.worldturn('spine_03',euler(-4.6-5.7*lift,13.6+8.7*lift,-3.+4.9*lift))
        return 2.78-5.9*lift,9.81+13.8*lift-3.2*sway,-2.3+.87*sway
    # Turn in toward the next course of the causeway.
    rig.worldturn('spine_03',euler(-4.2+5.1*lift,8.81+12.3*lift,1.61+3.11*lift))
    return 1.17+12.4*lift,6.93+14.4*lift+1.8*sway,.87+3.23*sway


def guide(centre,tilt,wrist,cuff,d):
    """Prefer an elbow just outside the forearm line of the flat hand."""
    return centre+rotate(tilt,wrist-rotate(cuff,[.204*d,.0,.0]))+[.021*d,-.031,.0]


def support(rig,side,d,wrist,cuff,centre,tilt,frame,t,offset=(.0,.0,.0)):
    """Rest a flat base on the finger pads, with the thumb alongside."""
    pole = guide(centre,tilt,wrist,cuff,d)+offset
    set_hand(rig,side,pole,wrist,cuff,centre,tilt,frame,t)
    grip(rig,side,.015)
    curves = ((9.,2.,1.),(4.,1.,1.),(8.56,2.8,1.7),(11.,1.,1.))
    for i,finger in enumerate(('index','middle','ring','pinky')):
        for j,bend in enumerate(curves[i]):
            bone = finger+'_0'+str(j+1)+'_'+side
            rig.rot[bone] = rig.orig[bone]
            rig.turn(bone,euler(bend,.0,d*(5.,1.,-2.,-4.)[i] if not j else .0))
    thumb = [[.0346,.0078,.0664],[.0695,-.0006,.0862],[.1057,-.0053,.0991]]
    if side=='r':
        thumb = [[.0367,.004,.0608],[.0617,-.0072,.0726],[.1083,-.0019,.0691]]
    for j,p in enumerate(thumb):
        node = 'thumb_0'+str(j+1)+'_'+side
        target = 'thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+side
        point = wrist+rotate(cuff,np.array(p)*[d,1.,1.])
        rig.align(node,target,centre+rotate(tilt,point))


def keeper(rig,frame,t):
    """Carry the lidded jar by its left handle, steadying the foot from below."""
    from action import L_GRIP
    from causeway import grasp
    from honey import HANDLE
    from kushti import hilt
    phase = pi*t/2.6
    lift = .5-.5*cos(phase)
    sway = sin(phase)
    centre = np.array([.01-.026*lift,1.326+.017*lift,.338+.013*lift])
    tilt = euler(-1.4*lift+.87*sway,3.81-7.42*lift,-1.3+1.74*lift)
    support(rig,'r',-1.,np.array([-.136,-.15535,-.088]),euler(1.7,-46.,182.65),
            centre,tilt,frame,t,(-.063,.0,.043))
    shaft = np.array([HANDLE,.0,.0])
    yaw = euler(.0,-39.8)
    cuff = mul(yaw,L_GRIP)
    wrist = shaft-rotate(cuff,hilt(rig.M)*[-1.,1.,1.])
    set_hand(rig,'l',guide(centre,tilt,wrist,cuff,1.),wrist,cuff,centre,tilt,frame,t)
    grasp(rig,'l',1.,centre+rotate(tilt,shaft),mul(tilt,yaw))
    roll(rig,'l',8.1-5.6*lift)
    roll(rig,'r',-54.8-12.3*lift)
