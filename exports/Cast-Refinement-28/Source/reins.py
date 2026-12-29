"""Leather tack. Both loops hang from a swivel at the pommel of the goad."""
from math import pi, cos, sin
import numpy as np
from action import Metalwork, tint, inverse, mul, R_GRIP, euler
from armour import arc
from couture import open_sheet


def craft(m,g,shaft,r,mats):
    bronze,gold,_,stone,_,_=mats
    royal=r['name']=='Matali'
    dyed=m.material('Reins | leather',tint('652719' if royal else '412021'),.051,.68)
    edge=m.material('Reins | welt',tint('ae6142' if royal else '754332'),.047,.72)
    thread=m.material('Flax binding',tint('e3b76e'),.009,.56)
    g.oval(bronze,[.0,-.14,.0],[.024,.018,.024],21,13)
    g.wire(gold,[[.016*cos(a),-.158+.016*sin(a),.0] for a in np.linspace(0.,2.*pi,37)],.0037,9)
    for angle in np.arange(8)*pi/4:
        g.oval(stone,[.023*sin(angle),-.14,.023*cos(angle)],.00373,11,6)
    for j in range(6):
        phi=pi*j/3.
        arc(g,gold,[[.015*sin(phi),.113,.015*cos(phi)],[.018*sin(phi+.45),.166,.018*cos(phi+.45)],
                    [.015*sin(phi+1.07),.228,.015*cos(phi+1.07)]],[.0002,.00264,.0012],8,18)
    g.oval(bronze,[.0,.273,.0],[.022,.024,.022])
    g.oval(stone,[.0,.279,.018],[.009,.014,.006])
    m.tack=[]
    for side in (-1,1):
        pivot=m.node('Harness '+str(side),None,shaft,translation=[.005*side,-.172,.0])
        h=Metalwork(m)
        h.wire(gold,[[0.,.011*sin(a),.011*cos(a)] for a in np.linspace(0.,2.*pi,29)],.0028,8)
        def ribbon(a,w=0.):
            # Narrowed upper bights through a pair of stitched tongue straps.
            u=(1.-cos(a))*.5
            v=sin(a)
            shift=.021*side*u+.011*sin(u*3.4)
            warp=a+.061*side*cos(3.*a)
            return np.array([shift+.083*v*(.29+.89*u)+.0014*w*sin(warp),
                             -.013-(.422+.023*side)*u+.0021*w*cos(warp),
                             side*(.006+.019*u)+.023*v+.0069*w])
        path=np.linspace(.0,2.*pi,113)
        open_sheet(h,dyed,[[ribbon(a,w) for w in (-1.,0.,1.)] for a in path])
        for x in (-1.,1.):
            h.wire(edge,[ribbon(a,x) for a in path],.00121,7)
            for a in path[5:-6:2]:
                h.wire(thread,[ribbon(a,x*.64),ribbon(a+.023,x*.64)],.00049,5)
        h.oval(dyed,[.0,-.018,.005*side],[.009,.026,.013],14,9)
        for y in (-.02,-.033):
            h.wire(gold,[[.01*sin(a),y,.005*side+.014*cos(a)] for a in np.linspace(0,2.*pi,23)],.00261,7)
        h.finish(pivot,'Folded rein')
        m.tack.append((pivot,side,[]))


def swing(rig,t):
    q=rig.global_pose('hand_r')[1]
    rest=rig.rest['hand_r'][1]
    axis=mul(mul(q,inverse(rest)),inverse(R_GRIP))
    for _,side,keys in rig.M.tack:
        a=pi*t/2.6
        lag=euler(1.03*sin(2.*a-.31*side),15.*side+3.2*sin(a),3.9*side+2.1*cos(2.*a-.27*side))
        keys.append(mul(inverse(axis),lag))


def record(m,times):
    for pivot,_,keys in m.tack:
        keys[-1]=keys[0]
        for i in range(1,len(times)):
            if np.dot(keys[i-1],keys[i])<0.:keys[i]*=-1.
        m.j['nodes'][pivot]['rotation']=keys[0].tolist()
        m.track(pivot,'rotation',times,np.array(keys))
