"""Solid outcrops for the crossing, lookouts, and both bridge abutments."""
from math import sin, cos, tau, sqrt
from random import Random
from mesh import Part, add, tint, unit
from coast import GRANITE, SHALE, FERN, palm, spur, tree, cluster
from palace import BRONZE, FRIEZE, GOLD, urn, arch

OCHRE = ('b08661', 11)
SUNSET = ('946450', 11)


def channel_peak():
    """9.16 m half-span, matching the curved flight clearance envelope."""
    m = Part()
    rng = Random(274)
    # Cross-sections close to the silhouette are shaped to the exact
    # height limit. The lower faces are eroded into offset fingers.
    top = []
    for i in range(49):
        x = 9.16*(i-24)/24
        height = 10.*sqrt(max(0.,1.-abs(x)/9.16))
        notch = .254*abs(sin(x*2.24))+.136*abs(sin(x*4.17))
        top.append((x,height-min(notch,height*.17),rng.uniform(-.251,.341)))
    for s in (-1, 1):
        old = top
        for q, (height,depth) in enumerate(((.938,.181),(.649,.473),(.58,.416),
                                           (.566,.536),(.317,.647),(.168,.699),(-.12,.793))):
            line = []
            for j, (x,y,z) in enumerate(top):
                t = x/9.16
                u = 1.-abs(t)
                finger = .697*sin(x*1.47)+.331*cos(x*3.16+.311*q)
                a = z+s*(depth*(1.+4.79*u+finger)+.113*sin(j*3.761))
                b = y*height+u*(.232*sin(j*.746+.112*q)+.084*cos(j*2.71))
                line.append((x,b-.17-.446*(1.-u)*q/6,a))
            for i in range(48):
                coat = SHALE if q in (2, 5) else GRANITE if q<4 else SUNSET
                if q in (0,3) and sin(i*.523+s)>-.31:
                    coat = FERN if q==0 else OCHRE
                m.face(tint(coat, rng.uniform(.884,1.121)), (line[i], line[i+1], old[i+1], old[i]),
                       shade=(.72, .74, 1., 1.), reverse=s<0)
            old = line
        for i in range(14):
            x = (i-6.5)*1.21+rng.uniform(-.23,.23)
            rad = .54+.143*cos(i*3.17)
            maximum = 10.*sqrt(max(.01,1-(abs(x)+rad*1.61)/9.16))
            z = s*(1.071+(1.-abs(x)/9.)*2.8)
            p = (x,-.441,z)
            h = maximum*rng.uniform(.348, .834)+.3
            spur(m,rng,p,(rad,1.37),h,SHALE if i%2 else GRANITE,count=7,
                 top=GRANITE if i%3 else FERN)
            if i%3==0 and maximum>4.:
                for j in range(5):
                    cluster(m,(x,h-.561,z),j*2.43,.547,FERN)
        # Shelter the lower cliff in rubble and vary the high-water line.
        for i in range(18):
            x = (i-8.5)*.86+rng.uniform(-.23,.23)
            r = rng.uniform(.347,.716)
            depth = 1.76+3.17*(1.-abs(x)/9.16)
            p = x,-.62,s*(depth+rng.uniform(-.356,.451))
            spur(m,rng,p,(r,.86),rng.uniform(1.087,2.348),SHALE,count=5,top=GRANITE)
    return m


def headland():
    m = Part()
    rng = Random(8852)
    # A solid summit at local Y=5 for the sentries and the scout.
    spur(m,rng,(0,-.843,0),(3.413,3.251),5.843,GRANITE,count=15,flat=True,top=OCHRE)
    for j in range(20):
        a = tau*j/20
        base = (3.14*sin(a),-.6,2.87*cos(a))
        h = 3.616+.947*sin(a*4.316)
        spur(m,rng,base,(1.034,1.22),h,SHALE if j%3 else SUNSET,count=7,top=FERN)
        q = add(base,(.996*sin(a),-.102,1.138*cos(a)))
        spur(m,rng,q,(.944,1.019),h*rng.uniform(.28,.703),GRANITE,count=6)
    # Mats of salt grass and scree are kept off the two sentries' marks.
    for j in range(18):
        a = 2.4*j
        h = 4.985 if j%3 else 4.973
        p = (1.46*sin(a)-.154,h,1.819*cos(a))
        if j%4==0:
            spur(m,rng,p,(.246,.172),.106,GRANITE,count=6)
        for k in (-1,1):
            cluster(m,p,a+.756*k,.348+.156*cos(4.5*j),FERN)
    for j in range(8):
        a = tau*j/8
        q = (2.01*sin(a)-.254,3.284,2.092*cos(a))
        with m.place(q,a):
            for k in range(3):
                p = (k*.334-.341,0,.39)
                spur(m,rng,p,(.446,.573),1.04+.396*sin(3.73*j+k),SUNSET,count=6,top=FERN)
                for side in (-1,1):
                    cluster(m,add(p,(0,.863,.218)),side*1.265,.58,FERN)
    return m


