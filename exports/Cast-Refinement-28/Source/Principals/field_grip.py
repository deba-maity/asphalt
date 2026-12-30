"""Calibrate both hands in the field bow, nock and ceremonial stave frames."""
import numpy as np
from action import Skeleton, blend, euler, grip, inverse, mul, norm, rotate, xyz

if __package__:
    from .action import L_GRIP, R_GRIP, LEFT_CENTER
    from .nocking import bow_hand, draw_hand, phalanx, reach
else:
    from action import L_GRIP, R_GRIP, LEFT_CENTER
    from nocking import bow_hand, draw_hand, phalanx, reach

DIGITS = ('index','middle','ring','pinky','thumb')
DRAW = {'low':.28, 'middle':.428, 'high':.577, 'full':.695}


def standing(m):
    """The studio clip may already have its first pose on the nodes."""
    rig = Skeleton(m)
    for node in m.j['nodes']:
        key = node.get('name')
        start = node.get('extras',{})
        if 'standing' in start:
            rig.orig[key] = np.asarray(start['standing'])
        if 'mount' in start:
            rig.lengths[key] = np.asarray(start['mount'])
    rig.rot = rig.orig.copy()
    rig.rest = {key:rig.global_pose(key) for key in rig.names}
    return rig


def wider_grip(rig,side,wrist):
    # The hands are opposed across a thicker ceremonial limb. Reflect the
    # thumb and grip centre together, then meet the wood tangentially.
    sign = 1. if side=='l' else -1.
    at = wrist-np.array([sign*.045,.009,-.079])
    grip(rig,side,.58)
    for k,digit in enumerate(DIGITS[:4]):
        for j in range(3):
            key = phalanx(digit,j+1,side)
            end = phalanx(digit,j+2,side)
            x,y,z = rig.global_pose(key)[0]-at
            dy = .0006-.00054*k-.0005*j
            r = .040-.002*j-.0004*k
            d = max(.0001,np.hypot(x,z))
            length = np.linalg.norm(rig.lengths[end])
            arc = np.arccos(np.clip((r*r+d*d+dy*dy-length*length)/(2*r*d),-1.,1.))
            theta = np.arctan2(z,sign*x)+arc
            rig.align(key,end,at+[sign*r*np.cos(theta),y+dy,r*np.sin(theta)])
    reach(rig,euler(),at,'thumb',side,((-4*sign,31,-33),(-29*sign,29,-26),(-47*sign,21,-4)))


def calibrate(m):
    """Return local deltas. The wrist keeps its independently solved target."""
    rig = standing(m)

    def fingers(side,distance=None,wide=False):
        rig.rot = rig.orig.copy()
        hand = 'hand_'+side
        wrist = rig.rest[hand][0]
        aim = L_GRIP if side=='l' else R_GRIP
        if distance is not None:
            t = np.clip((distance-DRAW['low'])/(DRAW['high']-DRAW['low']),0.,1.)
            high = t*t*(3.-2.*t)
            aim = mul(euler(-5.5*high),R_GRIP)
        rig.orient(hand,mul(aim,rig.rest[hand][1]))
        if wide:
            wider_grip(rig,side,wrist)
        elif side=='l':
            bow_hand(rig,euler(),wrist+rotate(aim,LEFT_CENTER),fitted=True)
        else:
            nock = wrist+rotate(aim,[-.079+.0065*high,-.035,.015])
            draw_hand(rig,euler(),nock,distance,high,fitted=True)
        result = {}
        for digit in DIGITS:
            for j in (1,2,3):
                key = phalanx(digit,j,side)
                q = norm(mul(inverse(rig.orig[key]),rig.rot[key]))
                if wide and digit=='thumb':
                    # A shallower opposition clears the web over the thicker grip.
                    q = blend(euler(),q,.59)
                if q[-1]<0:
                    q = -q
                result[key] = np.round(q,9).tolist()
        return result

    poses = {'bow':fingers('l')}
    for name,distance in DRAW.items():
        poses[name] = fingers('r',distance)
    poses['lift_l'] = fingers('l',wide=True)
    poses['lift_r'] = fingers('r',wide=True)
    return poses


def loose():
    # At the instant the string leaves the fingertips, the back two
    # fingers relax first. The thumb tip is still curled over the string.
    result = {phalanx('thumb',i+1,'r'):euler(*angles) for i,angles in
              enumerate(((8,1,-4),(20,0,1),(67,16,11)))}
    for k,digit in enumerate(DIGITS[:4]):
        for j in range(1,4):
            result[phalanx(digit,j,'r')] = euler(60 if k<2 else 37)
    return result


def samples(m,release=False):
    """Include campaign bow grips in a sword or shield bearer's skin solve."""
    poses = calibrate(m)
    rig = standing(m)
    sk = m.j['skins'][0]
    bind = m.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    result = []
    checks = [('bow',name) for name in DRAW]+[('lift_l','lift_r')]
    if release:
        poses['loose'] = loose()
        checks.append(('bow','loose'))
    for left,right in checks:
        rig.rot = rig.orig.copy()
        for key in (left,right):
            for bone,delta in poses[key].items():
                rig.turn(bone,np.asarray(delta))
        frames = []
        for j in sk['joints']:
            p,q = rig.global_pose(rig.names[j])
            frames.append(np.column_stack([*[rotate(q,u) for u in xyz],p]))
        result.append(np.asarray(frames)@bind)
    return result
