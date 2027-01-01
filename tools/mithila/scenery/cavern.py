"""Split basalt, water-cut steps and mineral drapes for the cave search."""
from math import sin, cos, tau, copysign
from random import Random
from mesh import Part, tint
from coast import spur
from rivers import stone
from palace import arch, flower, shaft, BRONZE, GOLD
import karst
import refuge
from woodland import ginger

BASALT = ('64737f',0)
SILT = ('796e66',0)
MICA = ('9ca8a1',0)
VEIN = ('b3916d',0)
CALCITE = ('8caaa8',1)
POOL = ('69a8b8',2)


def passage(bent):
    """The search has a narrower winding entry and four straight chambers.
    Each metre of floor and ceiling follows the existing guide line."""
    m = Part()
    r = 3.63 if bent else 5.18
    last = []
    for j in range(-8,32):
        shift = 1.468*sin(j*.507) if bent else 0.
        row = []
        for i in range(17):
            p = (i-8)/8
            x = r*p
            edge = abs(p)**9
            rill = sin(2.371*j+1.771*x)+.54*cos(4.14*x+j)
            y = .006+.002*rill+edge*.037*(1.16+.37*rill)
            row.append((shift+x,y,-j))
        for x,y in [(r+.41,.981),(r,3.276),(r-.831,4.737),(.0,5.27),
                    (-r+.831,4.61),(-r,3.218),(-r-.316,1.102)]:
            row.append((shift+x+.271*sin(j+y*4.512),y+.289*cos(j*1.62+.414*x),-j))
        if last:
            for i in range(len(row)):
                k = (i+1)%len(row)
                if i<16:
                    values = [.93-.47*abs((t-8)/8)**4 for t in (i,i,k,k)]
                    paint = ('77736d',0)
                else:
                    values = (.65,.71,.76,.67)
                    paint = tint(BASALT,.87+.097*cos(i*1.763+j*.514))
                m.face(paint,[last[i],row[i],row[k],last[k]],shade=values)
        last = row
    for z in (7.94,):
        m.face(('20272f',0),[(-10,0,z),(10,0,z),(10,8,z),(-10,8,z)],shade=(1.,1.,.51,.57))
    return m


def landing(wide):
    """Keep both jump and sonar tiles level at their original Y. The
    smaller, submerged tile stays below the water until it is sounded."""
    m = Part()
    rng = Random(227 if wide else 431)
    rx,rz = (1.56,1.61) if wide else (.821,.814)
    path = []
    for i in range(24):
        a = tau*(i+rng.uniform(-.196,.196))/24
        shape = rng.uniform(.952,1.041)
        x = copysign(abs(sin(a))**.713,sin(a))
        z = copysign(abs(cos(a))**.713,cos(a))
        path.append((rx*shape*x,rz*shape*z,.057*sin(a*3.51)+.039*cos(a*5.71)))
    last = []
    for y,r,shade in [(-.394,1.112,.481),(-.171,1.041,.664),(-.128,.963,.531),
                      (-.11,1.014,.78),(-.049,.986,.91),(.0,.899,1.)]:
        row = [(r*x,y+depth*min(-y*3.17,1.),r*z) for x,z,depth in path]
        if last:
            for i in range(len(row)):
                k = (i+1)%len(row)
                m.face(tint(SILT,.921+.118*sin(i*7.13)),[last[i],last[k],row[k],row[i]],
                       shade=(old,old,shade,shade))
        last, old = row,shade
    for i in range(len(row)):
        m.face(('8b8876',0),[(0,0,0),row[i],row[(i+1)%len(row)]],shade=(1.17,.931,.931))
    return m


def strut():
    """The broken rib dips just below the current between two footholds."""
    m = Part()
    last = []
    for i in range(17):
        u = i/16
        z = 4*u
        x = .142*sin(u*8.11)+.061*cos(17*u)
        h = -.064-.157*sin(u*tau*.5)**2+.041*sin(23.*u)
        width = .314+.038*sin(u*31.)
        row = [(x+width*a,h+y,z) for a,y in [(-1.27,-.438),(-1.,-.093),
               (-.739,.0),(.614,.0),(1.,-.071),(1.199,-.438)]]
        if last:
            for k in range(1,len(row)):
                m.face(BASALT,[last[k-1],row[k-1],row[k],last[k]],shade=(.73,.81,.92,.764))
        last = row
    return m


