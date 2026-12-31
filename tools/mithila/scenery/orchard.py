"""The journey home. All crowns use the existing animated branch atlas."""
from math import sin, cos, tau
from random import Random
from mesh import Part, add, sub, mul, unit, tint
from coast import spur, SHALE, GRANITE, FERN, cluster
from woodland import MOSS, FROND

BARK = ('715340', 3)


def orchard():
    m, leaves, fruit = Part(), Part(), Part()
    rng = Random(7176)
    trunk = [(0,-.127,0),(.037,.154,-.078),(.142,1.07,.09),(.021,1.89,.154),
             (-.216,2.61,.171),(-.148,3.763,.268)]
    radii = [.387,.246,.17,.139,.089,.02]
    for i,(p,q) in enumerate(zip(trunk,trunk[1:])):
        m.branch(BARK,p,add(q,mul(sub(q,p),.063)),radii[i],radii[i+1],8)
    for i in range(7):
        a = tau*i/7
        m.branch(BARK,(0,.436,0),(.664*sin(a),-.063,.731*cos(a)),.131,.053,6)
    for j in range(11):
        angle = 2.4*j
        v = (sin(angle),0,cos(angle))
        side = (cos(angle),0,-sin(angle))
        reach = 1.42-.073*j
        end = add(mul(v,reach),(0,2.19+j*.147,0))
        origin = trunk[2+j//4]
        bend = add(add(origin,mul(sub(end,origin),.62)),mul(side,rng.uniform(-.217,.213)))
        m.branch(BARK,origin,add(bend,(0,.049,0)),.102,.059,6)
        m.branch(tint(BARK,1.22),bend,end,.063,.027,6)
        for sign in (-1,1):
            base = add(add(end,mul(side,sign*.363)),(0,.159,0))
            m.branch(BARK,bend,base,.046,.021,4)
            for k in range(7):
                a = angle+tau*k/7
                r = rng.uniform(.649,1.065)
                t = rng.uniform(-.516,.851)
                tip = add(base,(r*sin(a),t,r*cos(a)))
                half = mul((cos(a),0,-sin(a)),rng.uniform(.41,.659))
                root = mul(half,.556)
                normal = unit((sin(a),.574+.689*t,cos(a)))
                dye = (.58+.139*cos(a),.49+.022*j+.176*t,.737,(32.+(j+k)%3)/255.)
                leaves.face(dye,[sub(base,root),add(base,root),add(tip,half),sub(tip,half)],
                            uv=[(.019,.981),(.981,.981),(.981,.019),(.019,.019)],
                            normals=[normal]*4,shade=(.58,.58,1.,1.))
            if j>5:
                continue
            for i in range(3):
                p = add(base,mul(side,.121*(i-1)))
                tip = add(p,(.074*cos(j+i),rng.uniform(-.544,-.306),.086*sin(i*1.814)))
                fruit.branch(BARK,base,tip,.014,.007,4)
                with fruit.place(tip):
                    colour = ('ff9027',0) if (j+i)%3 else ('ffcb3a',0)
                    fruit.profile(colour,0,0,[(-.174,.021),(-.079,.082),(-.033,.063),(.014,.023)],7,caps=True)
    return {"FruitTree":m,"FruitCrown":leaves,"Mangoes":fruit}


def causeway():
    """Stone ramps climb to the two shores, leaving the centre in the surf."""
    m = Part()
    rng = Random(125)
    for i in range(33):
        f = i/32
        x = 30*f-15
        t = min(1., max(0., (abs(x)-6.5)/7.1))
        rise = 2.998*t*t*(3.-2*t)
        p = (x,rise,-10+3.618*cos(tau*x/68))
        yaw = .317*sin(tau*x/68)
        with m.place(p,yaw):
            m.box(('645348',11),(0,-.28-rise*.5,0),(1.096,1.425+rise,2.573),bevel=.113)
            for side in (-1,1):
                tinting = tint(('c8a16e',0),.928+.094*cos(i*2.338+side))
                m.box(tinting,(0,.299,.534*side),(1.013,.468,1.076),bevel=.07)
                m.box(('947451',11),(0,.351,1.196*side),(1.014,.581,.267),bevel=.054)
                if i%4==0:
                    m.box(('896748',11),(0,-rise*.5,1.362*side),(.567,1.673+rise,.582),bevel=.1)
                    m.branch(BARK,(0,.772,side*1.36),(0,1.397,side*1.36),.095,.068)
                    m.profile(('d3a053',4),0,side*1.36,[(1.212,.11),(1.397,.132),(1.521,.017)],7)
                elif i%4==2 and side<0:
                    m.branch(BARK,(0,.4,-1.23),(0,2.016,-1.23),.061,.036)
                    for back in [False,True]:
                        m.face(('ef8e33',6),[(0,2.,-1.23),(0,1.45,-1.23),(.52,1.412,-1.34),
                                             (.52,1.843,-1.34)],reverse=back)
                        m.face(('fac35e',6),[(.52,1.843,-1.34),(.52,1.412,-1.34),
                                             (.983,1.728,-1.216)],reverse=back)
                if i%2:
                    spur(m,rng,(0,-1.21-rise,1.538*side),(.673,.641),
                         1.681+rise,GRANITE,count=6)
    return m


def jatayu_memorial():
    """A winged stone at the place Jatayu fell, seen from Pushpaka."""
    m = Part()
    basalt = ('665449',11)
    ivory = ('fff3ce',0)
    for i in range(3):
        with m.place(yaw=.091*i):
            m.box(basalt,(0,.112+i*.232,0),(2.861-i*.419,.266,2.3-i*.316),bevel=.141)
    m.profile(('976447',11),0,0,[(.647,.882),(.764,.891),(.812,.669),
                                  (1.514,.462),(1.601,.637),(1.727,.612)],9)
    for side in [-1,1]:
        m.branch(ivory,(0,1.672,.163),(1.041*side,2.006,-.171),.234,.116,8)
        for i in range(7):
            t = i/6
            root = (side*(.168+.778*t),1.726+.251*t,-.18*t)
            tip = (side*(.579+1.464*t),2.033+.741*t*t,-.871-.351*t)
            m.branch(tint(ivory,.81+.188*t),root,tip,.147,.025,6)
        for i in range(8):
            x = side*.796*sin(.411*i)
            z = .794*cos(.411*i)
            m.profile(('f58337',0),x,z,[(.698,.083),(.787,.127),(.871,.057)],5)
    return m


def headwaters():
    """Two saddles, forested spurs and scree around the mouth of the river."""
    m = Part()
    rng = Random(94621)

    def mass(t):
        return max(0., 1.-t*t)**2

    def altitude(x, z):
        # Incise narrow gullies through bedding planes. A second ridge
        # behind the saddle keeps the skyline independent of the shoreline.
        p = x+.87*sin(.54*z+.38*x)+.43*cos(.93*z-.21*x)
        edge = 1.1*sin(.77*x)+.86*cos(.413*x-.37)+.34*sin(2.345*x+.112*z)
        v = z+edge
        u = v+.211*x
        ridge = (14.*mass((p+7.)/13.1)+9.1*mass((p-9.6)/11.6))*mass((u+4.)/10.3)
        ridge += 8.4*mass((p+16.)/8.5)*mass((v+2.)/11.)
        ridge += 4.71*mass((z-.65)/10.4)
        folds = .58*abs(sin(p*.71+v*.182))+.42*abs(sin(p*1.432-.189*v))
        ridge *= .844+.243*folds
        ridge += 2.62*mass((p-3.7)/6.9)*mass((v-5.8)/4.9)
        # Unbroken shelves alternate with tilted bands of exposed stone.
        ledge = ridge-.426*sin(1.016*ridge+.182*x+.327*v)
        ledge += .293*sin(x*1.391+v*1.743)+.114*cos(3.317*x-1.13*v)
        return ledge*max(.0, min(1., (22.6-abs(x))*.211))-.986

    grid = []
    for j in range(42):
        row = []
        for i in range(73):
            x = (i-36)*.641+rng.uniform(-.17,.17)
            z = 13.4-j*.759+rng.uniform(-.24,.24)
            y = altitude(x,z)
            if j in (0,41):
                y = -2.25
            p = x,y,z
            n = unit((altitude(x-.37,z)-altitude(x+.37,z),.74,
                      altitude(x,z-.37)-altitude(x,z+.37)))
            row.append((p,n))
        grid.append(row)
    for j in range(len(grid)-1):
        for i in range(len(grid[j])-1):
            a,b = grid[j][i:i+2]
            d,c = grid[j+1][i:i+2]
            for tri in ((a,b,c),(a,c,d)) if a[0][1]+c[0][1]<b[0][1]+d[0][1] else ((a,b,d),(b,c,d)):
                points,normals = zip(*tri)
                h = sum(p[1] for p in points)/3
                if max(p[1] for p in points)<-1.7:
                    continue
                slope = sum(n[1] for n in normals)/3
                if slope<.593:
                    colour = ('675d57',11) if h>8.3 else ('54544e',11)
                else:
                    colour = ('475839',11) if h<7.46 else ('5a7548',11)
                shade = [.727+.256*n[1]+.053*sin(.91*p[0]+2.417*p[1]) for p,n in tri]
                m.face(colour,points,normals=normals,shade=shade)
    # Give rooted canopy clusters a separate surface for the same branch
    # atlas as the orchards. Keep the steep escarpments exposed.
    leaves = Part()
    for j,row in enumerate(grid[6:26],6):
        for i,(p,n) in enumerate(row[1:-1],1):
            x,h,z = p
            if h<.48 or n[1]<.543 or rng.random()>.58 or (i+j)%2:
                continue
            size = rng.uniform(.683,1.353)
            base = add(p,(.067*size,.913*size,-.151*size))
            m.branch(BARK,add(p,(0,-.647,0)),base,.126*size,.04*size,4)
            for k in range(5):
                a = k*tau/5+2.14*i
                norm = unit((sin(a),.861,cos(a)))
                tip = add(base,(.867*size*sin(a),size*(.661+.313*sin(j*1.24+k)),
                                .867*size*cos(a)))
                width = mul((cos(a),0,-sin(a)),size*.941)
                s = mul(width,.451)
                dye = (.65,.714,.611,(32+(i+k+j)%3)/255.)
                leaves.face(dye,[sub(base,s),add(base,s),add(tip,width),sub(tip,width)],
                            uv=[(.017,.979),(.981,.979),(.981,.021),(.017,.021)],
                            normals=[norm]*4,shade=(.4,.4,1.,1.))
    return m,leaves


def island():
    # The level inner terrace carries the same huts, nest and trees on all
    # approaches. Sandy spits extend much farther than the shaded inlets.
    m = Part()
    rng = Random(74435)
    steps = 60
    rings = [[] for _ in range(7)]
    for i in range(steps):
        a = tau*i/steps
        sand = max(0.,sin(3*a-.723)+.38*cos(5*a+1.56))
        point = max(0.,cos(2*a+.376))**6
        r = 7.12+.211*sin(a*3)+.117*cos(a*6)+.09*sin(a*13)
        out = .388+.773*sand+1.864*point+rng.uniform(-.14,.17)
        for j,(radius,height) in enumerate([
                (3.691,1.057), (5.974,1.057), (r,1.057),
                (r+.311*out,.93-.12*sand), (r+.66*out,.644-.181*sand),
                (r+out+.33,.093), (r+out*1.264+1.137,-1.487)]):
            h = height if j<3 else height+.061*sin(2.18*i)
            rings[j].append((radius*sin(a),h,radius*cos(a)))
    for i in range(steps):
        k = (i+1)%steps
        m.face(('768547',11),[(0,1.057,0),rings[0][i],rings[0][k]],shade=(1.,.88,.88))
        for j in range(1,len(rings)):
            a,b = rings[j-1],rings[j]
            colour = (FERN,('476036',11),('958241',11),('ba975c',11),
                      ('dbc081',11),('856445',11))[j-1]
            shade = (.81, .855, .854, .797) if j>2 else (.82,.87,.91,.91)
            m.face(colour,[a[i],b[i],b[k],a[k]],shade=shade)
    for i in range(33):
        a = tau*i/33
        if sin(a*3-.723)>.635:
            continue
        p = rings[4][round(steps*i/33)]
        radius = rng.uniform(.411,1.138)
        for j in range(2):
            x,z = p[0]+.63*j*cos(a), p[2]-.63*j*sin(a)
            at = (x+j*.47*sin(a),-.71,z+j*.47*cos(a))
            r = (.78-.34*j)*radius
            spur(m,rng,at,(r,1.092*r),rng.uniform(1.13,1.724)-j*.316,
                 GRANITE if j else SHALE,count=5,top=FERN if not j else GRANITE)
    for i in range(30):
        a = 2.4*i
        tip = (6.11*sin(a),1.051,6.11*cos(a))
        for k in (-1,1):
            cluster(m,tip,a+k*.561,.621+.381*sin(i*1.53+k),MOSS if k<0 else FROND)
    summit = Part()
    spur(summit,rng,(0,-.771,0),(3.13,3.16),4.771,SHALE,count=13,top=FERN,flat=True)
    for j in range(14):
        a = tau*j/14
        p = (2.79*sin(a),-.68,2.641*cos(a))
        spur(summit,rng,p,(.99,1.126),3.014+.986*sin(2.731*j),GRANITE,count=7,top=FERN)
    ridge, canopy = headwaters()
    return {"GroveIsland":m,"CoastalKnoll":summit,"WesternGhats":ridge,"HillForest":canopy,
            "OceanRoad":causeway(), "JatayuStone":jatayu_memorial()}
