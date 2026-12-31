"""A flying palace, its gilded hamsas, and the towers seen on the way home."""
from math import sin, cos, tau
from mesh import Part, add
from palace import GOLD, BRONZE, FRIEZE, CREAM, DARK, WOOD, canopy, molding, urn, shaft

TEAL = ('217473',5)
LAC = ('953539',5)
IVORY = ('fff0c8',0)
RAIL = ('b06236',4)


def hamsa(m,side):
    """Carved feathers sweep back from either prow."""
    start = (0,.084,-.471)
    m.profile(IVORY,0,0,[(-.35,.18),(-.143,.343),(.112,.296),(.283,.141)],10,caps=True)
    m.branch(IVORY,start,(0,.04,.713),.241,.173,9,caps=True)
    for i in range(12):
        t = (i+1)/12
        end = (0,.104+.984*t,-.49-.213*sin(t*tau))
        m.branch(GOLD if i==6 else IVORY,start,end,.133-.061*t,.129-.056*t,8,caps=True)
        start = end
    with m.place(start):
        m.profile(IVORY,0,0,[(-.082,.083),(.022,.146),(.133,.092),(.157,.031)],9,caps=True)
        m.branch(BRONZE,(0,.024,-.079),(0,-.068,-.437),.096,.021)
        m.branch(DARK,(-.155,.036,-.044),(.155,.036,-.044),.021,.021,6,caps=True)
        urn(m,0,.122,0,.237,True)
    for j in range(10):
        base = (side*.146,.054,.315-.063*j)
        end = (side*(.826+.123*j),.238+.168*j,.56+.173*j)
        spine = (side*(.681+.075*j),.061+.104*j,.452+.036*j)
        for a,b,r,s in ((base,spine,.153,.128),(spine,end,.139,.008)):
            m.branch(IVORY if j%2 else CREAM,a,b,r,s,7)
            m.branch(GOLD,add(a,(r*side,0,0)),add(b,(s*side,0,0)),.023,.011,5)


def deck():
    m = Part()
    molding(m,-.639,8.28,10.27,[(BRONZE,.114,-.886),(WOOD,.156,-.418),
            (FRIEZE,.192,-.106),(GOLD,.073,0),(LAC,.079,-.104),(GOLD,.025,0)])
    m.box(('883630',0),(0,.013,0),(7.845,.026,9.936),bevel=.012)
    for k in range(3):
        for side in (-1,1):
            r = 3.733-.123*k
            m.box(GOLD,(side*r,.032,0),(.047,.017,2*r+1.993))
            m.box(GOLD,(0,.032,side*(r+.983)),(r*2,.017,.048))
    for i in range(24):
        with m.place(yaw=i*tau/24):
            m.face(CREAM if i%2 else GOLD,[(0,.037,.161),(-.099,.039,.794),
                   (0,.034,1.426),(.099,.039,.787)])
    for k in range(5):
        z = 5.231+.278*k
        y = -.084-.161*k
        m.box(FRIEZE,(0,y,z),(2.377,.163,.393),repeat=6)
        m.box(GOLD,(0,y+.078,z),(2.416,.023,.414))
        m.box(LAC,(0,y+.086,z),(1.793,.016,.321))
    for s in (-1,1):
        with m.place((3.973*s,.384,-4.271)):
            hamsa(m,s)
        for j in range(10):
            z = -4.721+j*1.047
            with m.place((3.96*s,0,z)):
                m.profile(RAIL,0,0,[(0,.127),(.116,.113),(.174,.066),(.428,.061),(.582,.112)],8)
                if j<9:
                    m.branch(GOLD,(0,.589,0),(0,.589,1.046),.054,.054,7)
                    m.box(FRIEZE,(0,.224,.523),(.083,.218,.947),repeat=4)
                if j%3:urn(m,0,.578,0,.291)
    return m


def pavilion():
    m = Part()
    for s in (-1,1):
        for j in range(4):
            z = -4.721+j*3.141
            with m.place((3.96*s,0,z)):
                shaft(m,0,0,2.731,.134)
                with m.place((0,2.731,0)):
                    canopy(m,.797,.679,TEAL,10)
                if j==3:
                    continue
                for k in range(12):
                    t,u = k/12,(k+1)/12
                    a = (0,2.629-.268*sin(t*3.142),3.141*t)
                    b = (0,2.629-.268*sin(u*3.142),3.141*u)
                    m.branch(GOLD,a,b,.034,.034,5)
                    m.branch(CREAM if k%2 else BRONZE,a,add(a,(0,-.142,0)),.018,.044,6)
        for x in (1.841,2.931):
            shaft(m,s*x,-3.671,3.168,.146)
        m.branch(GOLD,(s*2.979,0,-4.723),(s*2.979,4.432,-4.723),.057,.032)
        for k in range(5):
            a,b = k*.36,(k+1)*.36
            left = (s*2.979+.136*sin(a*4),4.38-a*.167,-4.723+a)
            right = (s*2.979+.136*sin(b*4),4.38-b*.167,-4.723+b)
            for reverse in (False,True):
                m.face(LAC,[left,add(left,(0,-.689+.237*a,0)),add(right,(0,-.689+.237*b,0)),right],reverse=reverse)
    for k in range(3):
        with m.place((0,3.134+.886*k,-3.357)):
            r = 3.239-.811*k
            m.profile(BRONZE,0,0,[(-.08,r*.951),(.012,r)],28,caps=True)
            canopy(m,r,1.219-.112*k,LAC if k%2 else TEAL,18)
    return m


def parts():
    return {"PushpakaDeck":deck(),"PushpakaRoof":pavilion()}
