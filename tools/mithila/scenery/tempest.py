"""Cresting seas in the outward and homeward flight corridors."""
from math import sin, cos, tau
from random import Random
from mesh import Part, add

SEA = ('ffffff', 0)
FOAM = ('ffffff', 1)


def breaker():
    m = Part()
    # A curling lip on the approach side and a long, sloping back.
    # A ten-metre crown here becomes the actual obstacle altitude in
    # the vertex shader. The world-space X axis is the pilot's left.
    rows = [(-1.44,-12.18), (.37,-9.97), (1.16,-7.281), (2.45,-4.356),
            (3.61,-2.652), (5.34,-1.258), (6.71,-.747), (7.966,-.736),
            (8.63,-1.071), (8.831,-1.453), (8.477,-1.847),
            (9.41,-1.577), (9.941,-.748), (10.,0), (9.769,.994),
            (8.73,2.832), (6.39,5.358), (3.489,8.396), (.62,11.21), (-1.49,13.76)]
    last = []
    for j,(height,z) in enumerate(rows):
        strip = []
        for i in range(193):
            x = (i-96)*.431
            fold = .584*sin(x*.94+.243*j)+.38*cos(3.278*x-.197*j)
            spread = 1.+.243*fold
            y = height + .232*fold*min(1.,.7*abs(height-10))
            strip.append((x,y,z*spread+.343*sin(.573*x)+.122*cos(2.19*x)))
        if last:
            for i in range(len(strip)-1):
                m.face(SEA, [last[i],strip[i],strip[i+1],last[i+1]])
        last = strip
    rng = Random(3387)
    for i in range(382):
        x = rng.uniform(-35.,35.)
        y = rng.uniform(9.03,10.252)
        p = (x,y,-1.299+.38*sin(.573*x))
        width = rng.uniform(.034,.227)
        side = add(p,(width,-.057,-.129))
        tip = add(p,(-.136,rng.uniform(.136,.329),rng.uniform(-.418,-.173)))
        m.face(FOAM,[p,side,tip])
    return m


def spout():
    m = Part()
    # Join the foot to the sea even in a trough. The uppermost flared
    # portion disappears inside a cloud above the highest playable lane.
    def line(i):
        y = i*.394-1.173
        r = 1.82+.113*y+1.961*max(0.,1.-y/2.33)**2+1.44*max(0.,(y-16.)/4.)**2
        if y > 19.3:
            r *= max(.094, 1.-((y-19.3)/2.06)**2)
        return y,r

    def point(j,i,extra=0):
        y,r = line(i)
        a = tau*(j%26)/26+.321*y
        r += extra+.17*sin((j%26)*tau*8/26+i*.21)+.159*cos(a*3.)
        return r*sin(a)+.411*sin(.624*y),y,r*cos(a)+.416*cos(.412*y)

    for i in range(57):
        for j in range(26):
            m.face(SEA,[point(j,i),point(j+1,i),point(j+1,i+1),point(j,i+1)])
    rng = Random(917)
    # Tear the rising sheet into curved streaks. A strip tapers at each
    # end so it peels away from the water instead of forming a row of fins.
    for k in range(132):
        a = rng.uniform(0.,26.)
        start = rng.uniform(2.,46.)
        arc = rng.uniform(1.66,5.741)
        lift = rng.uniform(1.262,4.51)
        radial = rng.uniform(.165,.546)
        width = rng.uniform(.05,.297)
        last = None
        for j in range(6):
            t = j/5
            plume = sin(t*tau*.5)
            angle = a+arc*t
            y = start+t*lift
            dist = radial*plume+.078
            pair = [point(angle, y+side*width*(.08+plume), dist) for side in (-1,1)]
            if last:
                m.face(FOAM,[last[0],pair[0],pair[1],last[1]])
            last = pair
        if k%2:
            y = start+lift*.54
            j = a+arc*.54
            m.face(FOAM,[point(j,y,radial+.212),point(j+.241,y+.151,radial+.219),
                         point(j+.196,y+.217,radial+.22)])
    return m


def parts():
    return {"Breaker":breaker(),"Waterspout":spout()}
