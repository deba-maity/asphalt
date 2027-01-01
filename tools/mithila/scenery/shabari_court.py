"""Shabari's offering ground. The camera visits the garlands from above
and turns through the horizon as the last sparks rise from the fire.
"""
from math import cos, sin, pi, tau
from random import Random

from ashram import jar, petal
from contact import contact
from mesh import Part, add, tint
from palace import BRONZE, GOLD, CREAM, FRIEZE, ROSE, urn
from pampa import SLATE, WARM, vines
from rivers import tuft
from woodland import BARK, DARK, fern, ginger, ledge
from streambed import spray

FIREBRICK = ('c65f37',0)
CLAY = ('a8472b',0)
WASH = ('ffe7ba',0)
EMBERS = ('4b271d',0)
RICE = ('ffe4a9',0)
LOTUS = ('eb763b',0)
JASMINE = ('fff2cc',0)
SAFFRON = ('ffb928',0)
RED_BUD = ('c92b21',0)
TEAL = ('317052',0)
KUSHA = ('728637',0)
EARTH = ('977451',0)


def wheel():
    """Set the mandala just above the floor but below all shadow planes."""
    m = Part()
    rng = Random(912633)
    for i in range(38):
        a = i*tau/38
        with m.place(yaw=a):
            def p(t,r,h):
                return r*sin(t),h,.791*r*cos(t)
            for r1,r2,h,col in [
                    (.011,.574,.001,CLAY),(.575,.611,.004,SAFFRON),
                    (.612,1.138,.001,EARTH),(1.141,1.167,.006,CREAM),
                    (1.17,1.979,.002,FIREBRICK),(1.98,2.081,.004,BRONZE),
                    (2.084,2.198,.004,WASH),(2.203,2.451,.001,TEAL)]:
                width = pi/38-.004/r2
                dye = tint(col,rng.uniform(.942,1.071))
                m.face(dye,[p(-width,r1,h),p(-width,r2,h),p(width,r2,h),p(width,r1,h)])
            for side in [-1,1]:
                u,v = p(.0,2.418,.008),p(.0,2.24,.008)
                edge = p(.067*side,2.311,.008)
                mid = p(.0,2.313,.011)
                m.face(RICE if i%3 else SAFFRON,[v,mid,edge],reverse=side<0)
                m.face(RICE if i%3 else LOTUS,[edge,mid,u],reverse=side<0)
                u,v = p(.0,1.023,.007),p(.0,.648,.007)
                outer = p(.061*side,.804,.007)
                mid = p(.0,.856,.009)
                m.face(SAFFRON if i%2 else LOTUS,[v,mid,outer],reverse=side<0)
                m.face(RICE,[outer,mid,u],reverse=side<0)
    for j in range(54):
        angle = rng.uniform(.0,tau)
        step = rng.uniform(2.48,3.127)
        with m.place((step*sin(angle),.0,.787*step*cos(angle)),yaw=rng.uniform(.0,tau)):
            dye = [JASMINE,SAFFRON,RED_BUD][j%3]
            m.face(dye,[(-.031,.005,.0),(.0,.014,.061),(.027,.009,.0),(.0,.007,-.033)])
    return m


def oil_shade():
    """Soft contact at the seven lamp feet and around the earthen fire."""
    m = Part()
    for i in range(7):
        a = (i+.5)*tau/7
        p = (1.601*sin(a),.0,.079+1.311*cos(a))
        contact(m,p,(.264,.282),.68,solid=.48)
        contact(m,add(p,(.0,.152,.0)),(.191,.203),.39,solid=.516)
    contact(m,(.0,.0,.0),(.554,.532),.73,solid=.453)
    return m


def loop():
    """A tied strand of alternating jasmine, turmeric and orange flowers."""
    m = Part()
    rng = Random(49582)
    count = 31
    last = None
    for j in range(count+1):
        a = j*tau/count
        x,y,z = .417*sin(a),.041+.009*cos(5*a),.206*cos(a)
        if last:m.branch(KUSHA,last,(x,y,z),.021,sides=6)
        last = (x,y,z)
        if j==count:break
        bloom = (JASMINE,JASMINE,SAFFRON,LOTUS,RED_BUD,LOTUS,SAFFRON)[j%7]
        with m.place((x,y,z),yaw=a,scale=rng.uniform(.839,1.197)):
            for i in range(7):
                with m.place(yaw=i*tau/7):
                    tip = (.0,.026+.016*sin(j*3.287),.048)
                    fold = (.0,.041,.017)
                    for s in (-1,1):
                        m.face(bloom,[(.0,-.019,.0),(.023*s,.006,.024),tip,fold],
                               reverse=s>0,shade=(.617,.93,1.048,1.141))
            if j%3==0:
                m.profile(SAFFRON,.0,.0,[(.02,.016),(.046,.011)],5,caps=True)
            if j%4==2:
                m.face(TEAL,[(-.018,-.011,.011),(-.059,-.002,.069),
                             (-.044,.007,.104),(.013,.003,.071)])
    return m