def current():
    """Concentrate triangles on the stepping stones for the advancing wash."""
    m = Part()
    last = []
    for j in range(54):
        t = j/53
        row = []
        for i in range(30):
            x = -5.884+i*11.768/29
            near, far = karst.rift_edge(x), karst.rift_edge(x, True)
            y = .068-.103*abs(2.*t-1.)**23
            row.append((x,y,near+t*(far-near)))
        if last:
            for i in range(1,len(row)):
                m.face(POOL,[last[i-1],last[i],row[i],row[i-1]],uv=[(u/29,v/53)
                    for u,v in [(i-1,j-1),(i,j-1),(i,j),(i-1,j)]],normals=[(0,1,0)]*4)
        last = row
    return m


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
        stone(m,rng,p,(rng.uniform(.112,.398),rng.uniform(.247,.583),.211),count=6)
    for j in range(7):
        x = rng.uniform(-1.376,1.37)
        level = rng.uniform(.14,1.33)
        m.branch(tint(CALCITE,.79+.127*cos(j)),(x,level,.167),
                 (x+.17*cos(j),level+rng.uniform(.217,.54),.401),.136,.053,5,caps=True)
    return m


def drapes():
    m = Part()
    rng = Random(6157)
    for i in range(16):
        x,z = rng.uniform(-1.47,1.47),rng.uniform(-.934,.934)
        length = rng.uniform(.514,1.576)
        r = rng.uniform(.052,.177)*length
        rings = [(1.273,r*1.484,.48),(-.13*length,r*1.21,.68),
                 (-.47*length,r*.656,.871),(-.56*length,r*.673,.77),(-length,r*.078,1.084)]
        m.profile(tint(CALCITE if i%4==0 else MICA,.79+.13*cos(i)),x,z,rings,6,flutes=.176)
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


def end():
    """Close only the passages which do not look into the grove."""
    m = Part()
    m.face(('20272f',0),[(-10,0,0),(10,0,0),(10,8,0),(-10,8,0)],shade=(1.,1.,.51,.57))
    return m


def corridor():
    """The next room is visible through three receding arches.

    These bays sit between the last cave tread and the face of the flower
    portal. Use the actual courtyard medallion, scaled for this smaller
    opening. Nothing in the vestibule emits a light like the puzzle lamps.
    """
    m = Part()
    m.box(SILT, (0., .077, -4.917), (6.122, .282, 6.091))
    for j in range(9):
        z = -2.31-j*.615
        for i in range(-3,4):
            tile = tint(refuge.CREAM if abs(i)==2 else SILT, .807+.092*cos(i+2.765*j))
            m.box(tile, (i*.659, .211, z), (.653, .059, .607))
    for s in (-1,1):
        m.box(refuge.ROSE, (2.34*s, 2.361, -4.983), (.282, 4.77, 6.146))
        m.box(refuge.PEACOCK, (s*.996, .243, -4.799), (.086, .009, 5.612))
        for j in range(3):
            x, z = s*(1.746-.093*j), -3.376-1.572*j
            shaft(m,x,z,3.622,.174)
            m.box(BRONZE, (x, .321, z), (.462, .184, .521), bevel=.062)
            m.box(refuge.WARM, (s*2.171, 1.93, z+.245), (.076, 2.847, 1.238))
            m.branch(GOLD, (x, 3.261, z), (s*1.083, 3.848, z), .044, .107)
        with m.place((s*1.43, .253, -5.17), s*.611, .739):
            m.profile(refuge.PEACOCK,0,0,[(0,.387),(.199,.474),(.389,.429),(.557,.386)],10,caps=True)
            m.profile(GOLD,0,0,[(.429,.44),(.516,.455)],10)
            for j in range(5):
                ginger(m, (.17*sin(2.41*j), .49, .27*cos(j*2.41)), .96+.39*cos(j), 2.4*j, j==1)
    m.box(BASALT, (0., 4.451, -4.762), (5.164, .171, 7.692))
    m.box(refuge.ROSE, (0., 2.33, -8.404), (7.135, 4.769, .313))
    for i in range(3):
        with m.place((0,3.683,-3.54-i*1.88)):
            m.box(refuge.PEACOCK, (0.,.231,.0), (4.63,.611,.473))
            m.box(GOLD, (0.,-.031,.0), (4.614,.046,.526))
            flower(m, (0.,.16,.28), .26, 7, True)
    return m


