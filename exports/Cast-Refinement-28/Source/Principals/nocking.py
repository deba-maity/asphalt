"""Articulate the grip and hook in the two moving bow frames."""
import numpy as np
from action import inverse, rotate, grip as curl, quat, norm


def kodanda(rig):
    return getattr(rig.M,'study',None) in ('Rama','RamaForest','LakshmanaForest','Indrajit')


def roll_thumb(rig, degrees):
    # Oppose the thumb to the palm. Roll around the length of each bone
    # without displacing the solved contact point at the distal pad.
    for i,weight in enumerate((.22,.59,1.),1):
        joint = phalanx('thumb',i,'l')
        child = phalanx('thumb',i+1,'l')
        tip,rotation = rig.global_pose(child)
        axis = norm(tip-rig.global_pose(joint)[0])
        rig.worldturn(joint,quat(axis,np.deg2rad(degrees)*weight))
        if i<3:
            rig.orient(child,rotation)


def phalanx(digit, joint, side):
    return f'{digit}_0{joint}' + ('_leaf' if joint==4 else '') + '_' + side


def reach(rig, axis, origin, digit, side, points):
    for i,point in enumerate(points):
        rig.align(phalanx(digit,i+1,side),phalanx(digit,i+2,side),
                  origin+rotate(axis,np.asarray(point)*.001))


def bow_hand(rig, axis, grip, fitted=False):
    # The binding rises 0.103 mm per millimetre along the handle. Solve
    # circles in its local section. Leave the little finger slightly open.
    curl(rig,'l',.68)
    royal = fitted or kodanda(rig)
    for k,digit in enumerate(('index','middle','ring','pinky')):
        for j in range(3):
            key = phalanx(digit,j+1,'l')
            end = phalanx(digit,j+2,'l')
            x,y,z = rotate(inverse(axis),rig.global_pose(key)[0]-grip)
            z -= .103*y
            dy = (.0007,.0001,-.0003,-.0014)[k] - .0006*j
            if royal:
                dy = (.00047,-.00014,.00044,-.00084)[k] - .00043*j
            radius = (.033,.029,.0265)[j] - .00065*k
            if k==3:
                radius += .0016*j
            d = np.hypot(x,z)
            length = np.linalg.norm(rig.lengths[end])
            arc = np.arccos(np.clip((radius**2+d**2+dy**2-length**2)/(2*radius*d),-1,1))
            theta = np.arctan2(z,x) + arc
            target = [radius*np.cos(theta),y+dy,radius*np.sin(theta)+.103*(y+dy)]
            rig.align(key,end,grip+rotate(axis,target))
    # Rest the thumb pad against the side of the middle finger. Leave
    # room over its nail and keep the root clear of the arrow shelf.
    if royal:
        reach(rig,axis,grip,'thumb','l',
              ((-6.,30.,-18.),(-30.,27.,-13.),(-41.4,24.4,18.)))
        roll_thumb(rig,-30.)
    else:
        reach(rig,axis,grip,'thumb','l',
              ((-7,32,-19.5),(-32,24,-18),(-36.5,19,7)))


def draw_hand(rig, axis, nock, draw, high, fitted=False):
    # The string inclines more as the bow flexes. Hold it in the first
    # joint, with one finger above the nock, two below and the pinky clear.
    curl(rig,'r',.58)
    slope = (draw-.222)/.74
    close = fitted or kodanda(rig)
    for k,digit in enumerate(('index','middle','ring')):
        y = (17.4,-17.1,-35.2)[k]
        dz = abs(y)*slope
        if close:
            # Seat the distal pads on the served section of Kodanda. The
            # ring finger follows the changing rake below the nock.
            x,z,tip = ((14.8,10.,11.7),(14.57,10.,10.44),(15.,15.3,10.34-.96*high))[k]
            reach(rig,axis,nock,digit,'r',
                  ((-6.,y,dz+22.),(x,y-.2,dz+z),(tip,y-1.4,dz-12.+k)))
            continue
        reach(rig,axis,nock,digit,'r',
              ((-6.,y,dz+22.),(16.,y-.2,dz+(17. if k==2 else 10.)),(14.-k,y-1.4,dz-12.+k)))
    if close:
        # Fold the little finger towards the palm as the string comes
        # back to rest. Keep the thumb behind the index, beside the jaw.
        reach(rig,axis,nock,'pinky','r',
              ((-13.,-54.,4.+7.*high),(3.,-56.,-11.+6.*high),(-5.,-52.,-26.+4.*high)))
        reach(rig,axis,nock,'thumb','r',
              ((7.,15.,-44.),(32.,18.,-34.),(36.,17.,-8.)))
        return
    reach(rig,axis,nock,'pinky','r',
          ((-12.,-55.,11.),(7.,-56.,-1.),(7.,-56.,-21.)))
    reach(rig,axis,nock,'thumb','r',
          ((5.,21.,-43.),(22.,29.,-24.),(23.,30.,-3.)))
