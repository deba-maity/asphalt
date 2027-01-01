"""Sal grove after the chariot fell. Scale is in metres. The wheel, axle and
branches retain their independent story pivots and can be examined close up.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, sub, tint, unit
from forestpass import joint, sprout
from palace import GOLD, BRONZE
from palace_garden import limb, smooth
from woodland import fern, ginger

TIMBER = ("ac7047", 3)
SAP = ("ebbc7f", 3)
ROOT = ("71513b", 3)
SCAR = ("67311e", 3)
GREEN = ("76934a", 8)
ROCK = ("937159", 14)
GARNET = ("ae3927", 5)
BRASS = ("dda459", 4)
DULL = ("836944", 5)


def arc(m, r, y, width, height, start, stop, paint, steps):
    # A narrow volume, with the end grain visible where the hoop snapped.
    levels = [(r-width*.5, y-height*.5), (r+width*.5, y-height*.5),
              (r+width*.5, y+height*.5), (r-width*.5, y+height*.5)]
    for i in range(steps+1):
        a = start+(stop-start)*i/steps
        rim = [(d*sin(a), h, d*cos(a)) for d, h in levels]
        if i==0:
            m.face(paint, rim)
        else:
            for j in range(4):
                n = (j+1)%4
                m.face(paint, (last[j], last[n], rim[n], rim[j]),
                       [(i*.103, .0), (i*.103, .32), ((i+1)*.103, .32), ((i+1)*.103,.0)], reverse=True)
        last = rim
    m.face(paint, last, reverse=True)


def lay_on_ground(m, roll, pitch, yaw):
    def tilt(x,y,z):
        x, y = x*cos(roll)-y*sin(roll), x*sin(roll)+y*cos(roll)
        y, z = y*cos(pitch)-z*sin(pitch), y*sin(pitch)+z*cos(pitch)
        return x*cos(yaw)+z*sin(yaw), y, z*cos(yaw)-x*sin(yaw)
    height = min(tilt(*p[:3])[1] for p in m.vertices)
    rotated = {}
    for p,index in m.vertices.items():
        x,y,z = tilt(*p[:3])
        rotated[(x,y-height-.006,z,*tilt(*p[3:6]),*p[6:])] = index
    assert len(rotated)==len(m.vertices)
    m.vertices = rotated
    return m


def wheel():
    m = Part()
    rng = Random(178)
    da = tau/14
    arc(m,.711,.0,.117,.094,-.025,9*da+.067,TIMBER,45)
    arc(m,.769,.0,.022,.079,-.039,9*da+.14,DULL,46)
    for side in (-1,1):
        arc(m,.744,.048*side,.017,.012,-.019,9*da+.06,BRASS,45)
        arc(m,.671,.048*side,.019,.012,-.019,9*da+.06,GOLD,45)
    for i in range(14):
        with m.place(yaw=i*da):
            if i<=9:
                m.branch(ROOT, (0,0,.144), (0,0,.681), .036, .023, 9)
                for z,r in ((.214,.046),(.261,.038),(.562,.032),(.628,.041)):
                    m.branch(BRASS,(0,0,z-.019),(0,0,z+.017),r,r-.002,10,caps=True)
                m.box(BRONZE, (0,.039,.71), (.068,.028,.091), bevel=.019)
                m.profile(GOLD, 0,.71, [(.042,.026),(.063,.021),(.073,.011)],8,caps=True)
                if i<9:
                    with m.place(yaw=da*.5):
                        m.box(GARNET, (0,.05,.707), (.172,.009,.039), bevel=.018)
            else:
                r = rng.uniform(.219,.392)
                m.branch(ROOT,(0,0,.147),(0,0,r),.037,.027,8,caps=True)
                for j in range(4):
                    dx = rng.uniform(-.02,.016)
                    m.branch(SAP,(dx,rng.uniform(-.01,.017),r-.029),
                             (dx+.014,.013*j-.016,r+rng.uniform(.022,.093)),.012,.002,4)
    m.profile(TIMBER,0.,0.,[(-.182,.103),(-.142,.131),(-.096,.165),(.111,.171),(.159,.121)],20,caps=True)
    for h in (-.118,.081,.137):
        m.profile(BRASS,0.,0.,[(h,.162),(h+.014,.176),(h+.037,.158)],20,caps=True)
    m.profile(BRONZE,0.,0.,[(.158,.121),(.191,.118),(.207,.092),(.215,.071)],17,caps=True)
    m.profile(GARNET,0.,0.,[(.214,.058),(.227,.054),(.25,.033)],10,caps=True)
    # Preserve the tilt and direction used by the original skywheel clue.
    return lay_on_ground(m,.35,.17,.4)


def axle():
    m = Part()
    direction = unit((.57,.061,1.382))
    start = (-.22,.07,-.76)
    def at(t):
        return add(start,mul(direction,t))
    m.branch(TIMBER,start,at(1.516),.085,.082,16,caps=True)
    for t in (.018,.071,.142,.781,1.361,1.416):
        m.branch(BRASS, at(t), at(t+.032), .092,.091,12,caps=True)
    for j in range(5):
        p = add(at(1.476),(.04*cos(j*1.17),.052*sin(j*1.17),.0))
        m.branch(SAP,p,add(p,(.036,.04*sin(j*2.74),.144+.037*sin(j))),.032,.002,6)
    for j in range(3):
        # Parallel grooves in the intact section under the inspection camera.
        v = .417+.076*j
        p = at(v)
        ridge = ((-.081,.048,-.006),(-.026,.084,.0),(.021,.085,.029),(.053,.054,.048))
        for a,b in zip(ridge,ridge[1:]):
            m.branch(SCAR,add(p,a),add(p,b),.014,.011,6)
    return m


def forking():
    # Keep the broken limb low enough for the crossing and witness shots.
    m = Part()
    trunk = [(-1.821,.114,-.164,.107),(-1.219,.173,-.135,.141),
             (-.752,.125,.023,.134),(.147,.082,.064,.103),
             (.79,.156,.153,.077),(1.426,.112,.24,.039),(1.719,.106,.314,.012)]
    limb(m,smooth(trunk,4),TIMBER,11)
    for j in range(7):
        a = j*tau/7.
        p = (-1.786,.114+.069*cos(a),-.164+.063*sin(a))
        m.branch(SAP,p,add(p,(-.102-.079*cos(a*2),.03*cos(a),.03*sin(a))),.035,.002,5)
    fork = [(.15,.086,.061,.072),(.541,.254,-.084,.064),
            (.766,.394,-.368,.057),(1.314,.462,-.444,.037),(1.942,.584,-.876,.004)]
    limb(m,smooth(fork,3),ROOT,7)
    for j in range(11):
        t = j/10
        p = (1.314+.628*t, .464+.122*t, -.444-.432*t)
        size = .217+.091*sin(j*4.31)
        v = (size*(1-j%2*2),.093*cos(j),size*(1-j%2*2))
        mid = add(add(p,mul(v,.516)),(.0,.063,.0))
        for s in (-1.,1.):
            edge = add(mid,(-.057*s,-.019,.043*s))
            points = (p,edge,mid) if s>0 else (mid,edge,p)
            tip = (mid,edge,add(p,v)) if s>0 else (add(p,v),edge,mid)
            for face in (points,tip):
                m.face(GREEN,face)
                m.face(tint(GREEN,.682),face,reverse=True)
    return m


def lightning():
    """A twisted stump on a torn mound, with the splintered side facing the crash."""
    rng = Random(927)
    m = Part()
    base = [(0.,-.27,0.,.687),(-.033,.24,-.027,.571),(-.144,.632,.063,.417),
            (-.223,1.338,.037,.362),(-.462,1.943,.077,.321)]
    limb(m,smooth(base,5),ROOT,19)
    for i in range(12):
        a = i*tau/12
        s,c = sin(a),cos(a)
        v = (s,0.,c)
        if i%3!=0:
            p = add(base[-1][:3],mul(v,rng.uniform(.139,.218)))
            p = add(p,(0.,-.36,0.))
            q = add(p,(-.456-.219*c,.678+.221*s+rng.random()*.576,.159*s))
            limb(m,[(*p,.129),(*add(p,mul(sub(q,p),.44)),.08),(*q,.011)],SAP if s>0 else TIMBER,6)
        r = rng.uniform(1.2,1.99)
        root = [(s*.137,.891,c*.181,.221), (s*.481,.417,c*.449,.18),
                (s*.873,.116,c*.924,.147),(s*r+.091,.015,c*r,.093),
                (s*r*1.21,-.121,c*r*1.27,.037)]
        limb(m,smooth(root,3),ROOT,8,phase=a)
        if i%2==0:
            fern(m,(s*1.316,.017,c*1.384),1.056,a,True)
    return m


def ridge():
    m = Part()
    rng = Random(336)
    for j in range(5):
        p = ((j-2)*1.073,-.237,.38*sin(j*4.136))
        r = 1.02+.18*cos(j*3.56)
        h = .816+1.192*abs(sin(j*1.014))+.272*cos(j*2.166)
        joint(m,rng,p,r,h,r*.914,.694*j,ROCK,True)
        for i in range(2):
            place = (p[0]-.08+.531*i,-.242,p[2]+.853+.351*i)
            joint(m,rng,place,r*.579,h*.547,r*.496,.398*i,ROCK,True,True)
        if j!=4:
            fern(m,(p[0]+.31,-.057,p[2]+1.623),rng.uniform(1.1,1.71),j*.473)
            sprout(m,rng,(p[0]-.027,h*.759-.26,p[2]+.426),1.532,11)
        if j%2:ginger(m,(p[0]-.496,.141,p[2]+1.438),1.594,j*.743,True)
    return m


def fragments():
    # Slats from the chariot's box, outside the movable cloth clue.
    m = Part()
    rng = Random(1266)
    for i in range(13):
        length = rng.uniform(.148,.777)
        with m.place((rng.uniform(-.831,.811),0.,rng.uniform(-.753,.688)),yaw=.461+rng.uniform(-1.36,1.64)):
            m.box(tint(TIMBER,rng.uniform(.81,1.14)),(.0,.013,.0),(.064,.034,length),bevel=.008)
            if i%3==0:
                m.box(BRASS,(.0,.032,.041),(.069,.011,.033))
            for j in range(3):
                p = (-.019+.019*j,.019,length*.46)
                q = add(p,(.0,rng.uniform(.006,.032),rng.uniform(.044,.162)))
                m.branch(SAP,p,q,.013,.003,4)
    for i in range(17):
        x,z = rng.uniform(-.883,.913),rng.uniform(-1.079,1.024)
        r = rng.uniform(.04,.141)
        joint(m,rng,(x,-.034,z),r,r*.671,r*1.211,i*1.166,ROCK,False,True)
    return m


def broken_bow():
    # The grip itself is intact. A split higher up the stave is the
    # observation the player is being asked to make at the scene.
    m = Part()
    centre = (.0,.061,.0)
    def grip(z):
        return add(centre,(.0,.0,z))
    m.branch(SCAR,grip(-.19),grip(.19),.04,.04,13,caps=True)
    for j in range(18):
        za = -.177+.0196*j
        finish = GARNET if 3<=j<15 else BRASS
        m.branch(finish,grip(za),grip(za+.017),.047,.047,14,caps=True)
    for sign in (-1, 1):
        with m.place(yaw=sign*.02):
            # The loose tip has fallen just clear of the jagged break.
            path = [(0.,.061,.183*sign,.041),(-.044,.07,.292*sign,.057),
                    (-.023,.061,.434*sign,.049),(.16,.058,.717*sign,.032),
                    (.206,.036,.843*sign,.026),(.168,.031,.921*sign,.018)]
            if sign>0:
                path = path[:3]
            limb(m,smooth(path,7),TIMBER,11,ridges=.027)
            rings = ((.0,.061,.17),(-.041,.072,.282),(-.031,.059,.378))
            for a,b in zip(rings,rings[1:]):
                p,q = (a[0],a[1],a[2]*sign),(b[0],b[1],b[2]*sign)
                for t in (.02,.687):
                    m.branch(BRASS,add(p,mul(sub(q,p),t)),add(p,mul(sub(q,p),t+.23)),.059,.061,14,caps=True)
    limb(m,smooth([(.078,.032,.534,.038),(.283,.039,.697,.031),
                   (.359,.037,.784,.026),(.329,.02,.878,.018)],6),TIMBER,10)
    for j in range(4):
        x,h = -.056+.018*j,.049+.017*(j%2)
        m.branch(SAP,(x,h,.419),(x+.021,h+.009,.496-.012*j),.014,.002,6)
        m.branch(SAP,(x+.126,h-.017,.554),(x+.071,h-.026,.48+.01*j),.013,.002,6)
    for root, sign in [((.168,.031,-.921),1.),((.329,.02,.878),-1.)]:
        p = add(root,(.006,.0,sign*.054))
        m.branch(GOLD,root,p,.026,.029,9,caps=True)
        for j in range(7):
            q = add(root,(.028+.061*sin(.51*j),.007*sin(j*1.553),(.078+.067*j)*sign))
            m.branch(("e7cca3",5),p,q,.004,.004,5)
            p = q
    return m


def flight_feathers():
    m = Part()
    for i in range(5):
        with m.place((.204*cos(i*3.2),-.007+.0008*i,.333*i-.52),yaw=.65*i):
            def centre(t):
                return -.027*sin(t*3.1),.006+.013*t+.018*sin(t*3.46),t*.535-.269
            limb(m,[(*centre(j/15.),.007-.006*j/15) for j in range(16)],("e1c486",5),5)
            for j in range(3,22):
                for sign in [-1,1]:
                    t=j/23.
                    h=.063*sin((t-.12)*3.53)**.628
                    if j==7+i*2 and sign==1:
                        h*=.517
                    p,q=centre(t),centre(t+.048)
                    v=add(p,(h*sign,-.002+.004*sign,.04))
                    w=add(q,(h*.962*sign,-.008+.007*sign,.04))
                    shade=("e8d7b6",8) if j>=18 else (("493831",8) if sign<0 else ("8d6642",8))
                    m.face(shade,[p,q,w,v],reverse=sign<0,shade=(1.,.97,.731,.844))
                    m.face(shade,[p,q,w,v],reverse=sign>0,shade=(.734,.742,.669,.681))
    return m


def parts():
    return {"FracturedBow":broken_bow(), "FlightQuills":flight_feathers(),
            "SplitWheel":wheel(), "ShearedAxle":axle(), "SnappedSal":forking(),
            "RakedStump":lightning(), "DustMound":ridge(), "CartSplinters":fragments()}
