"""Gavaya, Sharabha and the cliff scout at a bend of the path."""
from math import pi, cos, sin

import numpy as np

from action import blend, euler, mul, norm, quat, rotate, rotation
from atelier import tint
from garrison import clench
from pavana import ease, open_palm
from royal_pose import hand
from vanara_pectoral import roll
from wares import leaf


def aim(rig,heading,axis,thumb,weight):
    """Set the plane of the fingers relative to the moving head."""
    axis = norm(np.asarray(axis))
    thumb = norm(thumb-axis*(axis@thumb))
    q = rotation([1.,.0,.0],axis)
    q = mul(rotation(rotate(q,[.0,.0,1.]),thumb),q)
    palm = mul(mul(heading,q),rig.rest['hand_l'][1])
    rig.orient('hand_l',blend(rig.global_pose('hand_l')[1],palm,weight))


def cup(rig,heading,axis,lift):
    """Roll the radial edge around the moving forearm before cupping the ear."""
    arm,elbow,wrist = (rig.global_pose(k+'_l')[0] for k in ('upperarm','lowerarm','hand'))
    fore = norm(wrist-elbow)
    natural = norm(np.cross(fore,np.cross(arm-elbow,fore)))
    thumb = rotate(quat(fore,np.deg2rad(-13.4+92.4*lift)),natural)
    plane = open_palm(rig,thumb,'l',1.19,-2.41)
    rig.orient('hand_l',mul(plane,rig.rest['hand_l'][1]))
    aim(rig,heading,axis,[-.911,-.097,.215],.88*ease(lift,.711,.975))


def direction(rig,name,lift,sway):
    rig.shift('neck_01',[.0,-.011,.003])
    rig.shift('Head',[.0,-.005,.002])
    if name=='Sharabha':
        # The gaze and forefinger strike the same diagonal at the end.
        rig.worldturn('spine_03',euler(-5.7-2.4*lift,7.1-11.6*lift,-1.09+2.97*lift))
        hand(rig,'r',[-.374-.212*lift,1.113+.315*lift,.24+.071*lift],
             [-.601,1.131,.026],[.139,.827,.372-.31*lift],.387+.276*lift,
             .359-.13*lift,1.21+3.34*lift,2.7+1.3*lift)
        clench(rig,'r',lift,pointing=True)
        for j,angle in enumerate([2.47,3.61,1.04]):
            k = 'index_0'+str(j+1)+'_r'
            target = mul(rig.orig[k],euler(angle,1.7 if not j else .0,.0))
            rig.rot[k] = blend(rig.rot[k],target,ease(lift,.013,.721))
        hand(rig,'l',[.291+.018*lift,1.09-.052*lift,.204+.006*lift],
             [.432,1.117,-.039],[.19,.406,.811],.463-.178*lift,.321+.19*lift,
             3.16,-2.78)
        roll(rig,'r',-36.3+4.3*lift)
        roll(rig,'l',21.-17.6*lift)
        return 1.9-6.87*lift,-8.11-31.4*lift-4.39*sway,-2.1+1.73*lift

    visor = name=='Gavaya'
    if visor:
        # Search the horizon under the flat of the hand.
        rig.worldturn('spine_03',euler(-4.1-2.3*lift,-2.1-7.36*lift,-1.41+.76*sway))
        face = (1.9-7.33*lift,-3.1-15.4*lift-7.6*sway,1.23-3.8*lift)
    else:
        # Stop, turn an ear toward the valley and listen.
        rig.worldturn('spine_03',euler(-4.9+.81*lift,6.3+4.1*lift,1.1-3.8*lift))
        face = (1.76-4.24*lift,-12.9+24.8*lift-7.4*sway,-1.47-5.13*lift)
    heading = euler(*face)
    centre = rig.global_pose('Head')[0]
    sweep = sin(pi*lift)
    if visor:
        axis = norm(np.array([-.94,.31,.013]))
        rig.worldturn('clavicle_l',euler(.0,-7.73*lift,18.91*lift))
        endpoint = centre+rotate(heading,[.142,.174,.195])
        wrist = np.array([.227,1.182,.301])*(1.-lift)+endpoint*lift
        wrist += [.114*sweep,.073*sweep,.13*sweep]
        pole = np.array([.577,1.141+.309*lift,.142+.019*lift])
        pole += ease(lift,.301,.947)*(endpoint-.21*rotate(heading,axis)+[.043,-.097,.118]-pole)
        hand(rig,'l',wrist,pole,
             [.147,.768-.34*lift,.154-1.11*lift],.354-.289*lift,.42-.307*lift,
             1.9,-3.7)
        aim(rig,heading,axis,[-.18,.107,-1.],ease(lift,.568,.965))
        hand(rig,'r',[-.305-.061*lift,1.062-.018*lift,.199-.036*lift],
             [-.511,1.117,-.171],[.22,.367,.87],.353+.118*lift,.339+.067*lift,
             .46,-3.1)
    else:
        axis = norm(np.array([-.29,.752,-.6]))
        endpoint = centre+rotate(heading,[.187,-.013,.112])
        wrist = np.array([.311,1.154,.266])*(1.-lift)+endpoint*lift
        wrist += [.126*sweep,-.034*sweep,.144*sweep]
        pole = np.array([.539,1.161+.137*lift,.151+.093*lift])
        pole += ease(lift,.391,.931)*(endpoint-.207*rotate(heading,axis)+[.053,-.011,-.007]-pole)
        hand(rig,'l',wrist,pole,
             [-.341-.422*lift,.832-.793*lift,.443],.371-.116*lift,.43-.174*lift,
             .87,-2.41)
        cup(rig,heading,axis,lift)
        hand(rig,'r',[-.291-.056*lift,1.131+.032*lift,.212+.123*lift],
             [-.569,1.047,-.096],[.227,.63,.243],.427-.131*lift,.261+.217*lift,
             .92,-2.16)
    roll(rig,'l',11.7-41.7*lift if visor else 17.9-49.7*lift)
    roll(rig,'r',-39.6-17.7*lift if visor else -27.3-7.7*lift)
    return face


