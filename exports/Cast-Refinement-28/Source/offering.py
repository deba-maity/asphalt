"""Hands under the lip of a woven basket or metal offering tray."""
from math import pi, sin, cos
import numpy as np
from action import euler, grip, inverse, mul, rotate

BASKET = {'Leaves','Spice','Berries','Basket','Grain'}
BRASS = {'Offering','Lotus','Light','Flame','Rice'}
VESSELS = BASKET|BRASS|{'Terracotta'}
BEARERS = {'Ahalya','Dipika','Shabari','Ruma','Swayamprabha','Mother',
           'Guest01','Guest04','Mala','StallKeeper','Resident','Potter'}


def clearance(points,basket):
    """Rig mm to the metal or wood body, rims and estimated cane envelope."""
    x,y,z = points.T
    rad = np.hypot(x,z)
    top = 48. if basket else 21.
    rows = np.array([[0,-61],[81,-61],[86,-53],[92,-41],[123,-21],[143,0],[154,top]],float)
    r,h = rows.T
    # Distance to the closest segment, with the interior treated as solid.
    u,v = np.diff(r),np.diff(h)
    a,b = rad[:,None]-r[:-1],y[:,None]-h[:-1]
    t = np.clip((a*u+b*v)/(u*u+v*v),0.,1.)
    dist = np.sqrt(((a-t*u)**2+(b-t*v)**2).min(axis=1))
    inside = (rad<=154.)&(y>np.interp(rad,r,h))&(y<=top)
    dist[inside] *= -1.
    if basket:
        # Warp reeds follow each vertical rib, cross-weave ends 7 mm from the lip.
        dist -= np.where(y<42.,6.,3.5)
    foot = np.hypot(rad-83.,y+54.)-4.
    rim = np.hypot(rad-150.,y-top)-5.
    return np.minimum(np.minimum(dist,foot),rim)


def jar_gap(q):
    x,y,z = q.T
    r = np.hypot(x,z)
    levels = [-127.,-116.,-100.,-79.,-51.,-19.,10.,36.,56.,75.,80.,93.,110.,127.,130.,133.]
    outline = [65.,78.,94.,111.,125.,131.,129.,119.,104.,76.,61.,52.,51.,63.,65.,65.]
    radius = np.interp(y,levels,outline)
    gap = np.maximum(r-radius, -127.-y)
    for h,b in [(-119.,77.),(-45.,128.),(-33.,131.),(18.,127.),(26.,125.)]:
        gap = np.minimum(gap, np.hypot(r-b,y-h)-2.4)
    return gap


def place(rig,side,basket,origin,basis,u,jar=False):
    d = 1. if side=='l' else -1.
    # The metacarpals follow the slope of the bowl. The pads curl back up
    # under the foot and the thumb braces the outside of the lip.
    if jar:
        pos = np.array([d*.190,-.079,-.059])
        local = euler(-36.,d*36.,d*204.)
        angles = (14.7,10.,8.7,8.45)
    else:
        pos = np.array([d*.212,-.010 if basket else -.003,-.059])
        local = euler(-24.,d*36.,d*204.)
        angles = (10.32 if basket else 11.6,8.5,7.1,8.52)
    # At the lower metal rim the thumb travels further along the
    # circumference. Folding it down at the root pinches the first web.
    if jar:
        crease = [[.171,-.059,-.010],[.154,-.052,.007],[.13219,-.050,.032]]
    elif basket:
        crease = [[.193,.009,-.011],[.177,.021,.006],[.167 if d<0 else .168,.039,.014]]
    else:
        crease = [[.194,.017,-.011],[.181,.021,.006],[.1594 if d<0 else .1607,.019,.034]]
    return cradle(rig,side,origin,basis,u,pos,local,angles,crease)


def cradle(rig,side,origin,basis,u,pos,local,angles,crease,align=False):
    """Orient the whole wrist first, then place the pads in parcel coordinates."""
    d = 1. if side=='l' else -1.
    wrist = origin+rotate(basis,pos)
    pole=[d*(.384+.033*u),1.021,.021]
    if align:
        # Choose the elbow on the IK circle closest to a straight wrist.
        # Keep the original palm contact and finger spacing fixed.
        from action import norm
        palm=rig.rest['middle_01_'+side][0]-rig.rest['hand_'+side][0]
        pole=wrist-.232*rotate(mul(basis,local),norm(palm))
    rig.arm(side,wrist,pole)
    rig.orient('hand_'+side,mul(mul(basis,local),rig.rest['hand_'+side][1]))
    grip(rig,side,.29)
    for j,digit in enumerate(('index','middle','ring','pinky')):
        curl = angles[j]
        for k,angle in enumerate((curl,11.+j*.6,11.+j*.4)):
            key = f'{digit}_0{k+1}_{side}'
            rig.rot[key] = rig.orig[key]
            rig.turn(key,euler(angle,0.,(1.5-j)*d*1.56 if k==0 else 0.))
    for i,point in enumerate(crease):
        start = f'thumb_0{i+1}_{side}'
        end = f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_'+side
        rig.rot[start] = rig.orig[start]
        rig.align(start,end,origin+rotate(basis,np.array(point)*[d,1.,1.]))
    return pos,local


def carry(rig,r,key,frame,t):
    a = pi*t/2.6
    lift = .5-.5*cos(a)
    lamp = key in ('Light','Flame')
    old = r['grey']
    offer = .081 if lamp else (.048 if key in ('Leaves','Berries') else .024)
    origin = np.array([.011*sin(a),1.151+.082*lift+offer-.027*old,
                       .293+.029*lift+.085*old+(.013 if lamp else .0)])
    tilt = euler((.6 if lamp else 1.9)*sin(a),-3.+5.*sin(a),(.8 if lamp else 2.4)*cos(a))
    jar = key=='Terracotta'
    if jar:
        origin += [.019*cos(a),.056,.005]
        tilt = euler(5.+3.4*sin(a),8.*sin(a),4.*cos(a))
    for side in 'rl':
        point,local = place(rig,side,key in BASKET,origin,tilt,lift,jar)
        if t==0. and side=='r':
            rot = inverse(local)
            rig.M.j['nodes'][frame].update(translation=rotate(rot,-point).tolist(),rotation=rot.tolist())
