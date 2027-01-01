"""Beds, escarpments and support faces for the southern search.

All heights at the leading edge are measured down from the actor's
standing plane. The same cap fits the isolated spurs and the high ledge
beside the handline. The former river is less steep at the outer edges.
"""
from math import cos, sin, tau, copysign
from random import Random
from mesh import Part, add, sub, mul, tint
from coast import spur
from rivers import stone
from contact import contact


def joint(m, paint, low, high, a, b):
    for k in range(len(low)):
        m.face(tint(paint, .95+.106*cos(1.31*k)), [low[k-1],low[k],high[k],high[k-1]],
               shade=(a,a,b,b))


def terrace(low=False):
    """In plan a rounded rectangle like the original cliff. Keep a flat
    and uninterrupted area for the whole launch square and both grips."""
    m = Part()
    r = Random(47184 if low else 42381)
    count = 36
    shape = []
    for j in range(count):
        a = tau*(j+r.uniform(-.14,.14))/count
        x = copysign(abs(sin(a))**.564,sin(a))
        z = copysign(abs(cos(a))**.564,cos(a))
        shape.append((x,z,r.uniform(-.092,.077),r.uniform(-.167,.118)))
    sand = ('c69762',2)
    pale = ('d5aa7b',1)
    wall = ('ad7758',0)
    dark = ('835948',0)
    cap = ('c19267',1)
    rows = [(-1.116,1.294,.45,dark),(-.783,1.236,.638,wall),(-.421,1.176,.791,sand),
            (-.211,1.123,.895,sand),(-.074,1.083,1.,sand),(.0,1.033,1.,sand)] if low else [
            (-1.143,1.346,.436,dark),(-.946,1.211,.55,wall),(-.793,1.104,.73,wall),
            (-.675,1.026,.734,wall),(-.648,.992,.711,dark),(-.617,1.121,.676,dark),
            (-.544,1.046,.823,wall),(-.423,1.018,.856,wall),(-.367,1.039,.729,dark),
            (-.331,1.073,.947,wall),(-.232,1.016,.743,wall),(-.189,.973,.612,dark),
            (-.126,1.071,.866,wall),(-.103,1.102,.951,pale),(-.047,1.073,.886,wall),
            (-.013,1.054,.996,pale),(.0,1.018,1.,cap)]
    for j,(level,radius,value,paint) in enumerate(rows):
        ring = []
        for i,(x,z,jut,fold) in enumerate(shape):
            fall = min(1.,-level*2.52)
            joint_cut = sin(3.83*x-1.75*z+5.43*level)+.517*sin(11.43*x+5.234*z-6.89*level)
            rim = radius+fall*(.42*jut+.064*joint_cut)+.009*cos(i*8.214)
            y = level+(.13*fold+.036*sin(x*3.17+z*4.217+level*3.14))*fall
            ring.append((x*rim,y,z*rim))
        if j:joint(m,paint,previous,ring,lo,value)
        previous,lo = ring,value
    for i in range(count):
        m.face(sand if low else cap,[(.0,.0,.0),ring[i-1],ring[i]],shade=(1.,.968,.966))
    if not low:
        # Detached fractured faces merge with the lower wall, leaving an
        # exposed band beneath the cap even where two ledges meet.
        for j in range(7):
            with m.place(yaw=tau*j/7+.143):
                spur(m,r,(.0,-1.131,1.059),(.29,.267),.574+.326*sin(2.711*j),wall,count=6)
    return m


def span(bed, shaded=False):
    """A straight section centred at z=0, half length 1 and width 2m.
    For the wash, the hard floor is exactly level until the sloped edge.
    The links on each cliff have an exposed, irregular broken underside."""
    m = Part()
    wall = ('a57454',0)
    cap = ('c49467',1)
    earth = tint(('cc9767',2),.865) if shaded else ('cc9767',2)
    dims = [(-1.277,-1.571),(-1.196,-.943),(-1.133,-.648),(-1.,-.166),(-.921,0.),
            (-.53,0.),(0.,0.),(.531,0.),(.921,.0),(1.,-.163),(1.143,-.714),(1.283,-1.57)] if bed else [
            (-1.011,-1.),(-1.106,-.551),(-1.046,-.118),(-1.,0.),(-.532,0.),(0.,0.),
            (.513,0.),(1.,0.),(1.086,-.146),(1.127,-.578),(1.,-1.)]
    last = []
    for j in range(15):
        z = (j-7)/7
        row = []
        for k,(x,y) in enumerate(dims):
            depth = .179*sin(j*1.471+k*1.846)+.096*cos(k*1.537+j*.717)
            tilt = .049*sin(j*1.328+k*1.769)
            extent = max(0.,abs(x)-.821)
            if bed and j in (0,14):tilt = depth = .0
            u = x*(1.+extent*tilt)
            v = y*(1.+depth)
            if not bed and y==0.:v = -.027*abs(z)**8
            row.append((u,v,z))
        if last:
            for i in range(1,len(row)):
                a,b = row[i-1],row[i]
                paint = earth if bed else cap if a[1]>-.161 and b[1]>-.161 else wall
                light = [.97+.341*p[1] for p in (a,b,last[i],last[i-1])]
                m.face(paint,[a,b,last[i],last[i-1]],shade=light)
            if not bed:
                m.face(wall,[row[0],last[0],last[-1],row[-1]],shade=(.41,.54,.454,.463))
        last = row
    return m


