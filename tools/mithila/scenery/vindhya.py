"""Southern route over the Vindhyas, from the survey to the three caves.

Most surfaces are instanced on a metre grid. The top and the middle of
each ledge retain the exact coordinates used for the jump and signal.
The gate and the rescue tree both have local pivots used by the action.
"""
from math import sin, cos, tau, copysign
from random import Random
from mesh import Part, add, sub, mul, tint
from rivers import stone
from coast import spur
from streambed import spray
import gorge
import sandbanks

BASALT = ('776157', 0)
IRON = ('ad7556', 0)
GREY = ('6e655d', 0)
CAP = ('c09268', 1)
SILT = ('c79b71', 2)
WIND = ('ba854e', 2)
SHADE = ('382f31', 0)
DARK = ('131a20', 0)
BARK = ('6d4c32', 3)
BARK_LIGHT = ('8a6749', 3)
WOUND = ('d5a571', 0)
FIG = ('de3422', 0)
REED = ('edbd57', 8)
GREEN = ('6da337', 8)
TIP = ('b6cd48', 8)
OLIVE = ('4a773b', 8)


def lip(m, paint, a, b, lo, hi, flip=False):
    for i in range(len(a)):
        m.face(paint,[a[i-1],a[i],b[i],b[i-1]],shade=(lo,lo,hi,hi),reverse=flip)


def tunnel():
    """A vaulted tunnel, darker chambers and a broken overhanging arch.
    The two raised shoulders join the shells of the other two mouths."""
    m = Part()
    count = 41
    r = Random(48931)
    contour = []
    for i in range(count):
        a = tau*(i+r.uniform(-.213,.213))/count
        x = copysign(abs(sin(a))**.791,sin(a))
        y = copysign(abs(cos(a))**.764,cos(a))
        turn = .101*sin(a*6.+.358)+.062*sin(11.*a)+.083*cos(a*3.146)
        contour.append((x,y,turn,.14*sin(a*2.77)+.06*cos(a*8.117)))
    previous = []
    layers = [
        (-7.471,1.76,2.041,.27,DARK),(-5.264,1.513,2.446,.37,SHADE),
        (-4.564,1.876,2.113,.391,SHADE),(-3.614,1.614,2.124,.427,SHADE),
        (-2.429,2.014,2.541,.562,GREY),(-1.619,1.717,2.241,.648,GREY),
        (-.652,1.817,2.481,.633,BASALT),(-.224,1.711,2.427,.663,BASALT),
        (.143,1.969,2.671,.918,IRON),(.241,2.28,2.91,.951,IRON),
        (.113,2.43,3.19,.737,BASALT),(.396,2.513,3.186,.877,BASALT),
        (.517,2.813,3.43,.963,IRON),(.321,3.13,3.715,.809,IRON),
        (-.306,3.378,4.32,.971,CAP),(-.141,3.823,4.476,.893,BASALT),
        (-1.231,4.024,5.343,.847,IRON),(-2.536,4.42,5.774,.862,CAP),
        (-4.514,4.81,5.563,.963,IRON),(-6.131,5.12,4.375,.891,BASALT)]
    for j,(z,w,h,exposure,paint) in enumerate(layers):
        row = []
        for x,y,turn,ledge in contour:
            crack = sin(5.344*x-3.43*y+.718*j)
            dx = .79*min(1.,max(0.,-z/6.71))**2
            lateral = x*(w+turn+.09*crack)+.14*y+dx
            high = .937+y*(h+ledge+.193*crack+.081*cos(z*4.18+x*7.2))
            depth = z+.584*turn+.571*ledge+.141*crack
            row.append((lateral,high,depth))
        if previous:
            lip(m,paint,previous,row,old,exposure)
        else:
            for i in range(count):
                m.face(DARK,[(.76,1.46,-7.97),row[i-1],row[i]],shade=(.21,.34,.34))
        previous,old = row,exposure
    # Staggered blocks carry the face of the arch back into the ridge.
    for side in (-1,1):
        for j in range(4):
            p = ((2.397+.396*j)*side,-.268,-.037-.397*j)
            spur(m,r,p,(.618+.116*j,.566+.267*j),
                 r.uniform(1.57,3.71)+.613*j,r.choice([IRON,GREY,BASALT]),count=8)
        for j in range(3):
            p = (side*(2.411+.537*j),-1.46,-3.47-.447*j)
            spur(m,r,p,(1.163,1.316),5.39+1.076*j,r.choice([IRON,BASALT]),count=8)
        for j in range(8):
            p = (side*r.uniform(1.712,3.478),-.093,r.uniform(.079,.786))
            stone(m,r,p,(r.uniform(.147,.417),r.uniform(.132,.46),.321),6)
        for j in range(7):
            p = (side*(1.62+.27*sin(2.811*j)),-.29,-.61-j*.771)
            spur(m,r,p,(.513,.683),.666+.473*cos(j*4.131),SHADE,count=5)
    # Groups of angled, tapering teeth rather than a flat lintel.
    for j in range(9):
        x = -1.683+.419*j
        z = -.191-r.uniform(.743,1.277)
        top = 4.12-.27*x*x
        y = 3.066-.173*x*x+.312*sin(j*3.674)
        m.branch(BASALT,(x,top,z),(x+.051,y,z-.047),.183,.052,5,caps=True)
    return m


