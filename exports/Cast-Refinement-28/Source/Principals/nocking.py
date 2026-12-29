"""Articulate the grip and hook in the two moving bow frames."""
import numpy as np
from action import inverse, rotate, grip as curl


def phalanx(digit, joint, side):
    return f'{digit}_0{joint}' + ('_leaf' if joint==4 else '') + '_' + side


def reach(rig, axis, origin, digit, side, points):
    for i,point in enumerate(points):
        rig.align(phalanx(digit,i+1,side),phalanx(digit,i+2,side),
                  origin+rotate(axis,np.asarray(point)*.001))


def bow_hand(rig, axis, grip):
    # The binding rises 0.103 mm per millimetre along the handle. Solve
    # circles in its local section. Leave the little finger slightly open.
    curl(rig,'l',.68)
    for k,digit in enumerate(('index','middle','ring','pinky')):
        for j in range(3):
            key = phalanx(digit,j+1,'l')
            end = phalanx(digit,j+2,'l')
            x,y,z = rotate(inverse(axis),rig.global_pose(key)[0]-grip)
            z -= .103*y
            dy = (.0007,.0001,-.0003,-.0014)[k] - .0006*j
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
    reach(rig,axis,grip,'thumb','l',
          ((-7,32,-19.5),(-32,24,-18),(-36.5,19,7)))


def draw_hand(rig, axis, nock, draw, high):
    # The string inclines more as the bow flexes. Hold it in the first
    # joint, with one finger above the nock, two below and the pinky clear.
    curl(rig,'r',.58)
    slope = (draw-.222)/.74
    for k,digit in enumerate(('index','middle','ring')):
        y = (17.4,-17.1,-35.2)[k]
        dz = abs(y)*slope
        reach(rig,axis,nock,digit,'r',
              ((-6.,y,dz+22.),(16.,y-.2,dz+(17. if k==2 else 10.)),(14.-k,y-1.4,dz-12.+k)))
    reach(rig,axis,nock,'pinky','r',
          ((-12.,-55.,11.),(7.,-56.,-1.),(7.,-56.,-21.)))
    reach(rig,axis,nock,'thumb','r',
          ((5.,21.,-43.),(22.,29.,-24.),(23.,30.,-3.)))
