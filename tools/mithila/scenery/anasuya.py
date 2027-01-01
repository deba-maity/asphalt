"""Atri's grove. The classroom faces the path from Chitrakuta.

Keep the workroom, shaded reading seat and departing trail distinct so
the cloth handover and both conversations retain clear eyelines.
"""
from math import sin,cos
from random import Random

from ashram import CHALK, CLAY, CORD, WOOD, FIBRE, GOURD, jar, petal, reed_tray
from mesh import Part, tint
from palace import BRONZE
from southsage import strand
import threadwork
import silkgrove
import quiet_limit

PAPER = ('f1cf80',0)
WRITING = ('693623',0)
SAL = ('643723',3)
DARK_SAL = ('422518',3)
LEAF = ('81763d',3)
TIP = ('b99e57',3)
RICE = ('fbe1a3',6)
ROSE = ('973825',6)


def palm_leaves(m,at,scale,yaw,open_book=False):
    # Palm leaves, pierced and bound between two slim boards.
    with m.place(at,yaw,scale):
        m.box(SAL,(.0,.008,.0),(.468,.016,.123),bevel=.011)
        for j in range(6):
            col = tint(PAPER,.857+.092*sin(j*2.197))
            with m.place((.005*sin(j),.019+.007*j,.0),yaw=.034*sin(j*1.965)):
                m.box(col,(.0,.0,.0),(.431,.006,.107))
        if open_book:
            for k in range(3):
                for j in range(9):
                    x = (j-4)*.041
                    z = (k-1)*.022
                    if abs(j-4)==3:continue
                    m.box(WRITING,(x,.058,z),(.029+.007*sin(j*11.49),.001,.004))
            for x in [-.127,.127]:
                m.profile(WRITING,x,0,[(.056,.009),(.06,.009)],7,caps=True)
        else:
            m.box(WOOD,(.0,.063,.0),(.468,.011,.126),bevel=.021)
            for x in [-.127,.127]:
                m.box(CORD,(x,.039,.0),(.007,.079,.139))
                m.box(BRONZE,(x,.08,.0),(.029,.011,.031),bevel=.006)
                m.branch(CORD,(x,.082,.0),(x+.062,.078,.053),.006,.003,5)


def desk(m):
    for x in [-.792,.792]:
        for z in [-.244,.244]:
            m.profile(DARK_SAL,x,z,[(-.017,.083),(.056,.091),(.083,.062),
                      (.194,.046),(.262,.071),(.324,.07)],8,caps=True)
    for y,w,d,h,paint in [(.302,1.893,.591,.12,SAL),(.321,1.918,.621,.027,FIBRE),
                          (.393,1.966,.689,.067,WOOD),(.402,1.97,.697,.016,CORD)]:
        m.box(paint,(.0,y,.0),(w,h,d),bevel=.024)
    palm_leaves(m,(-.52,.43,-.17),1.29,.19)
    palm_leaves(m,(-.541,.534,-.176),.974,.316)
    palm_leaves(m,(.196,.436,.048),1.39,-.216,True)
    palm_leaves(m,(.247,.429,-.147),1.14,-.149,True)
    # An iron stylus and small clay ink cup, set to the reader's right.
    m.profile(GOURD,.697,.037,[(.427,.06),(.481,.089),(.583,.073),
              (.597,.053),(.586,.046),(.477,.051)],11)
    m.profile(DARK_SAL,.697,.037,[(.501,.057),(.507,.057)],10,caps=True)
    for i in range(3):
        m.branch(SAL,(.676,.462,.016),(.758+.06*cos(1.311*i),.734+.094*sin(i),.047*i),.008,.004,5)
    m.branch(BRONZE,(-.577,.443,.211),(-.24,.448,.109),.012,.003,7)


def cane_mat(m):
    m.box(ROSE,(.0,.0,.0),(2.891,.017,1.792),bevel=.036)
    # Woven reeds on a coir backing ending in alternating short fringes.
    for j in range(56):
        x = (j-27.5)*.0487
        with m.place((x,.011,.0)):
            tone = RICE if j%5 else FIBRE
            m.box(tint(tone,.939+.079*sin(2.214*j)),(0,0,.0),(.044,.008,1.694))
            m.box(tone,(0,-.006,.919),(.023,.009,.113+.039*cos(1.77*j)))
    for sign in [-1.,1.]:
        for z in [.729,.769,.787]:
            m.box(ROSE,(.0,.018,z*sign),(2.706,.007,.013))