def wet_stone():
    """A seep that stains the rock beneath the one wet flock."""
    m = Part()
    previous = []
    for j in range(31):
        t = j/30
        z = -3.916+6.841*t
        x = .724*cos(3.245*t)-.483
        width = (1.144+.112*sin(12*t)+.14*cos(37*t))*(1.-.984*t*t*t)
        row = []
        for i in range(9):
            u = (i-4)*.25
            y = .008+.003*sin(5.742*u+j)
            if i in (0,8) or j==30:y = -.023
            row.append((x+u*width,y,z+.026*sin(i*4.72+t)+.042*cos(i)))
        if previous:
            for i in range(1,len(row)):
                m.face(('719699',5),[previous[i-1],previous[i],row[i],row[i-1]],reverse=True)
        previous = row
    return m


def reed(green):
    """Long, unmistakable green blades. The other route has dry stalks."""
    m = Part()
    for j in range(11):
        a = 2.39*j
        reach = .296+.144*sin(1.628*j)
        up = .641+.263*cos(1.89*j)+(.119 if green else 0.)
        axis = (sin(a),.0,cos(a))
        edge = mul((cos(a),.0,-sin(a)),.052+.019*sin(2.611*j))
        foot = add(mul(axis,.053),(0,-.031,0))
        bend = add(mul(axis,reach*.48),(0,up*.754,0))
        point = add(mul(axis,reach),(0,up,0))
        tip = add(add(point,mul(axis,.149)),(0,.073*cos(j),0))
        colour = (GREEN if j%2 else TIP) if green else tint(REED,.881+.127*cos(j))
        for flip in (False,True):
            m.face(colour,[foot,add(bend,edge),sub(bend,edge)],shade=(.246,.814,.793),reverse=flip)
            m.face(colour,[sub(bend,edge),add(bend,edge),point],shade=(.679,.821,1.064),reverse=flip)
            m.face(colour,[add(bend,edge),point,tip],shade=(.693,.92,1.13),reverse=flip)
    return m


def figs():
    """A wind-leaning fig. The fruit hangs below the leaf atlas so the
    red clusters stay visible even from the opposite signal position."""
    m, leaves = Part(), Part()
    rng = Random(7594)
    joints = [(0,-.31,0),(-.119,.292,.05),(-.198,.951,.038),(.06,1.572,.113),(.03,2.243,.021)]
    for i,(a,b) in enumerate(zip(joints,joints[1:])):
        m.branch(tint(BARK,.94+.149*cos(i)),a,b,.245-.032*i,.241-.043*i,8,caps=True)
    for j in range(7):
        a = tau*j/7
        foot = (sin(a)*.524,-.071,cos(a)*.521)
        m.branch(BARK_LIGHT,(-.112,.418,.031),foot,.098,.034,5)
    for j in range(8):
        a = j*2.413
        p = joints[3]
        q = (.727*sin(a),1.66+.234*cos(j*3.39),.693*cos(a))
        tip = (1.093*sin(a),1.946+.281*cos(j*3.39),1.06*cos(a))
        m.branch(BARK,p,q,.081,.051,6)
        m.branch(BARK_LIGHT,q,tip,.053,.028,6)
        for k in range(5):
            direction = a+k*1.341
            length = .768+.113*sin(k*4.482)
            rise = .513+.42*cos(k*2.78)
            spray(leaves,tip,direction,length,.667,rise,(0,1,0,1,2)[k],.739+.19*cos(a+k))
        for k in range(3):
            fruit = add(tip,(.116*sin(k*2.316),-.263-.067*sin(1.941*k+j),.113*cos(k*2.316)))
            m.branch(BARK_LIGHT,tip,fruit,.012,.007,3)
            with m.place(fruit):
                m.profile(tint(FIG,rng.uniform(.867,1.29)),0,0,
                          [(-.089,.031,.71),(-.034,.099,.836),(.047,.081,1.091),(.109,.027,1.)],6,caps=True)
    for j in range(8):
        spray(leaves,joints[-1],j*2.21,.891,.714,.621+.313*cos(j*2.311),j%3,.846)
    return m, leaves


def marker():
    m = Part()
    rng = Random(32814)
    for side in (-1,1):
        x = side*.338
        h = 1.014+.19*side
        row = []
        ring = [(sin(i*tau/9)*rng.uniform(.85,1.03),cos(i*tau/9)*rng.uniform(.87,1.154)) for i in range(9)]
        for j,(y,r,shade) in enumerate([(-.22,.294,.51),(.221,.311,.84),(.692,.277,1.063),
                                       (.768,.294,.91),(.851,.246,1.063),(.997,.189,1.147),(1.084,.094,.91)]):
            points = [(x+r*u+.056*y*side,h*y+.021*cos(2.574*k),r*v) for k,(u,v) in enumerate(ring)]
            if j:
                paint = ('eee0be',0) if j!=3 else ('975334',0)
                lip(m,paint,row,points,lo,shade)
            row,lo = points,shade
        for k in range(9):
            m.face(('ffebb7',0),[(x,h*1.116,0),row[k-1],row[k]])
    for i in range(8):
        x = .794*cos(i*2.41)
        stone(m,rng,(x,.002,.343*sin(i*2.41)),(.124,.136,.176),5)
    return m


def parts():
    fig, leaves = figs()
    return dict(VindhyaGate=tunnel(), WetStone=wet_stone(), RiverFig=fig, FigFoliage=leaves,
                ChalkPair=marker(), WetBlade=reed(True), DryBlade=reed(False),
                **gorge.parts(), **sandbanks.parts())
