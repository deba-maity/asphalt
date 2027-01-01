"""Fractured ice ledges connecting the two Himalayan climbs.

The landing and grip rings remain level. A short cap and a longer stone
shaft let the ice and hanging icicles keep their size as the pass rises.
"""
from math import cos, sin, tau, pi
from random import Random

from alpine import cedar, flower
from herbpeak import dent
from himalayan import GNEISS, SLATE, FIRN, ICE, SNOW, icicles
from mesh import Part, add, mul, tint

GLASS = ('68a7b9',2)
BLUE = ('5492a7',2)
RIME = ('cbeced',2)
FROZEN = ('a2cdd9',2)


def shelf(turn):
    """Clear through the 1.161 m landing and 1.282 m handhold radii."""
    m = Part()
    phase = 3.713 if turn else .716
    rng = Random(71279 if turn else 31719)
    frost = Random(3175 if turn else 8239)
    growth = 2.156 if turn else -2.13
    rings = [(1.383,.0,FIRN),(1.474,-.024,SNOW),(1.574,-.084,RIME),
             (1.616,-.199,FROZEN),(1.473,-.267,BLUE),(1.449,-.317,GNEISS),
             (1.524,-.387,GLASS),(1.532,-.519,ICE),(1.469,-.746,SLATE),
             (1.637,-.841,GNEISS),(1.741,-1.14,SLATE),(1.53,-1.327,ICE),
             (1.57,-1.734,SLATE),(1.706,-2.473,GNEISS)]
    last = []
    count = 41
    for k,(r,y,paint) in enumerate(rings):
        row = []
        for i in range(count):
            a = tau*i/count
            joint = .374*cos(5*a+phase)+.511*sin(9*a+phase)+.33*cos(17*a-.22*k)
            tilt = .655*cos(2*a+phase)+.369*cos(5*a+.914*phase)
            noise = rng.uniform(-.147,.193)
            step = (-y)**.71
            radius = r+joint*(.047+.073*step)+noise*step*.326
            radius = max(1.381,radius)
            # Three irregular lobes break up the summit. One protects a
            # cedar or a flowering ledge, the other two are chipped away.
            crest = .537*max(0.,cos(a-growth))**7
            crest += .336*max(0.,cos(a-growth-2.099))**6
            crest += .469*max(0.,cos(a-growth+1.726))**4
            radius += crest*max(.0,1.-step*.389)*(1.+.319*joint)
            h = y+(-y)*(.138*tilt+.121*joint)+step*noise*.43
            row.append((sin(a)*radius,h,cos(a)*radius))
        for i in range(count):
            if not k:
                m.face(('e2f5fa',9),[(0,0,0),row[i-1],row[i]],shade=(1.,.887,.948))
                # Frost-battered shards rise from the outer shoulders.
                if cos(a-growth)<.719 and sin(4*a+phase)>.361 and frost.random()<.613:
                    d = (sin(a),.0,cos(a))
                    p = add(row[i],mul(d,.013))
                    for n in range(3):
                        direction = add(mul(d,frost.uniform(.387,.847)),(.0,1.,.0))
                        dye = frost.choice((FROZEN,FIRN,ICE,RIME))
                        dent(m,frost,p,direction,frost.uniform(.09,.329),frost.uniform(.077,.139),dye)
                        p = add(p,(.093*cos(a),-.027,-.093*sin(a)))
                continue
            a = tau*i/count
            dye = paint
            cold = sin(4*a+phase)+.863*cos(3*a-.5*phase)+.314*sin(11*a)
            if k>6 and cold>.614:
                dye = [GLASS,FROZEN,RIME,BLUE][(i+3*k)%4] if k in (9,11,12) else ICE
            dark = .546 if k in (5,8,11) else .732
            pale = .991 if k not in (6,9) else .671
            m.face(tint(dye,.943+.063*cos(4*a+.7*phase)),
                   [last[i-1],last[i],row[i],row[i-1]],
                   shade=(pale,pale*.937,dark*.913,dark),reverse=True)
            if k==3 and cold>.163:
                icicles(m,rng,row[i-1],row[i],rng.uniform(.289,.915))
            if k in (8,12) and cold>-.117 and i%2:
                d = (sin(a),.0,cos(a))
                dent(m,rng,row[i],add(mul(d,.373),(.0,-1.,.0)),
                     rng.uniform(.21,.567),rng.uniform(.117,.28),SLATE)
        last = row
    # All tall growth is beyond the catch zone, even on the lee stops.
    if turn:
        for j in range(4):
            a = .14*j+1.891
            p = (1.68*sin(a),-.026,1.68*cos(a))
            flower(m,p,.714+.297*cos(2.631*j),1 if j%2 else 0,a)
    else:
        cedar(m,(-1.431,-.055,-.893),.961,1.737,snow=True,tiers=5)
    return m