def pillar(m,x,z):
    with m.place((x,.0,z)):
        m.profile(CLAY,0,0,[(-.126,.176),(.15,.181),(.209,.147),(.333,.131)],9,caps=True)
        m.profile(CHALK,0,0,[(.143,.19),(.173,.176)],9)
        m.profile(DARK_SAL,0,0,[(.297,.117),(.537,.127),(.583,.106),
                  (.672,.081),(1.781,.061),(1.918,.12),(2.107,.101),(2.316,.097)],11,caps=True)
        for h,r in [(.376,.129),(.493,.13),(.571,.119),(.701,.09),(1.806,.083),(2.074,.124)]:
            m.profile(FIBRE,0,0,[(h-.012,r),(h+.014,r+.002)],10)
        m.box(WOOD,(.0,2.211,.0),(.366,.113,.284),bevel=.039)
        m.box(SAL,(0,2.312,0),(.437,.157,.367),bevel=.03)


def leaf_roof(m):
    # Pitched leaf surface over a half-height rear wall and exposed tie beams.
    rng = Random(13524)
    for x in [-2.027,2.027]:
        for z in [-.913,.913]:
            pillar(m,x,z)
            m.branch(SAL,(x,1.851,z),(x*.736,2.361,z),.056,.063,7)
        m.branch(WOOD,(x,2.143,-1.003),(x,2.143,1.003),.062,sides=8,caps=True)
        m.branch(WOOD,(x,2.088,0),(x,2.824,0),.067,sides=8,caps=True)
    for z in [-.921,.921]:
        m.box(DARK_SAL,(0,2.351,z),(4.859,.141,.178),bevel=.023)
        m.box(FIBRE,(0,2.361,z),(4.888,.027,.19))
    for i in range(11):
        x=(i-5)*.438
        for side in [-1.,1.]:
            m.branch(WOOD,(x,2.836,.0),(x,2.163,side*1.27),.047,.031,7,caps=True)
    for side in [-1.,1.]:
        for j in range(4):
            h = 2.261+j*.151
            z = 1.225-j*.301
            span = 2.598-.073*j
            m.branch(DARK_SAL,(-span,h,side*z),(span,h,side*z),.041,sides=8)
            count = 39
            for i in range(count):
                x0 = ((2*i/count)-1.)*span-.021
                x1 = ((2*(i+1)/count)-1.)*span+.009
                high = z-.386
                low = z+rng.uniform(.049,.187)
                y = h+.047+.014*sin(3.319*i+1.221*j)
                tone = rng.choice([LEAF,TIP,WOOD,LEAF])
                # Narrow overlapping strips end in irregular brush tips.
                v = [(x0,y+.216,side*high),(x1,y+.216,side*high),
                     (x1,y-.037,side*low),(x0,y-.023,side*(low-.029))]
                m.face(tone,v,shade=(.772,.788,1.032,.963),reverse=side>0)
                if i%3!=1:continue
                m.branch(TIP,v[-1],(x0-.013,y-.16,side*low),.015,.003,4)
    m.branch(SAL,(-2.496,2.957,.0),(2.496,2.957,.0),.097,sides=11,caps=True)
    for x in [-2.277,-1.823,-.431,.431,1.823,2.277]:
        m.branch(CORD,(x-.038,2.957,.0),(x+.038,2.957,.0),.106,sides=11)
    strand(m,(-1.993,2.311,1.051),(1.993,2.311,1.051),.173,5)


def school():
    m = Part()
    leaf_roof(m)
    for j in range(11):
        m.box(SAL if j%3==0 else WOOD,(0,.074+.116*j,-.947),(3.931,.104,.089),bevel=.011)
    for i in range(13):
        x = .288*(i-6)
        m.branch(DARK_SAL,(x,.06,-.893),(x,1.431,-.893),.022,.019,6)
    m.box(SAL,(.0,1.376,-.946),(4.026,.13,.184),bevel=.021)
    for x in [-1.8,-1.2,-.6,.0,.6,1.2,1.8]:
        petal(m,(x,1.329,-.848),.0,.093,.021,CHALK)
    with m.place((0,.006,.129)):
        cane_mat(m)
    with m.place((-.181,.018,.019),-.071):
        desk(m)
    jar(m,(-1.573,.0,.011),1.644,GOURD)
    jar(m,(-1.442,.0,.399),.816,CLAY)
    reed_tray(m,(1.561,.0,.244))
    return m


def parts():
    return {**threadwork.parts(),**silkgrove.parts(),**quiet_limit.parts(),
            'ReadingRoof':school()}