def ribbons(g,circ,silk,edge,gold,mark):
    """Pin the headcloth beside the temple. Carry the two ends behind the ear."""
    tie = circ(-1.46,.67,.017)
    g.oval(edge,tie,[.016,.014,.019],18,12)
    for j in range(6):
        a = pi*j/3.
        loc = tie+[-.008,.012*sin(a),.012*cos(a)]
        g.oval(gold,loc,.0052,10,8)
    g.oval(mark,tie+[-.011,.0,.0],.0098,16,11)
    length = [.234,.187]
    for i,d in enumerate((1.,-1.)):
        u,v = np.meshgrid(np.linspace(.0,1.,46),np.linspace(-1.,1.,14),indexing='ij')
        fall = length[i]*u
        x = -.039*u-.016*sin(pi*.23)-.014*d*u-.011*np.sin(8.3*u+.26*d)
        x += .008-.0041*np.cos(4.*v+2.7*u)
        x *= .37+.63*np.sin(u*.88*pi)
        y = -fall+.012*v*(1.-np.exp(-5.*u))+.008*d*np.sin(7.1*u)
        z = -.087*u-.033*np.sin(u*1.7)+.016*d*u+.016*v*(.47+.53*np.sin(pi*u))
        p = tie+np.stack((x,y,z),2)
        normal = norm(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)))
        both = np.concatenate([p,(p-.0021*normal)[:,::-1]],axis=1)
        g.grid(silk,both,np.concatenate([normal,-normal[:,::-1]],axis=1))
        for k in (0,-1):
            g.wire(gold,p[:,k],.00121,6)
        for k in (-2,-4,-8):
            g.wire(gold,p[k],.00108,6)


def band(g,circ,mats,silk,edge,name):
    M = g.model
    old,gold,light,gem,_,_ = mats
    if name=='Sharabha':
        green = M.material('Green tourmaline',tint('0d452c'),.211,.271)
        rose = M.material('Pink tourmaline',tint('9a3021'),.17,.241)
        for j in range(-15,16):
            t = j*.201
            h = .497+.156*sin(t)
            g.oval(gold,circ(t,h,.007),[.009,.011,.009],15,10)
            g.oval(rose if j%2 else green,circ(t,h,.013),.0061,12,9)
            for d in (-1.,1.):
                p = [circ(t+.197*u,h+d*.273*sin(pi*u),.008) for u in np.linspace(.0,1.,14)]
                g.wire(light,p,.00137,6)
        for j in range(-8,9):
            t = j*.127
            u = abs(j)/8.
            start = circ(t,.617-.14*u,.006)
            top = circ(t*1.43,2.287-1.396*u+.243*(j%2),.016)
            curve = np.array([sin(t),.0,cos(t)])
            leaf(g,gold,start,top,.0127,.003,curve)
            leaf(g,green,start+.0017*curve,top+.0017*curve,.0097,.003,curve)
            g.wire(light,[start,top*.44+start*.56+curve*.0037,top],.00112,6)
            if j%2:
                g.oval(light,top,.0027,10,7)
        centre = circ(.0,.923,.017)
        g.oval(gold,centre,[.019,.023,.0097],18,13)
        g.oval(rose,centre+[.0,.0,.006],[.014,.017,.0087],18,13)
        return
    blue = name=='Gavaya'
    gem = M.material('Turquoise' if blue else 'Moss agate',
                     tint('27a7b7' if blue else '678446'),.207,.25)
    seam = M.material('Twisted cord',tint('729fb1' if blue else 'c2884d'),.043,.537)
    # Offset narrow woven ribbons on the outer face of the rough head wrap.
    for j in range(8):
        h = j*.142
        def station(t,pad):
            return circ(t,h+.139*sin(t)+.159*sin(2.*t+.38*j),pad)
        line = np.linspace(.0,2.*pi,127)
        g.wire(silk,[station(t,.0051)for t in line],.00456,9)
        if j in (0,7):
            g.wire(gold,[station(t,.0081)for t in line],.00187,7)
        elif j in (1,6) or (not blue and j==3):
            g.wire(seam,[station(t,.009)for t in line],.00121,7)
    if blue:
        for i in range(-9,10):
            t = i*.159
            p = circ(t,.427+.172*sin(t),.012)
            g.oval(old,p,.0047,11,8)
            g.oval(gem if i%2 else light,p+[.003*sin(t),.0,.003*cos(t)],.0033,10,7)
        centre = circ(.0,.436,.014)
        g.oval(gold,centre,[.014,.017,.007],17,11)
        g.oval(gem,centre+[.0,.0,.003],[.011,.013,.007],17,11)
    else:
        for i in range(-4,6):
            t = 1.148+i*.137
            for d in (-1.,1.):
                p = [circ(t+.128*u,.488+d*.311*sin(pi*u)+.153*sin(t),.011)
                     for u in np.linspace(0.,1.,11)]
                g.wire(gold,p,.00147,6)
    ribbons(g,circ,silk,edge,gold,gem)
