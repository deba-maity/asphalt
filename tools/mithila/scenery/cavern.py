"""Split basalt, water-cut steps and mineral drapes for the cave search."""
from math import sin, cos, tau
from random import Random
from mesh import Part, tint
from coast import spur

BASALT = ('64737f',0)
SILT = ('796e66',0)
MICA = ('9ca8a1',0)
VEIN = ('b3916d',0)


def wall(seed):
    """Local +Z points into the passage. Stay within the old rubble strip."""
    rng = Random(seed)
    m = Part()
    for j in range(11):
        x = (j-5)*.308
        width = rng.uniform(.239,.547)
        height = rng.uniform(3.361,5.12)
        phase = rng.uniform(0.,tau)
        rim = []
        for k,(level,dz,r) in enumerate([(-.13,.02,1.12),(.19,.07,1.083),
                                          (.291,-.07,.947),(.3,.02,.979),
                                          (.65,-.09,.863),(.674,.12,1.05),
                                          (.831,.083,1.124),(1.16,.427,1.57)]):
            section = []
            for i in range(8):
                a = tau*i/8+.231*cos(x)
                y = height*level+.089*sin(phase+.41*k)*sin(a)
                u = x+width*r*sin(a)+.127*sin(.61*k+phase)
                v = .276*r*cos(a)+dz+rng.uniform(-.047,.042)
                section.append((u,y,v))
            if rim:
                for i in range(8):
                    paint = tint(SILT if k==5 else BASALT, .891+.12*sin(phase+2.41*i+.31*k))
                    shade = (.513,.477,.96,1.) if k in (1,4,6) else (1.,.95,.746,.743)
                    m.face(paint,[rim[i-1],rim[i],section[i],section[i-1]],shade=shade)
            rim = section
    for j in range(13):
        p = rng.uniform(-1.51,1.51),-.182,rng.uniform(.071,.426)
        spur(m,rng,p,(rng.uniform(.112,.398),.211),rng.uniform(.289,.647),
             SILT if j%3 else BASALT,count=5)
    return m


def drapes():
    m = Part()
    rng = Random(6157)
    for i in range(23):
        x,z = rng.uniform(-1.47,1.47),rng.uniform(-.934,.934)
        length = rng.uniform(.628,1.731)
        r = rng.uniform(.052,.177)*length
        tip = (x+.05,-length,z+.123)
        m.branch(tint(MICA,.723+.211*cos(i)),(x,.361,z),tip,r,.012,6)
        m.branch(BASALT,(x,.269,z),(x,-.427*length,z+.053),r*1.67,r*.669,6)
        if i%4==0:
            m.branch(VEIN,(x+.216,.071,z),(x,-.63*length,z+.172),r*.61,.018,5)
    return m


def forks():
    # A pier with a vaulted passage on each side. Only the fallen rubble
    # changes sides on the alternate route.
    m, stones = Part(), Part()
    rng = Random(527)
    for j in range(5):
        x = (j-2)*.416
        spur(m,rng,(x,-1.,-.176),(.509,1.14),rng.uniform(5.19,6.441),
             BASALT if j%2 else SILT,count=7)
        spur(m,rng,(x*.86,-.62,.79),(.39,.536),rng.uniform(1.975,4.36),BASALT,count=6)
    for side in (-1,1):
        for i in range(11):
            u = i/10.
            arch = 2.981-1.047*(2.*u-1.)**4+rng.uniform(-.236,.081)
            x = side*(1.01+3.888*u)
            spur(m,rng,(x,arch+.657,-.09),(.587,1.031),
                 3.17+rng.uniform(-.421,.341),BASALT,count=7)
            m.branch(SILT,(x,4.716,.474),(x+.162,arch-.081,.63),.427,.043,6)
        spur(m,rng,(side*4.612,-1.,0),(.837,1.324),6.313,SILT,count=8)
    for j in range(4):
        for i in range(6-j):
            x = (i-(5-j)*.5)*.643
            at = x,.676*j-.219,.147*cos(i*3.47)-j*.124
            r = rng.uniform(.523,.776)
            spur(stones,rng,at,(r,.814),1.517+rng.random()*.474,
                 rng.choice([SILT,BASALT,MICA]),count=6)
    for i in range(21):
        at = rng.uniform(-1.864,1.617),-.141,rng.uniform(.579,1.159)
        spur(stones,rng,at,(.347,.369),rng.uniform(.21,.722),SILT,count=5)
    return m,stones


def parts():
    fork, slide = forks()
    return {"BasaltFold":wall(311), "BasaltFlute":wall(479), "Calcite":drapes(),
            "EchoVault":fork, "Rockfall":slide}