def sandbar():
    """Local +Z points inland. Keep a clear bank for the bridge centre."""
    m = Part()
    rng = Random(7103)
    for i in range(17):
        x = (i-8)*2.66
        apron = 2.28*cos(i*.731)+.65*cos(i*3.716)
        z = 5.786+apron
        h = 1.063+.119*sin(i*2.437)
        if abs(x)<5.51:
            z = 3.864
        else:
            h += .446+.386*sin(i*2.707)
        spur(m,rng,(x,-.711,z),(2.854,4.294),h+.711,OCHRE,count=10,flat=True,top=OCHRE if abs(x)<5.51 else FERN)
        for j in range(3):
            p = (x+(j-1)*1.279,-.59,z-2.89-.473*cos(i*.784))
            spur(m,rng,p,(1.048,1.192),.664+rng.random()*.623,
                 rng.choice([SHALE,GRANITE,OCHRE]),count=7)
        if abs(x)>6.:
            if i%2:
                palm(m,(x,h-.12,z),1.28+.239*cos(i),i*1.71,True)
            else:
                tree(m,rng,(x-.214,h-.212,z+.016),1.13,i)
        spur(m,rng,(x,-.716,z+5.72),(3.776,5.31),h+1.28,GRANITE,top=FERN)
    return m


def signs():
    """Sampati's three golden points and the flowering terrace beyond."""
    m = Part()
    for i in (-1,0,1):
        with m.place((i*1.524,.46 if i==0 else -.91,.872)):
            m.profile(('994a36',0),0,0,[(-7.42,.978,.6),(-3.24,.783),(-2.971,.826),
                      (-2.61,.711),(-1.91,.642),(-.211,.632)],10,repeat=6)
            for y, size in ((-4.44,.944),(-3.052,.867),(-2.141,.822)):
                m.profile(FRIEZE,0,0,[(y,size),(y+.168,size-.01)],10,repeat=8)
            for k in range(8):
                with m.place(yaw=tau*k/8):
                    m.box(('ffbf74',9),(0,-1.13,.613),(.273,1.081,.068),repeat=1)
                    m.branch(BRONZE,(.223,-1.96,.63),(.223,-.163,.636),.054,.032)
            m.profile(GOLD,0,0,[(-.311,.776),(-.13,.891),(.04,.86),(.241,.684),
                      (.539,.616),(.687,.467),(1.01,.164)],14,flutes=.069)
            urn(m,0,.984,0,.691)
    grove = Part()
    rng = Random(775)
    grove.box(('845c47',0), (0,-1.91,0),(5.41,1.73,2.842),bevel=.14)
    grove.box(('698143',0), (0,-.984,0),(5.481,.127,2.891),bevel=.104)
    grove.box(FRIEZE, (0,-1.12,0),(5.612,.151,2.978),repeat=10)
    for i in range(-2,3):
        with grove.place((1.026*i,-2.972,-1.438),tau/2):
            grove.box(('54352b',0),(0,.694,.0),(.802,1.415,.119))
            grove.box(('ffc277',9),(0,.81,.092),(.451,.948,.101),repeat=1)
            arch(grove,.837,1.198,.342,.136,('ba7959',0),3)
            grove.box(('b67458',0),(.513,.769,.073),(.18,1.631,.211))
            grove.box(BRONZE,(.513,1.496,.121),(.294,.114,.226))
            for k in (-1,1):
                cluster(grove,(.31*k,1.971,.028),.81*k,.342+.14*cos(3.6*i+k),FERN)
    for j in range(5):
        x = (j-2)*1.009
        tree(grove,rng,(x,-.946,.04*cos(j*1.71)),.52+.076*cos(j),1.151*j)
        for k in range(7):
            cluster(grove, (x+.198*sin(k),.081+.201*cos(k),-.433),2.4*k,.369,
                    ('e17b42',8) if k%2 else ('f7b65c',8))
    return {"ThreeSpikes":m,"FlowerTerrace":grove}


def cloud():
    # A single rounded bank with a flatter underside. Smooth normals
    # preserve the soft rim when an observer flies above or under it.
    m = Part()
    rng = Random(577)
    for j in range(8):
        x = (j-3.5)*.201
        y = rng.uniform(-.19,.26)
        z = rng.uniform(-.21,.24)
        radius = 1.-.516*abs(x)
        last = []
        for k in range(7):
            lat = tau*(k/12-.25)
            rim = []
            for i in range(10):
                a = tau*i/10
                n = (cos(lat)*sin(a),sin(lat),cos(lat)*cos(a))
                pos = (x+n[0]*.354*radius, y+n[1]*radius, z+n[2]*.747*radius)
                rim.append((pos,unit((n[0]*2.82,n[1],n[2]*1.34))))
            if last:
                for i in range(10):
                    b = (i+1)%10
                    quad = [last[i],last[b],rim[b],rim[i]]
                    if k==1: quad.pop(1)
                    if k==6: quad.pop()
                    points, normals = zip(*quad)
                    m.face(('ffffff',0),points,normals=normals)
            last = rim
    return {"CloudBank":m}


def crossing():
    return {"WindwardCrag": channel_peak(), "LookoutRock": headland()}


def beaches():
    return {"Shore": sandbar()}
