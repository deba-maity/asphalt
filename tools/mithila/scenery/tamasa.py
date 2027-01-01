"""Tamasa in the last watch. Torch stands at the two river lips and
low tongues of stone and exposed roots between the sleeping camp and the water.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, tint
from riparian import head
from rivers import CANE, FIBRE, OAK, RED, WOOD, binding, creel, rush, stone, tuft

BRONZE = ("b67f43", 5)
LIP = ("fdc777", 4)


def marker():
    m = Part()
    r = Random(32167)
    for j in range(19):
        a = j*2.4
        k = j/19
        size = .353-.19*k
        p = (.835*k*sin(a), -.101-.093*k, .712*k*cos(a))
        stone(m, r, p, (size, size*1.29, size*1.19), 7)
    # Three bindings protect the part of the sal post above high water.
    m.branch(WOOD, (0,-.57,0), (0,1.527,0), .151, .093, 9, caps=True)
    for y, radius in [(.236,.151), (.934,.119), (1.251,.117)]:
        binding(m, 0, 0, y, radius)
    m.profile(RED,0,0,[(.428,.139),(.897,.117)],10)
    for k in range(4):
        with m.place(yaw=k*tau/4):
            m.face(LIP, [(-.073,.667,.139),(0,.503,.138),(.073,.667,.134),(0,.824,.121)])
            m.branch(BRONZE, (.0,1.18,.094), (0,1.53,.237), .036,.019)
    m.profile(BRONZE,0,0,[(1.382,.111),(1.422,.136),(1.458,.118),(1.537,.291),
                          (1.611,.293),(1.615,.253),(1.531,.131)],16)
    m.profile(LIP,0,0,[(1.519,.269),(1.543,.309),(1.554,.296)],16)
    m.profile(LIP,0,0,[(1.596,.297),(1.628,.313),(1.636,.243)],16,flutes=.044)
    m.profile(("482312",0),0,0,[(1.526,.137),(1.572,.213)],16,caps=True)
    for j in range(5):
        a = j*tau/5
        m.branch(FIBRE, (.121*sin(a),1.543,.121*cos(a)),
                 (.147*sin(a),1.636,.147*cos(a)), .023, .019, 5, caps=True)
    return m


def tapers():
    # UV.x drives the flame tip in the existing diya material. Lift the
    # whole mesh at placement time so the five wick feet stay in the oil.
    m = Part()
    for j in range(5):
        a = j*tau/5
        h = .267+.068*cos(a*2)
        with m.place((.147*sin(a),0,.147*cos(a)),a):
            for k, (t, radius) in enumerate([(0,.018),(.214,.049),(.43,.044),(.761,.023),(1,.002)]):
                row = [(radius*cos(i*tau/7)+t*t*.059,h*t,radius*sin(i*tau/7)) for i in range(7)]
                if k:
                    for i in range(7):
                        m.face(LIP,[lo[i],lo[i-1],row[i-1],row[i]],uv=[(low,1)]*2+[(t,1)]*2)
                lo,low = row,t
    return m


def bar(seed, broken):
    """Gravel collected by a snag. The cut bank runs along the X axis."""
    m = Part()
    r = Random(seed)
    head(m, None, (0,0,.0), 2.781, 1.13, .647 if broken else .403, seed)
    for j in range(24):
        p = r.uniform(-2.72,2.72), -.193, r.uniform(-.98,.34)
        size = r.uniform(.082,.377)
        stone(m,r,p,(size,size*(.891+.46*sin(j*1.33)),size*.811),7)
        if j%4==0:
            tuft(m,r,(p[0],-.16,p[2]),1.21-.37*cos(j),11)
        if j%7==1:
            rush(m,p,.991+.217*sin(j*1.58),j,False)
    bark = ("76513c",3)
    p = (-.941,-.264,.12)
    if broken:
        # The remains of a forked trunk, torn apart above the waterline.
        a, b, c = (-.672,.893,-.076),(-.961,1.472,.019),(-1.18,1.711,-.13)
        m.branch(bark,p,a,.397,.227,9)
        m.branch(bark,a,b,.243,.156,8)
        m.branch(OAK,b,c,.157,.03,6,caps=True)
        for j in range(6):
            v = j*2.61
            base = add(b,(.136*sin(v),-.16,.131*cos(v)))
            m.branch(tint(OAK,1.036+.173*sin(j)),base,
                     add(base,(.046-.181*r.random(),.241+.379*r.random(),-.11)), .057,.009,4)
        elbow, end = (.263,1.331,-.183),(1.147,1.468,-.203)
        m.branch(bark,(-.746,.711,-.007),elbow,.175,.092,7)
        m.branch(bark,elbow,end,.103,.03,6,caps=True)
        m.branch(OAK,elbow,(.64,1.771,-.141),.049,.014,5)
        m.branch(OAK,(.78,1.411,-.191),(1.098,1.616,-.29),.03,.009,4)
    for k in range(7):
        start = (-.747,.489 if broken else .157,.036)
        angle = k*2.393
        spread = r.uniform(1.21,2.649)
        width = r.uniform(.073,.141)
        for j in range(1,9):
            t = j/8
            q = (-.747+spread*t*sin(angle)+.096*cos(j+angle),
                 .036+(.53 if broken else .21)*(1-t*t)-.418*t+.092*cos(1.617*j+angle),
                 .047+1.295*t*cos(angle)+.119*sin(j+angle))
            m.branch(bark,start,q,width,.838*width,6)
            if j in (3,5):
                m.branch(bark,q,add(q,(.32*sin(angle),-.317,.336*cos(angle+.97))),width*.73,.011,4)
            start = q
            width *= .843
    return m


def supplies():
    m = Part()
    creel(m,(-.031,0,.016),.716)
    with m.place((.423,0,-.063)):
        m.profile(("c67a48",0),0,0,[(.0,.096),(.113,.163),(.214,.178),
                  (.269,.151),(.313,.061),(.382,.064),(.403,.072),(.409,.051),(.324,.049)],14)
        m.profile(("482313",0),0,0,[(.311,.06),(.33,.056)],12,caps=True)
        m.profile(FIBRE,0,0,[(.167,.175),(.196,.179)],14)
        m.profile(RED,0,0,[(.179,.179),(.191,.18)],14)
        binding(m,0,0,.327,.063,1)
    return m


def fuel():
    m = Part()
    r = Random(6443)
    for k in range(4):
        for i in range(4-k):
            x, y = (i-(3-k)*.5)*.107,.054+k*.087
            lo, hi = -.317+r.uniform(-.037,.037), .31+r.uniform(-.037,.037)
            m.branch(tint(WOOD,1.143+.236*r.random()),(x,y,lo),(x+.006,y+.006,hi),.052,.06,7)
            for z in (lo,hi):
                m.branch(CANE,(x,y,z-.013),(x,y,z+.013),.045,sides=7,caps=True)
    for z in (-.162,.146):
        for i in range(2):
            top = (0,.416,z+.032*i)
            for sign in (-1,1):
                corner = (sign*.236,.042,top[2])
                m.branch(FIBRE,corner,top,.018,sides=5)
                m.branch(FIBRE,corner,(sign*.192,.007,top[2]),.018,sides=5)
    return m


def parts():
    return {"FordLamp":marker(), "FordWicks":tapers(), "SiltBar":bar(327,False),
            "RiverSnag":bar(433,True), "Bedside":supplies(), "FireBundle":fuel()}
