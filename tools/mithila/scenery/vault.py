"""The upper gallery and radial vault of Kumbhakarna's sleeping hall."""
from math import cos, pi, sin, tau

from mesh import Part, tint
from palace import BRONZE, FRIEZE, GOLD, flower

BASALT = ("383046", 0)
LAPIS = ("294365", 0)
SLATE = ("4c3d51", 0)
SILK = ("771b25", 6)
HAMMERED = ("75382a", 4)
MOON = ("b9ceec", 12)


def soffit():
    """One quarter of the vault. The outer ring fits a square of 106 m.
    The last ring is circular so there is an open eye over the sleeper.
    """
    m = Part()
    bands = [
        (45.17,54.37,1.,BASALT), (45.43,50.09,1.,BRONZE),
        (46.38,49.87,1.,FRIEZE), (46.41,48.53,1.,BASALT),
        (49.17,46.31,.92,LAPIS), (51.66,43.57,.739,HAMMERED),
        (52.21,43.13,.711,GOLD), (52.32,42.39,.666,BASALT),
        (54.75,38.53,.523,LAPIS), (57.14,34.26,.394,SLATE),
        (59.16,29.63,.211,HAMMERED), (59.49,29.04,.18,FRIEZE),
        (59.67,27.92,.13,LAPIS), (61.33,23.64,.029,BASALT),
        (62.46,18.22,.0,BRONZE), (62.21,17.54,.0,GOLD),
        (61.71,17.29,.0,HAMMERED), (61.13,16.62,.0,FRIEZE),
        (61.37,15.67,.0,BRONZE), (61.81,15.21,.0,MOON),
        (63.57,15.21,.0,BASALT)
    ]

    def ring(j,i,down=0):
        y,r,blend,_ = bands[j]
        a = i*pi/48.
        v = r*(1.+blend*(1./cos(a)-1.))
        return v*sin(a), y-down, v*cos(a)

    for i in range(-12,12):
        for j,(_,_,_,mat) in enumerate(bands[:-1]):
            a,b,c,d = ring(j,i),ring(j,i+1),ring(j+1,i+1),ring(j+1,i)
            scale = .69 if j in (2,11,17) else .37
            u = i*scale
            m.face(tint(mat,.919+.081*(i%2)),[a,b,c,d],
                   [(u,1),(u+scale,1),(u+scale,0),(u,0)],reverse=True)
            if i%4==0 and j<16:
                m.branch(BRONZE if j in (1,5,10,14) else SLATE,
                         ring(j,i,.223),ring(j+1,i,.223),.479,.462,6)
            if i%2==0 and j in (4,8,12):
                # Gilt leaves on the darker side of each rib.
                boss = ring(j,i,.448)
                x,y,z = boss
                m.profile(BRONZE,x,z,[(y-.659,.11),(y-.28,.71),(y+.525,.34)],8)
                m.profile(GOLD,x,z,[(y-.856,.063),(y-.56,.33),(y-.44,.224)],8,caps=True)
        if i%4==0:
            x,y,z = ring(16,i)
            m.branch(HAMMERED,(x,y,z),(x*.913,59.,z*.913),.426,.234,8)
            m.profile(GOLD,x*.913,z*.913,[(57.89,.063),(58.42,.527),(59.21,.19)],9,caps=True)
            # Diamond-shaped copper frame on each of the tapering bays.
            for j in (-2,2):
                mid = ring(9,i+2,.316)
                m.branch(HAMMERED,mid,ring(7,i+2+j,.374),.094,sides=5)
                m.branch(HAMMERED,mid,ring(11,i+2+j,.374),.094,sides=5)
    return m


def consoles():
    """Curled braces under the upper arcade, with a downward-pointing mask."""
    m = Part()
    m.box(BASALT,(0.,26.36,0.),(8.812,1.73,8.76),bevel=.416)
    m.box(FRIEZE,(0.,27.127,0.),(9.71,1.066,9.82),repeat=9)
    m.box(BRONZE,(0.,27.71,0.),(10.217,.391,10.229))
    for s in (-1,1):
        x = s*3.562
        path = [(18.09,1.526,1.248),(21.17,2.522,1.113),(22.162,3.64,.93),
                (22.51,5.071,.876),(21.922,5.864,.697),(21.41,5.379,.462)]
        for a,b in zip(path,path[1:]):
            m.branch(HAMMERED,(x,a[0],a[1]),(x,b[0],b[1]),a[2],b[2],8,caps=True)
        m.branch(BRONZE,(x,22.26,4.491),(x,25.78,3.686),.493,1.324,8)
        flower(m,(x,22.511,5.946),.786,9,True)
    with m.place((0,25.387,5.416)):
        flower(m,(0,0,0),1.931,12,True)
        for s in (-1,1):
            m.branch(BRONZE,(s*.929,.421,-.289),(s*3.102,1.961,.034),.371,.164,6)
        m.profile(GOLD,0,0,[(-2.519,.031),(-1.716,.342),(-.448,.211)],8,caps=True)
    return m


def pennon():
    """Hanging military cloth with an embroidered eye, pinned to a spar."""
    m = Part()
    for i in range(8):
        def hem(k,v):
            x = (k-4)*.428
            return x, 24.046-v*(20.371-.936*abs(x)), .184+.317*cos(1.657*k+.359*v)
        for j in range(12):
            a,b = j/12.,(j+1)/12.
            m.face(SILK,[hem(i,b),hem(i+1,b),hem(i+1,a),hem(i,a)],
                   [(i/8,b),((i+1)/8,b),((i+1)/8,a),(i/8,a)])
    m.branch(BRONZE,(-2.16,24.,0.),(2.16,24.,0.),.167,sides=8,caps=True)
    for s in (-1,1):
        m.branch(BRONZE,(s*1.733,24.,0.),(s*1.733,24.33,-1.831),.144,sides=6)
    return m