def outcrop():
    m = Part()
    r = Random(1674)
    for i in range(4):
        a = i*tau/3+.42
        at = (.0,-.36,.0) if not i else (.467*sin(a),-.281,.489*cos(a))
        width = .755 if not i else .537
        h = 1.46 if not i else .767+.23*cos(4.326*i)
        spur(m,r,at,(width,width*.933),h,('ae7e57',0),top=('c79963',1),count=7)
    return m


def pebble():
    m = Part()
    stone(m,Random(81832),(0,0,0),(1.,.71,.911),5)
    return m


def timber():
    """The original pick-up point is 3.244 m from the pivot, with a
    quarter-metre grip radius. Leave the bark clear around this handhold."""
    m = Part()
    cut = ('deb47b',0)
    bark = ('68462f',3)
    bark1 = ('855c39',3)
    last = []
    for j in range(25):
        t = j/24
        ring = []
        for k in range(18):
            a = k*tau/18
            r = (.368-.139*t)*(.969+.027*sin(2.147*k)+.033*cos(k*2.76+j*.427))
            x = -4.117*t+.031*sin(2.216*k+t)
            y = r*sin(a)+.049*sin(4.375*t)
            z = r*cos(a)+.062*sin(4.*t)
            ring.append((x,y,z))
        if last:
            for k in range(18):
                m.face(bark if k%3 else bark1,[last[k-1],last[k],ring[k],ring[k-1]],
                       uv=[(k*.087,(j-1)*.081),((k+1)*.087,(j-1)*.081),
                           ((k+1)*.087,j*.081),(k*.087,j*.081)])
        if j in (0,24):
            pivot = (-4.117*t,.0,.0)
            for k in range(18):
                m.face(cut,[pivot,ring[k-1],ring[k]],reverse=j==0)
                for radius in (.34,.58,.834):
                    p = add(pivot,mul(sub(ring[k-1],pivot),radius))
                    q = add(pivot,mul(sub(ring[k],pivot),radius))
                    m.branch(bark1,p,q,.008,sides=3)
        last = ring
    for j in range(5):
        split = (-.671-.437*j,.237,.064*sin(2.41*j))
        twig = add(split,(-.4,.45+.19*cos(j),-.36+.461*sin(j)))
        m.branch(bark,split,twig,.098,.053,7)
        m.branch(bark1,twig,add(twig,(-.214,.387,.164)),.055,.018,5,caps=True)
    return m


def wedges():
    """The snapped trunk rests on two boulders when the party arrives.
    Only the branch and its projected cast rotate during the lift."""
    m, shadow = Part(),Part()
    r = Random(1425)
    for i in range(8):
        t = (i+.5)*.125
        p = (-4.117*t,.0,.062*sin(4.*t))
        w = .712-.184*t
        contact(shadow,p,(.673,w),.574,count=9,solid=.347)
        contact(shadow,(p[0]-.14,-.303,p[2]+.073),(.694,w*.578),.517,count=9)
    for x,h in [(-.261,.155),(-3.961,.224)]:
        stone(m,r,(x,-.034,-.027),(.46,h,.318),9)
        for j in range(8):
            u,v = .519*sin(j*2.481),.468*cos(j*2.481)
            k = .091+.051*sin(j*4.184)
            stone(m,r,(x+u,.0,v),(k*1.232,k*.914,k),5)
    return dict(TimberBed=m, TimberCast=shadow)


def parts():
    return dict(VindhyaShelf=terrace(), DustShelf=terrace(True),
                PillarLink=span(False), DryChannel=span(True), ShadedChannel=span(True,True),
                ClayOutcrop=outcrop(), RiverGravel=pebble(), ThrownLog=timber(), **wedges())
