"""Block the supporting cast against the authored Chapter I scenery.

Rows contain home x/z, facing, occupation and optionally a destination x/z
and a facing there. The paths are compiled once with the quarter map. The
player, both crossing branches and each conversation keep their own space.
"""
from math import atan2, cos, hypot, pi, sin
import random


def distance(x, z, a, b, u, v):
    dx, dz = u-a, v-b
    t = max(0., min(1., ((x-a)*dx+(z-b)*dz)/max(.001, dx*dx+dz*dz)))
    return hypot(x-a-t*dx, z-b-t*dz)


def households(name, district, routes):
    rng = random.Random({'ford': 313, 'city': 49, 'court': 238}[name])
    cast = []
    stalls, avoid = [], []
    for zone in ([name, 'vigil'] if name == 'city' else [name]):
        for leg in routes[zone]:
            for task in leg.get('options', [leg]):
                avoid.append((task['x'], task['z'], 2.1))
    for label, x, z, _, scale, _ in district['items']:
        if label in ('Sweets', 'Silks', 'Pots', 'Leaf', 'Flowers'):
            stalls.append((x,z,label))
        if label in ('Flag', 'Lamp', 'Urn', 'Bed','Fig','Mango'):
            avoid.append((x,z,{'Bed':.56,'Flag':.46,'Lamp':.54,'Urn':.67}.get(label,.79)*scale+.24))
    obstacles = [(a,b,w*.5+.60,h*.5+.60) for a,b,w,h,_ in district['solids']]
    if name == 'ford':
        # Keep both bow ranges empty, including the rotating far target.
        obstacles.append((31,-29,4.17,7.83))
        avoid.extend([(0,65,5.8),(-33,42,3.3),(33,42,3.3),(31,8,3.)])

    def safe(x,z):
        if abs(x)>50 or abs(z)>80 or any(a-1.<z<b+1. for a,b in district['water']):
            return False
        if any(abs(x-a)<w and abs(z-b)<h for a,b,w,h in obstacles):
            return False
        if any(abs(x-a)<d and (x-a)**2+(z-b)**2<d*d for a,b,d in avoid):
            return False
        return True

    def stand(x,z,yaw,role):
        if safe(x,z) and all(hypot(x-a,z-b)>1.09 for a,b,*_ in cast):
            # Avoid two copies of the same person beside one another,
            # especially at the city gate and beside the palace pools.
            occupied = {k for a,b,_,k in cast if hypot(x-a,z-b)<4.36}
            if role in occupied:
                prefer = [6,5,2,0,3,1] if name!='court' else [6,5,3,2,0,4]
                role = next((k for k in prefer if k not in occupied),role)
            cast.append([round(x,2),round(z,2),round(yaw,3),role])

    # Both banks need life, even on the less travelled eastern branch.
    if name == 'ford':
        for sign in [-1,1]:
            for x,z,k in [(30.,46.,1),(35.8,49.,5),(30.4,22.,6),(36.3,21.,2),(17.,45.,1),(12.,-32.,5)]:
                stand(x*sign,z,-sign*1.48,k)
        for x,z,k in [(-3.,59.,5),(3.,52.,1),(26.,13.,2),(-19.,-65.,4),(3.,-69.,4),(-24.8,-43.,1),(27.,-22.,1)]:
            stand(x,z,1.61 if x<0 else -1.57,k)
    elif name == 'court':
        for z in [61.,45.,36.,20.,4.,-9.,-23.,-38.,-49.]:
            for sign in [-1,1]:
                stand(2.66*sign,z+rng.uniform(-1.,1.),-sign*pi/2,rng.choice([0,3,5,6]))
        for x in (-44.,-22.,22.,44.):
            for z in (-48.,-24.,0.,24.,48.):
                stand(x+2.56,z+3.6,-1.45,rng.choice([0,2,4,5,6]))
                stand(x-2.84,z-5.,1.47,rng.choice([0,3,5,6]))
        for x in (-36.,-29.,-14.,-8.):
            stand(x,46.,.0,rng.choice([0,3,5,6]))
    else:
        for x in (-44.,-22.,22.,44.):
            for z in range(-66,78,12):
                sign = rng.choice([-1,1])
                stand(x+2.49*sign,z,-sign*pi/2,rng.choice([1,2,3,5,6]))
        for z in (64,32,-24,-65):
            stand(2.77,z,-1.56,4)
    for x,z,yaw,*_ in district['crowd']:
        near = min(stalls,key=lambda p:hypot(x-p[0],z-p[1]),default=None)
        trade = near and hypot(x-near[0],z-near[1])<3.42
        if trade:
            job = {'Pots':1,'Sweets':0,'Leaf':2,'Flowers':6,'Silks':3}[near[2]]
            yaw = atan2(x-near[0],z-near[1])*.46+yaw*.54
        else:
            job = rng.choice([0,1,2,3,3,5,6] if name!='court' else [0,2,3,4,5,6])
        stand(x,z,yaw,job)

    # Reserve each path as a capsule. No two couriers can stand on the same
    # spot, even when one stops to allow the player through. Prefer the two
    # edges of each road, protecting the whole centre of the main streets.
    schedules = []
    for index, (x,z,yaw,job) in enumerate(cast):
        if job==4 or rng.random()<(.12 if name=='ford' else .24):
            continue
        if name=='ford':
            angle = rng.uniform(0,2*pi)
        else:
            angle = 0 if abs(x-round(x/22)*22)<4 else pi/2
        if rng.random()<.5:
            angle += pi
        best = None
        for turn in (0.,pi,.19,pi-.19,-.19,pi+.19):
            heading = angle+turn
            dx,dz = sin(heading),cos(heading)
            length = 0
            for step in range(1,rng.randint(20,39)):
                d = step*.245
                u,v = x+dx*d,z+dz*d
                if not safe(u,v):
                    break
                if name!='ford':
                    edge = u-round(u/22)*22 if abs(dz)>.9 else v-round(v/24)*24
                    if abs(edge)<1.85:
                        break
                if any(j!=index and abs(u-a)<1.27 and hypot(u-a,v-b)<1.27 for j,(a,b,*_) in enumerate(cast)):
                    break
                if any(distance(u,v,*lane)<1.27 for lane in schedules):
                    break
                length=d
            if length>=2.33 and (not best or length>best[0]):
                best = (length,dx,dz)
        if not best:
            continue
        length,dx,dz=best
        u,v = round(x+dx*length,2),round(z+dz*length,2)
        toward = min(stalls,key=lambda p:hypot(p[0]-u,p[1]-v),default=None)
        face = atan2(toward[0]-u,toward[1]-v) if toward and hypot(toward[0]-u,toward[1]-v)<4.4 else yaw+rng.uniform(-.68,.68)
        schedules.append((x,z,u,v))
        cast[index].extend([u,v,round(face,3)])
    # Where two people work together, let them face each other at
    # the counter. Leave the wardens watching the processional way.
    paired=set()
    for i,person in enumerate(cast):
        x,z,_,kind = person[:4]
        if i in paired or kind==4:
            continue
        choices = [(hypot(x-a,z-b),j) for j,(a,b,_,k,*_) in enumerate(cast)
                   if j!=i and k!=4 and j not in paired and (len(cast[j])==4 or len(person)==4)]
        gap,j = min(choices,default=(99.,0))
        if 1.23<gap<2.69:
            a,b=cast[j][:2]
            if not all(safe(x+(a-x)*t,z+(b-z)*t) for t in (.25,.5,.75)):
                continue
            person[2]=round(atan2(a-x,b-z)+.16,3)
            cast[j][2]=round(atan2(x-a,z-b)-.19,3)
            paired.update((i,j))
    return cast
