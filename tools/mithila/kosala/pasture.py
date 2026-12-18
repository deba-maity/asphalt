"""Grazing cattle for Trijata's episode on the Sarayu.

Local positive Z is forward. Four legs, the head and the tail have their
own pivots. The hump and dewlap stay with the ribcage of the adult zebu.
"""
from kiln import *
ivory='f1deb6'
coat='f4e3c4'
shadow='ab957e'
charcoal='473e34'
mud='71513e'


def head():
    m=Mesh('cow_head')
    # Forehead, nose and jowl. The long face angles down in front of the
    # moving neck, leaving space above the eyes for the horn roots.
    rows=[(-.16,.0,.078,.117),(-.085,.015,.161,.178),(.033,.052,.178,.178),
          (.134,.029,.167,.176),(.194,-.002,.128,.153),
          (.278,-.102,.112,.126),(.394,-.196,.115,.107),(.437,-.211,.072,.084)]
    a=np.linspace(0,tau,15)
    m.grid([[(w*cos(t),y+h*sin(t),z) for t in a] for z,y,w,h in rows],coat,4,False,True)
    m.bulb((0,-.217,.418),(.121,.101,.091),'63453b',1,11,6)
    for side in [-1,1]:
        m.bulb((.067*side,-.207,.488),(.026,.026,.013),ebony,0,6,4)
        m.bulb((.148*side,.086,.145),(.033,.028,.052),charcoal,0,8,5)
        m.bulb((.171*side,.089,.146),(.018,.019,.025),'170f0c',0,7,5)
        m.bulb((.18*side,.095,.167),(.0044,.0044,.0044),ivory,0,5,3)
        brow=[(side*.16,.199,.106),(side*.177,.132,.142),(side*.149,.104,.194)]
        m.cable(brow,.019,shadow,6,4)
        # Long loose ears, with a thicker rolled rim.
        rows=[]
        for j in range(7):
            t=j/6
            p=array((side*(.119+.269*t),.105-.112*t**2+.025*sin(t*5.),-.044-.036*t))
            h=.014+.071*sin(t*pi)
            rows.append([p+array((0,h*u,-.015+.04*abs(u))) for u in [-1,0,1]])
        m.grid(rows,'ba795e',0,side>0)
        m.cable([e[0] for e in rows]+[e[-1] for e in rows[::-1]],.012,coat,5,4)
        # Paired horns grow outwards, then curve to dark tips.
        horn=[(side*.132,.158,-.041),(side*.21,.268,-.064),(side*.23,.389,-.058),
              (side*.213,.465,-.031),(side*.191,.531,.027)]
        for k in range(4):
            m.beam(horn[k],horn[k+1],.059-.0135*k,ivory if k<2 else charcoal,.059-.0135*(k+1),9)
    m.cable([(0,.221,-.122),(0,.235,-.009),(0,.209,.122),(0,.151,.219)],.018,shadow,7,4)


def body():
    m=Mesh('cow_body')
    waist=[(-.941,1.023,.03,.135),(-.877,1.027,.213,.246),(-.769,.981,.304,.362),
           (-.529,.952,.318,.412),(-.267,.942,.383,.419),(-.064,.953,.393,.437),
           (.164,.962,.386,.441),(.383,1.015,.34,.41),(.522,1.102,.279,.372),
           (.622,1.165,.233,.31),(.763,1.207,.208,.276),(.895,1.254,.194,.224),(1.07,1.287,.118,.142)]
    angles=np.linspace(.0,tau,17)
    m.grid([[(w*cos(a),y+h*sin(a),z) for a in angles] for z,y,w,h in waist],coat,4,False,True)
    m.bulb((.0,1.342,.364),(.209,.229,.242),'dfc99f',4,12,8)
    for s in [-1,1]:
        m.bulb((.171*s,.893,-.641),(.156,.372,.257),'f3dfbe',4,10,7)
        m.bulb((.203*s,.972,.397),(.138,.361,.212),'ead8b3',4,11,7)
    # A folded throat and the narrow brass bell worn by the lead animals.
    rows=[]
    for t in np.linspace(.0,1.,9):
        x=.042*sin(t*9.)
        y=.593+.648*t
        z=.462+.607*t
        rows.append([(x+.079*q*(1.-t*.4),y-.146*sin(t*pi)+(.164-.041*t)*q*q,z-.118*q*q) for q in np.linspace(-1.,1.,7)])
    m.grid(rows,'d2b895',4,True)
    m.cable([(.235*cos(a),1.108+.332*sin(a),.711-.137*sin(a)) for a in np.linspace(0,tau,18)],.023,red,7)
    m.turn((0,.654,.85),[(0,.041),(.017,.063),(.079,.044),(.104,.017)],brass,2,10)
    m.bulb((0,.647,.85),(.016,.022,.016),umber,1,7,4)
    m=Mesh('cow_tail')
    m.cable([(0,0,0),(.034,-.215,-.089),(-.017,-.472,-.083),(-.083,-.731,-.054)],.024,shadow,7,4)
    m.bulb((-.086,-.774,-.054),(.038,.121,.037),charcoal,0,8,5)