def pillar():
    """One steep rock column with snow and ice caught on the broken seams."""
    m = Part()
    rng = Random(51276)
    rings = [(1.389,.0,SLATE),(1.441,-.267,GNEISS),(1.677,-.527,SLATE),
             (1.779,-.816,GNEISS),(1.641,-.893,SLATE),(1.961,-1.144,ICE),
             (2.22,-1.247,FIRN),(2.136,-1.309,GNEISS),(1.889,-1.493,SLATE),
             (2.309,-1.613,SLATE),(2.239,-2.354,GNEISS),(2.468,-2.711,ICE),
             (2.324,-2.919,GNEISS),(2.079,-3.671,SLATE),(2.41,-4.38,SLATE),
             (2.693,-4.883,FIRN),(2.87,-5.67,GNEISS),(3.09,-6.451,SLATE),
             (3.517,-7.436,GNEISS),(4.391,-8.281,GNEISS),(4.372,-10.176,SLATE),
             (5.634,-12.,SLATE)]
    last = []
    count = 29
    for k,(r,y,paint) in enumerate(rings):
        row = []
        depth = min(1.,-y/3)
        for i in range(count):
            a = tau*i/count
            drift = sin(5*a+.381*depth)+.821*cos(9*a)+.529*sin(13*a+y*.187)
            lean = -.163*cos(a+.217*depth)+.12*sin(3*a+k*.186)
            radius = r*(1.+(.047+.074*depth)*drift+rng.uniform(-.036,.037))
            radius += min(1.,-y*.92)*(.453*cos(a)+.494*sin(3*a+.719*depth))
            h = y*(1.+lean/(1.+depth)+rng.uniform(-.013,.017))
            row.append((radius*sin(a),h,radius*cos(a)))
        if last:
            for i in range(count):
                chip = .863+.134*cos(i*5.617)-.07*sin(i*3.441-k*.923)
                dye = paint
                if k<17 and cos(i*1.137)+.33*sin(i*.413)>.759:
                    dye = GLASS if k%3==1 else FROZEN
                shadow = .46 if k in (5,8,12,16) else .643
                m.face(tint(dye,chip),[last[i-1],last[i],row[i],row[i-1]],
                       shade=(.914,.849,shadow,shadow*.916),reverse=True)
        last = row
    return m