def rite():
    """Open the circle nearest Shabari so the turn into the light is clear."""
    m,flames = Part(),Part()
    m.box(EMBERS,(.0,.043,.0),(.492,.073,.451),bevel=.031)
    for j in range(4):
        with m.place(yaw=j*pi*.5):
            for i in range(4):
                m.box(FIREBRICK if i%2 else CLAY,((i-1.5)*.119,.073,.222),(.116,.139,.103),bevel=.014)
            m.box(WASH,(.0,.137,.256),(.511,.027,.071),bevel=.013)
        p = ((j-1.5)*.089,.101,-.164)
        q = (p[0]+.016,.11,.161)
        m.branch(DARK,p,q,.038,.024,7,caps=True)
    for i in range(7):
        a = (i+.5)*tau/7
        x,z = 1.601*sin(a),.079+1.311*cos(a)
        with m.place((x,.011,z),a+pi):
            m.profile(BRONZE,.0,.0,[(.0,.128),(.014,.149),(.043,.086),(.087,.051),
                       (.111,.113),(.146,.156),(.17,.166),(.178,.161),(.161,.14),(.123,.081)],14)
            m.profile(GOLD,.0,.0,[(.142,.16),(.153,.171),(.167,.169)],14)
            m.profile(EMBERS,.0,.0,[(.147,.14),(.155,.139)],14,caps=True)
            m.branch(WASH,(.0,.146,.048),(.0,.19,.117),.013,.009,6)
            for j in range(7):
                angle = tau*j/7
                with m.place((.105*sin(angle),.044,.105*cos(angle)),angle):
                    m.face(SAFFRON if j%3 else RED_BUD,
                           [(-.043,.0,.013),(.0,.037,.096),(.041,.0,.021),(.0,.031,-.02)])
        with flames.place((x,.196,z),a+pi):
            flames.profile((1.,.0,.0,1.),.0,.117,[(.0,.008),(.019,.023),(.057,.021),
                           (.103,.011),(.143,.002)],6)
    return m,flames


def post():
    m = Part()
    m.profile(SLATE,.0,.0,[(-.2,.479),(.076,.46),(.18,.371),(.233,.353)],8,caps=True)
    m.profile(ROSE,.0,.0,[(.212,.34),(.33,.364),(.514,.249),(1.561,.197),(1.763,.3),
              (1.84,.33),(1.907,.24),(1.967,.231)],8,caps=True)
    for y,r in [(.347,.359),(.67,.264),(1.367,.223),(1.717,.31)]:
        m.profile(FRIEZE,.0,.0,[(y,r),(y+.106,r-.011)],8,repeat=3)
        m.profile(WASH,.0,.0,[(y-.019,r+.019),(y+.024,r+.013)],8)
    urn(m,.0,1.906,.0,.349)
    for j in range(12):
        a = j*tau/12
        with m.place((.184*sin(a),1.744,.184*cos(a)),a):
            petal(m,(.0,.0,.091),.0,.113,.036,SAFFRON if j%4 else RED_BUD)
    return m


def vineside():
    """An old fig growing out of the retaining stones behind the hearth."""
    m,leaves = Part(),Part()
    rng = Random(44951)
    for j in range(5):
        x = (j-2)*1.118
        h = .831+.316*cos(4.41*j)
        ledge(m,rng,(x,-.117,.0),(.744,h,.946),WARM if j%2 else SLATE,8)
        tuft(m,rng,(x+.117,-.031,.796),.313,7)
    for i in range(6):
        yaw = 2.44*i
        parent = (.134,.681,-.171)
        joint = (.787*sin(yaw),.417,.791*cos(yaw))
        root = add(joint,(.714*sin(yaw+.441),-.46,.714*cos(yaw+.441)))
        m.branch(BARK,parent,joint,.245,.137,7)
        m.branch(DARK,joint,root,.143,.046,6)
    last = (.114,-.28,-.127)
    for j,p in enumerate([(.137,1.419,.0),(-.131,2.539,-.187),(.197,3.747,.0),(-.19,4.741,.217)]):
        m.branch(BARK,add(last,(.0,-.106,.0)),p,.46-.077*j,.393-.069*j,9,caps=True)
        last = p
    for i in range(9):
        a = i*2.418
        centre = (-.061,3.016+.335*sin(i*1.74),-.013)
        elbow = (1.041*sin(a),3.723+.436*cos(a),1.147*cos(a))
        tip = (2.092*sin(a),4.093+.771*sin(i*1.371),2.131*cos(a))
        m.branch(BARK,centre,elbow,.17,.119,7,caps=True)
        m.branch(BARK,elbow,tip,.132,.062,6,caps=True)
        if i%2:vines(m,rng,elbow,1.4+.61*sin(3.674*i),a)
        for j in range(3):
            b = a+1.396*j-1.38
            p = add(tip,(.616*sin(b),.317*cos(j*2.178),.719*cos(b)))
            m.branch(BARK,tip,p,.058,.036,6)
            for k in range(9):
                direction = b+k*2.413
                r = rng.uniform(.763,1.492)
                spray(leaves,p,direction,r,.722*r,rng.uniform(-.761,.873),
                      (k+1)%3,.718+.134*sin(j+1.33*k))
    fern(m,(.681,.017,1.021),.993,1.228,True)
    ginger(m,(-1.182,.043,1.138),1.121,.692,True)
    jar(m,(1.313,.0,1.224),1.127,CLAY)
    return m,leaves


def parts():
    bed,wick = rite()
    tree,leaves = vineside()
    return {"VigilMandala":wheel(),"VigilGarland":loop(),"VigilHearth":bed,
            "VigilShade":oil_shade(),
            "VigilWicks":wick,"PrayerPost":post(),"OfferingTree":tree,
            "OfferingTreeLeaves":leaves}