def legs():
    for back in [False,True]:
        m=Mesh('cow_rear' if back else 'cow_front')
        z=.12 if back else -.027
        m.bulb((0,-.078,.0),(.123,.222,.145),coat,4,9,6)
        m.beam((0,-.107,.0),(0,-.283,z),.114,coat,.077,9,4)
        m.beam((0,-.281,z),(0,-.487,-.052 if back else .0),.079,coat,.047,9,4)
    m=Mesh('cow_foot')
    m.bulb((.0,.0,.0),(.056,.066,.062),'bfa88c',4,8,4)
    m.beam((.0,.0,.0),(.0,-.301,-.024),.047,coat,.036,8,4)
    m.bulb((.0,-.299,-.021),(.044,.056,.051),shadow,4,8,5)
    m.beam((.0,-.296,-.026),(.0,-.376,.035),.041,shadow,.046,8,4)
    for s in [-1,1]:
        m.turn((s*.026,-.435,.055),[(.0,.043),(.036,.041),(.073,.033)],charcoal,1,7)


def pen():
    m=Mesh('cattle_gate')
    for x in [-3.47,3.47]:
        m.beam((x,.0,.0),(x,2.47,.0),.151,umber,.119,9)
        m.bulb((x,2.522,.0),(.14,.219,.14),oak,1,9,6)
        for h in [.25,.321,1.724,1.863,2.252]:m.beam((x,h,.0),(x,h+.079,.0),.165,copper,n=10)
    m.beam((-3.84,2.21,0),(3.84,2.21,0),.125,oak,n=9)
    for k in range(-10,11):
        x=.315*k
        p=array((x,1.86+.311*(x/3.24)**2,.0))
        m.bulb(p,(.169,.096,.09),'e18b31' if k%2 else red,3,7,4)
    m=Mesh('fence')
    for x in [-1.87,0.,1.87]:
        m.beam((x,-.067,.0),(x,1.285,.0),.073,oak,.059,7)
        m.beam((x-.015,.957,.0),(x+.036,1.218,.0),.074,'c9934c',n=7)
    for y in [.53,.946]:
        m.beam((-1.935,y,.0),(1.935,y,.0),.056,umber,n=8)
    m=Mesh('walking_staff')
    m.beam((0,-.741,0),(0,.923,0),.022,'6a3821',.029,12)
    m.beam((0,-.762,0),(0,-.71,0),.025,'382822',n=10)
    for y in [-.069,0.,.071,.81,.88]:
        m.beam((0,y,0),(0,y+.037,0),.032,'d7aa71',n=10)
    m.bulb((0,.93,.0),(.034,.043,.034),brass,2,10,7)
    m=Mesh('bounty')
    for k in range(3):
        center=array([.0,.09+.112*k,0])
        m.box(center,(.7-.064*k,.102,.421),[red,'bb6630','323d62'][k],3)
        for s in (-1,1):m.box(center+east*s*(.266-.031*k),(.039,.109,.432),brass,2)
    m.turn((.0,.363,.0),[(0,.123),(.049,.164),(.084,.185),(.14,.209),(.15,.205),(.124,.179)],gold,2,20)
    for j in range(36):
        x=.145*cos(2.3*j)*math.sqrt(j/36)
        z=.143*sin(2.3*j)*math.sqrt(j/36)
        m.turn((x,.513-.049*(j/36),z),[(.0,.039),(.013,.039),(.014,.0)],gold,2,8)


def make():
    body()
    head()
    legs()
    pen()