def saddle():
    """Interrupted snow shelf between the feet of adjacent formations.

    Local x spans -2..2. The anchored pieces use this basis to reach
    from one shaft to the next while keeping their summits independent.
    """
    m = Part()
    rng = Random(55539)
    last = []
    profile = [(-2.043,-8.876,SLATE),(-1.879,-5.419,GNEISS),(-1.183,-2.861,ICE),
               (-1.226,-2.187,SLATE),(-1.294,-1.261,GNEISS),(-.936,-1.01,SLATE),
               (-.998,-.723,BLUE),(-.83,-.164,RIME),(-.516,-.041,FIRN),
               (-.144,.0,SNOW),(.364,-.148,ICE),(.537,-.143,RIME),
               (.713,-.614,GLASS),(.613,-.842,SLATE),(.917,-1.461,FROZEN),
               (1.18,-1.649,SLATE),(1.187,-2.322,GNEISS),(1.57,-3.147,ICE),
               (1.468,-3.571,SLATE),(1.971,-4.819,GNEISS),(2.731,-9.136,SLATE)]
    for i in range(18):
        u = i/17
        x = -2+4*u
        step = sin(u*pi)
        drift = .173*cos(11*u)+.221*sin(14*u)
        row = []
        for j,(z,y,paint) in enumerate(profile):
            h = y*(1.+.08*cos(j*.641+11*u))-.477*step+.417*drift
            d = z*(.983+.134*sin(9*u+j*.16)+rng.uniform(-.063,.063))+.447*drift
            row.append((x,h,d))
            if last and j:
                low = .597 if j in (4,6,13,17,19) else .804
                m.face(paint,[last[j-1],last[j],row[j],row[j-1]],
                       shade=(low,.94,.896,low*.941))
        last = row
    return m


def spur():
    """Snow avalanches have cut hanging side valleys into either wall."""
    m = Part()
    rng = Random(71269)
    last = []
    profile = [(-5.43,-8.316,SLATE),(-3.016,-4.789,GNEISS),(-2.843,-4.316,ICE),
               (-2.119,-2.761,SLATE),(-2.316,-2.067,GNEISS),(-2.093,-1.983,ICE),
               (-2.217,-1.463,BLUE),(-1.831,-1.219,GLASS),(-1.713,-.677,SLATE),
               (-1.403,-.562,GNEISS),(-1.27,-.236,SLATE),(-1.134,-.164,FIRN),
               (-.643,-.206,SNOW),(-.291,-.148,ICE),(-.114,-.147,FROZEN),
               (.361,.0,ICE),(.88,-.146,RIME),(1.143,-.272,GLASS),
               (1.291,-.587,FROZEN),(1.53,-.86,SLATE),(1.547,-1.314,GNEISS),
               (1.762,-1.513,ICE),(1.741,-1.724,ICE),(1.719,-2.287,GNEISS),
               (2.016,-3.278,SLATE),(2.57,-4.103,SLATE),(3.317,-4.738,FIRN),
               (4.184,-6.418,SLATE),(5.37,-8.723,SLATE)]
    for i in range(38):
        t = i/37.
        dx = 11.*t
        width = .376+.643*t
        bend = (.441*sin(t*19.34)+.317*cos(t*11.219))*(.3+.7*t)
        shoulder = -.547*sin(t*pi)+.117*cos(t*17.83)-.057*sin(42.419*t)
        row = []
        for j,(z,y,paint) in enumerate(profile):
            r = .177*sin(21.13*t+j*.133)+.131*cos(41.*t+j*.116)
            h = y+shoulder+.227*r+rng.uniform(-.026,.033)
            d = z*width*(1.+r)+bend
            p = (dx+.117*cos(j*.419+3*t),h,d)
            row.append(p)
            if last and j:
                dark = .579 if j in (5,8,12,18,23,26) else .836
                damp = sin(13.163*t+j*.17)+.441*cos(22.31*t-j*.43)
                if damp<.176 and j not in (10,11,12,13,14,15):
                    paint = SLATE if j%3==0 else GNEISS
                m.face(tint(paint,.763+.114*cos(t*22.642+j*.317)),
                       [last[j-1],last[j],row[j],row[j-1]],
                       shade=(dark*.917,.853,.918,dark*.866))
            if j in [12,16] and (i in [9,10,16,18,21,22,23,25] if j==12 else i in [12,18,20,29]):
                dent(m,rng,p,(.439,1.,.12),rng.uniform(.261,.614),.411,GNEISS)
        last = row
    return m


def parts():
    return {"GlacierCap":shelf(False),"LeeCap":shelf(True),
            "IcePillar":pillar(),"IceSaddle":saddle(),"FrozenSpur":spur()}