def threshold():
    """The first glimpse of the next courtyard through a cleft, beyond
    the playable end of the last chamber. No lamps inside the puzzle."""
    m = Part()
    rng = Random(761)
    for j in range(5):
        m.box(tint(SILT,.86+.047*j),(0,.049*j,-.427*j),(3.641,.098,.538),bevel=.035)
    for side in (-1,1):
        # A shallow flared vestibule with deeper supports visible in relief.
        for i in range(3):
            with m.place((side*(1.585+.29*i),.084*i,-i*.982),-side*.181):
                shaft(m,.0,.0,3.417,.311,i==0)
                m.box(BRONZE,(0,.34,.0),(.872,.176,.884),bevel=.073)
        m.box(SILT,(side*3.716,2.74,-.567),(4.386,5.861,.724))
        for i in range(7):
            height = rng.uniform(3.42,6.34)
            x = side*(2.376+.453*i)
            spur(m,rng,(x,-.497,.32*cos(i*3.41)),(.784,1.054),height,BASALT,count=7)
            spur(m,rng,(x,-.261,.719+rng.random()*.458),(.641,.632),
                 rng.uniform(.716,2.237),SILT,count=6)
        m.branch(GOLD,(1.591*side,.837,.276),(1.591*side,3.161,.276),.019,.029,6)
        # Two branches of the sheltered orchard, seen against the light.
        with m.place((side*1.78,2.02+.217*side,-2.384)):
            twig = ('845638',3)
            m.branch(twig,(.0,-1.74,.0),(.0,.87,.0),.134,.083,7)
            for j in range(3):
                tip = (-side*(.71+.37*j),.29+.441*j,.237*cos(2.31*j))
                m.branch(twig,(.0,-.41+.37*j,.0),tip,.083,.023,6)
                with m.place(tip):
                    for i in range(16):
                        u = .527*cos(i*3.71)
                        v = .312*sin(i*2.73)
                        dx = .253*cos(i*5.34)
                        y = .253*sin(i*5.34)
                        z = .13*sin(i*1.887)
                        m.face(('edb434',8),[(u-dx,v-y,z),(u+y*.32,v-dx*.32,z+.062),
                                             (u+dx,v+y,z),(u-y*.32,v+dx*.32,z+.019)])
                    m.profile(('ffb446',4),.072,.0,[(-.12,.009),(.0,.093),(.115,.048)],7)
    for i in range(3):
        with m.place((0,.084*i,-.982*i)):
            arch(m,3.244+.415*i,2.716-.219*i,1.013,.537,BRONZE,7)
    m.box(SILT,(0,4.741,-.268),(5.534,1.731,1.217),bevel=.072)
    for y,r in [(3.841,.574),(3.954,.642),(4.192,.754)]:
        m.box(GOLD,(0,y,.191),(4.697,.047,r))
    for i in range(5):
        flower(m,((i-2)*.748,4.053,.594),.388 if i==2 else .215,8,True)
    return m


def parts():
    fork, slide = forks()
    return {"BasaltFold":wall(311), "BasaltFlute":wall(479), "Calcite":drapes(),
            "EchoVault":fork, "Rockfall":slide, "CaveMouth":passage(True),
            "CaveEnd":end(), "GroveHall":corridor(), "HemaDoor":refuge.medallion(),
            "EchoPassage":passage(False), "RiftStone":landing(True), "EchoStone":landing(False),
            "RiftSpine":strut(), "RiftStream":current(), "GroveThreshold":threshold(),
            **karst.parts()}
