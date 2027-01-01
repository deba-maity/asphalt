"""What the villagers carried to higher ground after the torrent.

The drying rack and the cooking stove are composed for the walk between
the two cottages. All of the cloth, bindings and vessels can be seen from
both sides. The roof of the ruined house uses the same bamboo lashings.
"""
from math import cos, sin, tau

from ashram import jar, reed_tray
from mesh import Part, add, tint
from rainhut import HEART, BEAM, CANES, BINDING, RUSH, RED, WAX, DENIM, CUP, ENAMEL

BLUE = ('29516b',6)
LEAD = ('493125',0)
MILK = ('e3c28b',0)
BRICK = ('a65c33',0)
DARK = ('322422',3)
ASH = ('776254',14)


def roll(m,x,z,base,r):
    for i in range(5):
        y = base+.019*i
        m.profile(BINDING if i%2 else RUSH,x,z,
                  [(y-.012,r-.007),(y,r+.003),(y+.012,r-.007)],8)


def cloth(m,x,w,h,phase,dye,edge):
    # A length of handloom fabric folded over the rail. A narrow border
    # follows its pleats and the far end hangs a little shorter.
    def seam(i,j):
        s = i/14
        u = 4.3*tau*s+phase
        if 0<=j<=4:
            return x+w*(s-.5),2.054+.057*sin(.125*tau*j),-.057*cos(.125*tau*j)
        side = 1 if j>4 else -1
        t = (j-4)/16 if j>4 else -j/9
        sag = 1.-.072*cos(3.14*s)+.021*cos(3.*tau*s+phase)
        flare = t*(.047+.031*sin(u-.614*t)+.013*sin(u*2.+2.3*t))
        return (x+w*(s-.5)*(1.+t*.047)+.027*sin(u)*t*t,
                2.054-h*t*sag*(1. if side==1 else .701),
                side*(.057+flare)+.08*t*t*sin(.61*phase+3*s))

    for i in range(14):
        for j in range(-9,20):
            col = dye
            if j in (-9,-7,17,19) or i in (0,13):col=edge
            elif j in (-8,18):col=WAX
            a,b,c,d = seam(i,j),seam(i+1,j),seam(i+1,j+1),seam(i,j+1)
            m.face(col,[a,d,c,b],shade=(.933,.861,.949,.996))
            m.face(tint(col,.81),[a,b,c,d])
        for j in (-9,20):
            p = seam(i,j)
            q = add(p,(.012*cos(i),-.044-.023*cos(i*2.53),.009*sin(i)))
            m.branch(WAX if i%3 else edge,p,q,.006,.004,4)


def rack():
    m = Part()
    for side in (-1.,1.):
        x = side*1.393
        m.branch(BEAM,(x,-.131,0),(x,2.197,0),.07,.057,9,caps=True)
        m.branch(HEART,(x,1.566,0),(x-.466*side,2.06,0),.033,.039,7)
        for z in (-.346,.346):
            m.branch(BEAM,(x,-.077,z),(x,.619,z),.046,.041,6)
            m.branch(HEART,(x,.604,z),(x,1.137,0),.037,.024,6)
            roll(m,x,z,.437,.051)
        m.branch(BEAM,(x,.512,-.411),(x,.512,.411),.048,.048,7,caps=True)
        roll(m,x,.0,1.941,.071)
        roll(m,x,.0,2.129,.064)
    m.branch(CANES,(-1.483,2.054,0),(1.483,2.054,0),.051,.047,9,caps=True)
    cloth(m,-.631,.796,.953,.414,RED,CUP)
    cloth(m,.291,.664,.764,1.487,DENIM,BLUE)
    cloth(m,.832,.217,.83,2.733,WAX,RED)
    for i in range(13):
        z = .061*(i-6)
        m.branch(CANES if i%3 else BINDING,(-1.471,.588,z),(1.481,.588,z),.03,.03,6,caps=True)
    m.branch(BEAM,(.0,-.076,.14),(.0,.583,.14),.093,.074,7)
    for j,(x,z,size) in enumerate([(-1.075,.067,1.24),(-.641,-.08,1.),(-.386,.148,.821),
            (.492,.076,.873),(.811,-.067,1.09),(1.132,.113,.784)]):
        jar(m,(x,.615,z),size,[ENAMEL,BRICK,MILK][j%3])
    reed_tray(m,(.051,.613,.08))
    for j in range(12):
        x,y = -.783+.113*(j%6),.047+.101*(j//6)
        m.branch(HEART if j%2 else CANES,(x,y,-.341),(x-.021,y,.351+.067*sin(j)),.061,.047,7,caps=True)
    return m


def stove():
    m = Part()
    # A clay stove with an opening for fuel and three high pot rests.
    m.profile(ASH,0,0,[(-.059,.627),(.04,.537),(.061,.348)],13,caps=True)
    m.profile(DARK,0,0,[(.04,.291),(.087,.273)],14,caps=True)
    for j in range(11):
        with m.place(yaw=(j+2)*tau/14):
            m.box(tint(BRICK,.891+.143*sin(1.31*j)),(0,.194,.334),(.152,.331,.177),bevel=.027)
            m.box(BRICK,(0,.392,.311),(.151,.107,.159),bevel=.019)
    for a in [-1.471,.762,2.514]:
        with m.place(yaw=a):
            m.box(LEAD,(0,.437,.298),(.196,.143,.161),bevel=.029)
    for j in range(4):
        x = (j-1.5)*.09
        m.branch(HEART if j<2 else DARK,(.149*x,.131,.081),(x,.046,.637+.083*sin(3.41*j)),.046,.047,7,caps=True)
    m.profile(LEAD,0,0,[(.426,.119),(.506,.267),(.621,.328),(.731,.336),(.887,.237),
              (.914,.196),(.933,.234),(.961,.231),(.948,.181),(.866,.161),(.827,.174)],17,caps=True)
    m.profile(CUP,0,0,[(.721,.339),(.734,.343),(.749,.328)],17)
    m.profile(CUP,0,0,[(.951,.229),(.981,.236),(1.017,.064),(1.064,.053)],15,caps=True)
    for side in (-1.,1.):
        with m.place(yaw=side*.25*tau):
            m.branch(CUP,(-.106,.811,.253),(-.071,.94,.391),.021,.017,8)
            m.branch(CUP,(.106,.811,.253),(.071,.94,.391),.021,.017,8)
            m.branch(HEART,(-.087,.94,.391),(.087,.94,.391),.026,.026,8,caps=True)
    jar(m,(.712,-.024,.267),1.217,ENAMEL)
    jar(m,(.942,-.021,-.047),.811,MILK)
    reed_tray(m,(-.816,-.012,.16))
    with m.place((-.73,.0,-.256),yaw=.481):
        m.box(ASH,(.0,.113,.0),(.873,.277,.338),bevel=.131)
        m.branch(LEAD,(-.171,.308,.116),(.183,.309,-.123),.067,.067,8,caps=True)
    return m


def parts():
    return {'RainRack':rack(),'CampKettle':stove()}
