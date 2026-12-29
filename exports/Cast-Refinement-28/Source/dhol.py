"""Two independent palms, a suspended barrel and alternating touch and release."""
from math import pi,sin,cos
import numpy as np
from action import L_GRIP,R_GRIP,euler,grip,inverse,mul,norm,quat,rotate
from gandharva import suspend

# Pivot in chest coordinates, pitch/yaw/bank and separate gesture phases.
SHELL={
    'Ketu':((-.023,-.1895,.3947),(-8.1,-1.7,-.5),.25,1.4),
    'FestivalDrummer':((-.002,-.2124,.3831),(-3.1,-3.9,3.7),.75,1.6),
    'SiegeDrummer':((-.0107,-.2082,.4083),(-3.4,1.2,-2.1),1.3,2.1),
}


def gap(points):
    """Distance along the barrel axis at the two skins and the centre patches, mm."""
    x,y,z=points.T
    size=112.+np.sign(x)*11.
    span=np.hypot(y,z)
    disc=np.maximum(span-size,abs(x)-198.-9.*np.sqrt(np.maximum(0.,1.-(span/size)**2)))
    span=np.hypot(y+2.,z)
    patch=np.maximum(span-size*.45,abs(x)-207.-2.*np.sqrt(np.maximum(0.,1.-(span/(size*.45))**2)))
    return np.minimum(disc,patch)


def palm(rig,side,origin,turn,lift):
    d=1. if side=='l' else -1.
    hand='hand_'+side
    place=np.array([d*(.290+.056*lift),.057+.029*lift,-.12-.017*lift])
    local=mul(euler(24.-8.8*lift,d*(-21.+7.5*lift),d*(-9.+5.8*lift)),
              L_GRIP if side=='l' else R_GRIP)
    wrist=origin+rotate(turn,place)
    facing=mul(turn,local)
    axis=norm(rig.rest['middle_01_'+side][0]-rig.rest[hand][0])
    rig.arm(side,wrist,wrist-.236*rotate(facing,axis))
    rig.orient(hand,mul(facing,rig.rest[hand][1]))
    grip(rig,side,.12)
    for j,digit in enumerate(('index','middle','ring','pinky')):
        curl=(14.68,11.36,15.23,18.4)[j]-3.1*lift
        for i,v in enumerate((curl,3.+lift*7.,2.+lift*6.)):
            key=f'{digit}_0{i+1}_{side}'
            rig.rot[key]=rig.orig[key]
            rig.turn(key,euler(v,0.,(1.5-j)*d*1.56 if i==0 else 0.))
    for i in range(1,4):
        key=f'thumb_0{i}_{side}'
        rig.rot[key]=rig.orig[key]
    axis=rotate(turn,norm(np.array([0.,-.47,1.])))
    rig.worldturn('thumb_01_'+side,quat(axis,-d*np.deg2rad(13.+lift*1.8)))


def carry(rig,r,key,frame,t):
    offset,ang,stagger,delay=SHELL[r['name']]
    a=t*pi/2.6
    position=offset+np.array([.012*sin(a),.004*cos(2.*a),.007*sin(2.*a)])
    local=euler(ang[0]+1.34*sin(a),ang[1]+3.18*cos(a),ang[2]+1.6*sin(2.*a))
    rig.M.barrel[1].append(position)
    rig.M.barrel[2].append(local)
    root,q=rig.global_pose('spine_03')
    rel=mul(q,inverse(rig.rest['spine_03'][1]))
    origin=root+rotate(rel,position)
    tilt=mul(rel,local)
    suspend(rig,origin,tilt)
    for side,phase in [('r',stagger),('l',stagger+delay)]:
        t0=(t-phase)%5.2
        # Let the wrist lead the lift then bring the pads down together.
        away=min(min(abs(t0-v),5.2-abs(t0-v)) for v in (0.,1.55,3.65))
        u=np.clip((away-.031)/.462,0.,1.)
        palm(rig,side,origin,tilt,u*u*(3.-2.*u))
