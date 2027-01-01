"""Lanka's last field, between the two watch walks.

Scales are in metres. The two sides use the same stock of sal beams
and reed panels as the earlier siege but these return walls are lower,
broken in places and sunk into shallow banks. The central road remains
clear for the two moving teams.
"""
from math import cos, pi, sin, sqrt, tau
from random import Random

from ashfield import BURNT, MAPLE, rib, smoke, wheel
from contact import contact, trunk
from dawnwater import CLAY, GREY, GRIT, SLATE, tyre
from flight_earth import band
from fortress import (BLOOD, BRONZE, CORD, GOLD, HEM, IRON, IVORY,
                      LACQUER, PLATE, WOOD, cloth, rectangle)
from mesh import Part, add, mul, sub, tint, unit
from rivers import stone, tuft
from suvela import chipped, slabs

SILT = ('947456', 7)
BARK = ('633927', 3)
RUSH = ('b4874e', 3)
CLASP = ('ca8d46', 4)


def mound(x, z, ruined):
    shoulder = .956+.162*cos(1.13*x)+.193*sin(1.94*x+z*1.32)
    foot = .77+.32*abs(cos(1.418*x))
    rise = band(z,-3.16,-.79)*band(z,3.31*foot,.313)
    gap = (1.-.786*band(abs(x-.76),2.341,.617)) if ruined else 1.
    return (.313+.791*shoulder)*rise*gap*band(abs(x),4.614,2.713)-.193


def loam(ruined):
    """Use the district floor on the disturbed soil so its traced light
    and wear continue without a seam at the foot of the earthworks."""
    m = Part()
    rng = Random(45379 if ruined else 65891)
    prev = []
    def point(x,z):
        y = mound(x,z,ruined)
        slope = band(y,.0,.174)
        n = unit((slope*(mound(x-.11,z,ruined)-mound(x+.11,z,ruined)),.22,
                  slope*(mound(x,z-.11,ruined)-mound(x,z+.11,ruined))))
        ash = .211+.331*(.5+.5*sin(2.3*x+1.4*z))
        shade = 1.-ash*band(y,.0,.741)*(1.-band(abs(z),.215,1.496))
        return (x,y,z),n,shade
    for i in range(34):
        u = (i-16.5)*.287
        row = []
        for j in range(21):
            z = (j-10)*.356+rng.uniform(-.081,.07)
            x = u+rng.uniform(-.063,.061)
            row.append(point(x,z))
        for a,b,c,d in zip(prev,prev[1:],row[1:],row):
            positions,normals,shade = zip(a,b,c,d)
            m.face((1.,1.,1.,.5),positions,normals=normals,shade=shade)
        prev = row
    return m


def bank(ruined):
    m = Part()
    rng = Random(1497 if ruined else 1785)
    for j in range(12):
        x = (j-5.5)*.649
        z = .717+.323*sin(2.116*j)
        p = x,mound(x,z,ruined)-.127,z
        h = rng.uniform(.241,.729)
        chipped(m,rng,p,.611,h,.582,GREY if j%3 else SILT)
    for j in range(27):
        x,z = rng.uniform(-3.976,3.863),rng.uniform(.956,2.154)
        p = x,mound(x,z,ruined)-.073,z
        s = rng.uniform(.171,.391)
        chipped(m,rng,p,s*1.243,.76*s,s,SLATE if j%2 else GREY)
        if j%3:tuft(m,rng,p,rng.uniform(.437,.836),6)
    return m


def screen():
    """A handwoven revetment. The rods change sides at every upright."""
    m = Part()
    for j in range(9):
        x = (j-4)*.761
        top = 2.376+.237*sin(1.37*j)
        m.branch(BARK,(x,-.141,.0),(x,top,.0),.134,.087,7,caps=True)
        m.branch(MAPLE,(x,top-.021,.0),(x+.035,top+.139,.0),.089,.014,6)
        for y in (1.106,1.962):
            m.profile(CORD,x,.0,[(y-.066,.127),(y,.139),(y+.066,.127)],6)
    for i in range(10):
        last = None
        for j in range(17):
            x = (j-8)*.3805
            z = .164*cos(j*pi*.5+i*pi)
            y = .768+.123*i+.064*cos(1.297*x)+.053*x
            p = x,y,z
            if last:
                m.branch(tint(RUSH,.634+.361*sin(i*4.063)),last,p,.063,.064,4)
            last = p
    return m


def broken():
    """A torn panel sags under a broken yoke. Six reed ends still catch
    on the nearest upright and the remaining lash hangs into the gap."""
    m = Part()
    p = [(-3.141,2.214,-.073),(-2.096,2.739,.127),(-1.188,1.943,-.078),
         (-.261,.859,.733),(2.177,.781,.157),(2.918,1.586,.192)]
    for i,a in enumerate(p):
        rib(m,(a[0]+.137,-.17,a[2]-.371),a)
    for i in range(9):
        for a,b in zip(p[:3],p[1:3]+[p[3]]):
            u = add(a,(.0,-.413-.117*i,.157*cos(i*pi)))
            v = add(b,(.0,-.413-.117*i,.157*cos(i*pi)))
            if b==p[3]:v = add(v,(.333*cos(1.13*i),.391+.064*i,.144))
            m.branch(RUSH,u,v,.061,.036,5,caps=True)
    for i in range(3):
        u = (.414*i-.516,.243,.073+i*.277)
        v = (3.623-.281*i,.41+.32*i,.153*i)
        m.branch(BURNT,u,v,.156,.097,7,caps=True)
        rib(m,v,add(v,(.29-.114*i,.518,.486*i)))
    return m


def axle():
    """A heavy split-rim wheel and the half of the transverse axle still
    attached to it. Torn cloth hangs from the two surviving ribs."""
    m = Part()
    with m.place((1.13,.862,.531),.427):
        wheel(m)
    m.branch(BURNT,(1.074,.846,.34),(-2.161,.13,-.172),.137,.176,9,caps=True)
    for i in range(2):
        root = -1.13+i*1.64,.28,.1
        tip = add(root,(-.73,.678+.631*i,-.187))
        rib(m,root,tip)
        m.branch(WOOD,root,add(root,(-.73,-.313,1.146)),.133,.073,7)
        m.branch(BARK,root,add(root,(.18,-.363,-.227)),.181,.152,8)
    def torn(u,v):
        y = .951+.631*u
        x = -1.86+1.64*u
        drop = v*(.684+.169*cos(11.14*u)+.13*u+.143*sin(23.4*u))
        return x+.479*drop, y-drop+.123*sin(pi*u), -.058+.274*v+.046*sin(u*43.)
    cloth(m,HEM,18,5,torn)
    m.branch(WOOD,torn(0.,.0),torn(1.,.0),.093,.071,7)
    return m


def buckler(m, origin, yaw, scale=1.):
    """A circular shield with a raised boss, bronze rim and six studs."""
    with m.place(origin,yaw,scale):
        m.profile(IRON,.0,.0,[(-.041,.397),(.0,.418),(.049,.404)],15)
        m.profile(LACQUER,.0,.0,[(.021,.391),(.086,.271),(.117,.089)],15)
        m.profile(BRONZE,.0,.0,[(.111,.11),(.184,.07),(.194,.037)],9,caps=True)
        for i in range(6):
            a=i*tau/6
            m.profile(CLASP,.243*sin(a),.243*cos(a),[(.076,.041),(.127,.023)],6,caps=True)


def litter():
    """The thin steel heads lie flat, below any actor's movement."""
    m = Part()
    rng = Random(47317)
    for i in range(9):
        p = rng.uniform(-.713,.726),.025,(i-4)*.619
        a = rng.uniform(-1.21,1.32)
        d = sin(a),.012,cos(a)
        b = add(p,mul(d,rng.uniform(.611,1.19)))
        m.branch(MAPLE,p,b,.019,.022,5,caps=True)
        m.branch(IRON,b,add(b,mul(d,.19)),.053,.002,5,caps=True)
        for j in range(2):
            root = add(p,mul(d,.091+.142*j))
            m.branch(CORD,root,add(root,mul(d,.093)),.031,.026,5)
    buckler(m,(-.517,.022,1.14),.671,.881)
    return m


def volley():
    """The eastern wings of each shaft still protrude from the bank."""
    m = Part()
    rng = Random(5651)
    for i in range(9):
        p = (-3.043+.67*i,.41+.19*cos(i*2.611),.673)
        d = unit((rng.uniform(-.51,.67),rng.uniform(.33,.99),.538))
        b = add(p,mul(d,rng.uniform(.778,1.138)))
        m.branch(MAPLE,p,b,.019,.013,6,caps=True)
        m.branch(CLASP,add(b,mul(d,-.14)),add(b,mul(d,-.071)),.019,.021,5)
        across = unit((d[2],0.,-d[0]))
        for side in [-1.,1.]:
            tail = add(b,mul(d,-.064))
            tip = add(b,mul(d,-.22))
            m.face(IVORY,[tip,tail,add(b,mul(across,.063*side)),add(tip,mul(across,.037*side))])
    return m


def cover(seed):
    """The jagged front is kept clear of the rescuer's standing mark."""
    m = Part()
    rng = Random(1729+seed)
    for j in range(3):
        x = (j-1)*.743
        y = .971+.263*sin(1.391*j+seed)
        z = -.132+.086*cos(seed+1.13*j)
        p = (x,-.093,z)
        rock = SLATE if j%2 else SILT if seed==2 else CLAY
        if seed==0:
            slabs(m,rng,p,.781,y,.571,.163*j,rock)
        else:
            slabs(m,rng,p,.701,y*(.721 if seed==1 else .526),.573,.224*j,rock)
            if j==1:slabs(m,rng,(x,y*.487,z),.617,.361,.424,-.229,SILT)
    if seed==2:
        for i in range(4):
            a = -1.31,.11+i*.19,.27+.06*cos(2.37*i)
            b = 1.111,.16+i*.177,.29
            m.branch(BARK,a,b,.119,.076,8,caps=True)
        for j in [-1.,1.]:
            x = .881*j
            m.branch(BARK,(x,-.031,.346),(x,.799,.476),.079,.057,7,caps=True)
            m.branch(CORD,(x,.513,.429),(x,.613,.446),.087,.081,7,caps=True)
    for i in range(11):
        p = -1.17+.241*i,rng.uniform(-.06,.063),.351+.143*rng.random()
        s = rng.uniform(.123,.344)
        chipped(m,rng,p,s,s*.89,.72*s,GREY if i%3 else GRIT)
    for i in range(17):
        x,z = rng.uniform(-1.174,1.181),rng.uniform(.321,.726)
        s = rng.uniform(.036,.136)
        stone(m,rng,(x,.0,z),(1.541*s,s,s),6)
        if i%3==0:tuft(m,rng,(x,-.013,z),rng.uniform(.219,.514),6)
    for k in range(seed+1):
        p = -.634+.137*k,.217,.117
        q = add(p,(.671-.36*k,.611+.076*k,.451))
        m.branch(BARK,p,q,.017,.011,6)
        m.branch(GOLD,q,add(q,(.057-.031*k,.07,.039)),.019,.017,6)
    # Scale normals as well as positions. Clearances are specified in
    # world axes and include all the loose stone and grass.
    limits = (1.27,.921,.686)
    scale = tuple(r/max(abs(p[i]) for p in m.vertices) for i,r in enumerate(limits))
    result = Part()
    for v in m.vertices:
        p = tuple(q*k for q,k in zip(v[:3],scale))
        n = unit(tuple(q/k for q,k in zip(v[3:6],scale)))
        result.vertices[(*p,*n,*v[6:])] = len(result.vertices)
    result.triangles.extend(m.triangles)
    return result


def chip(m,rng,p,r):
    start = rng.uniform(.0,tau)
    upper,lower = [],[]
    for i in range(5):
        a = start+i*tau/5
        s = rng.uniform(.71,1.23)*r
        lower.append(add(p,(1.41*s*sin(a),-.19*r,s*cos(a))))
        upper.append(add(p,(.81*s*sin(a),s*.54,.71*s*cos(a))))
    apex = add(p,(r*.21,r,-r*.13))
    paint = rng.choice((CLAY,GRIT,SLATE,SILT))
    for j in range(5):
        m.face(paint,[lower[j-1],lower[j],upper[j],upper[j-1]],shade=(.33,.33,.79,.79))
        m.face(paint,[upper[j-1],upper[j],apex],shade=(.79,.79,1.))


def scree():
    """Low gravel bands, threshed grass and cracked spokes under the
    dust. The nearest metre around the firing team remains undisturbed."""
    m = Part()
    rng = Random(2394)
    for i in range(93):
        z = rng.uniform(-31.19,6.471)
        x = (1 if i%2 else -1)*rng.uniform(3.416,16.23)
        width = rng.uniform(.39,1.341)
        for k in range(rng.randint(3,7)):
            s = rng.uniform(.023,.079)
            dx,dz = width*rng.uniform(-.713,.891),width*rng.uniform(-.891,1.147)
            at = x+dx,-.003,z+dz
            chip(m,rng,at,s)
        if abs(x)>9. or i%5==3:
            tuft(m,rng,(x,-.021,z),rng.uniform(.131,.391),5)
        if i%4==0:
            p = x,.019,z+.631
            m.branch(BARK,p,add(p,(.289,.01,.167+.394*cos(i))),.026,.017,5)
    return m


def guidon():
    m = Part()
    m.branch(WOOD,(.0,-.037,.0),(.0,3.091,.0),.054,.037,9)
    for y in (.187,1.617,2.89,3.052):
        m.profile(CLASP,.0,.0,[(y-.063,.054),(y-.031,.067),(y+.031,.067),(y+.063,.052)],8)
    m.profile(GOLD,.0,.0,[(3.084,.07),(3.161,.104),(3.331,.007)],8)
    m.branch(PLATE,(-.147,3.068,.0),(.922,3.068,.0),.042,.036,8,caps=True)
    for x in (.051,.327,.541,.802):
        m.branch(CORD,(x,3.101,.044),(x,2.993,.041),.019,.019,6)
    def brocade(u,v):
        drop = 1.047+.089*(1.-abs(2*u-1.))+.041*cos(2*pi*u)-.143*u**3
        return .036+.79*u,3.048-v*drop,.051+.043*sin(11.1*u+.773*v)+.019*sin(16.14*u)
    cloth(m,BLOOD,12,9,brocade)
    return m


def furrows():
    """A continuous curve for each pair of wheels around the command
    road. Bank the seams without raising the centre under the horses."""
    m = Part()
    for lane,(start,length,spread,frequency) in enumerate([(-32.,38.,2.73,.236),
             (-28.,34.,-3.27,.316),(-19.65,23.81,6.317,.351),(-25.,29.,-6.91,.246)]):
        for side in (-1,1):
            prev = []
            for j in range(81):
                t = j/80
                z = start+t*length
                angle = frequency*z+lane*2.61+.16*sin(.783*z)
                drift = 1.921*sin(angle)+.613*cos(.389*z)
                dx = frequency*1.921*cos(angle)-.238*sin(.389*z)
                x = spread+drift+side*.791*sqrt(1.+dx*dx)
                width = .236+.039*cos(j*2.361)+.052*sin(1.061*j)
                strength = .826*band(t,.0,.117)*band(t,1.,.827)
                row = []
                for u,h in [(-1.,.0),(-.57,.021),(-.279,.007),(.0,.0),(.463,.017),(1.,.0)]:
                    p = (x+u*width,.001*lane+.0011+h,z)
                    row.append((p,(u,z)))
                if prev:
                    for a,b,c,d in zip(prev,prev[1:],row[1:],row):
                        points,uv = zip(a,b,c,d)
                        m.face((.71,.46,.29,strength),points,uv=uv)
                prev=row
    return m


def footprint(bank=False):
    m = Part()
    if bank:
        rectangle(m,.0,.0,.0,3.39,1.627,.533,1.861)
        trunk(m,(-2.717,.0,.0),(-2.717,2.327,.0),.266,.393)
    else:
        contact(m,(.0,.0,-.038),(1.754,1.161),.637,solid=.531)
    return m


def shadow():
    m = Part()
    trunk(m,(.0,.0,.0),(.0,3.147,.0),.079,.496)
    contact(m,(.0,.0,.0),(.249,.183),.682,solid=.39)
    contact(m,(.417,2.61,.0),(.684,.463),.361,solid=.363)
    return m


def tattered():
    """Eight hanging strips of cloth torn from a long rampart pennant.
    The rod sits on two brass crooks embedded in the stone cornice."""
    m = Part()
    m.branch(BRONZE,(-1.014,6.086,1.991),(1.034,6.086,1.991),.066,.066,8,caps=True)
    for side in [-1.,1.]:
        x = .817*side
        m.branch(CLASP,(x,6.081,1.526),(x,6.086,2.137),.041,.071,7,caps=True)
        m.branch(IRON,(x,5.821,1.517),(x,6.086,1.977),.047,.041,6)
    edges = (3.807,3.31,3.083,2.06,2.781,4.016,3.78,3.89,3.12)
    for i in range(8):
        def fold(u,v):
            q = i+u
            x = -.738+q*.179+v*v*(.046*i-.161)
            drop = (1.-u)*edges[i]+u*edges[i+1]
            drop -= .78*sin(pi*u)*(i in (2,4))
            y = 6.091-v*drop
            z = 2.014+.091*sin(q*1.451+v*.79)+.133*v*sin(2.716*y)
            return x,y,z
        prev = []
        for row in range(12):
            v = row/11
            line = [(fold(u/3,v),((i+u/3)/8,v)) for u in range(4)]
            for a,b,c,d in zip(prev,prev[1:],line[1:],line):
                pts,uv = zip(a,b,c,d)
                m.face(tint(BLOOD,.677+.241*cos(2.141*i)),pts,uv=uv)
            prev = line
    return m


def ladder():
    """A ladder rests on the wall beside a splintered iron hoop."""
    m = Part()
    d = (-.271,4.847,-1.727)

    def p(side,t):
        return add((side*.517,-.103,3.261),mul(d,t))

    for s in [-1.,1.]:
        a,b = p(s,.0),p(s,1.)
        m.branch(BARK,a,b,.113,.086,8,caps=True)
        for j in range(8):
            t = .074+.121*j
            m.branch(PLATE,p(s,t-.014),p(s,t+.014),.122,.114,7)
    for j in range(8):
        t = .074+.121*j
        if j in (3,5):
            rib(m,p(-1.,t),p(-.43,t+.034))
            rib(m,p(1.,t),p(.54,t-.03))
        else:
            m.branch(MAPLE,p(-1.,t),p(1.,t),.076,.073,7)
    for j in range(4):
        x = .396+.153*j
        y = 1.187+1.163*j
        at = x,y,1.443
        tip = add(at,(.178+.174*sin(3.49*j),.34*cos(1.36*j),.931))
        dshaft = unit(sub(tip,at))
        m.branch(BURNT,at,tip,.032,.021,6,caps=True)
        m.branch(CORD,add(tip,mul(dshaft,-.166)),tip,.039,.023,6)
    return m


def collapse():
    """Dressed masonry from a shattered parapet. The spandrels above
    the passage and its nine metre fighting platform remain clear."""
    m = Part()
    rng = Random(76394)
    for i in range(9):
        x = (i-4)*.594
        y = .683+.314*sin(i*3.712)+.214*cos(i*1.17)
        z = 2.441+rng.uniform(-.627,.547)
        slabs(m,rng,(x,-.071,z),rng.uniform(.714,.917),y,.721,
              rng.uniform(-.447,.39),tint(SLATE,.673+.513*rng.random()))
        if i in (3,6):
            slabs(m,rng,(x,y*.686,z),.581,.791,.614,.447,CLAY)
    for j in range(41):
        s = rng.uniform(.071,.352)
        p = rng.uniform(-2.653,2.731),.0,rng.uniform(2.211,3.392)
        chipped(m,rng,p,s*1.71,s,s*1.373,CLAY if j%2 else SLATE)
    return m


def embers():
    """Half-burnt ladder rungs, iron straps and coals inside the scree."""
    m = Part()
    rng = Random(38583)
    for j in range(9):
        x = (j-4)*.243
        z = rng.uniform(2.844,3.236)
        a = x-.416,.21+.134*cos(j*1.463),z
        b = x+.313,.746+.119*sin(j*2.13),z+.173
        m.branch(BURNT,a,b,.136,.089,7,caps=True)
        for t in [.173,.687]:
            start = add(a,mul(sub(b,a),t))
            m.branch(IRON,start,add(start,mul(sub(b,a),.067)),.142-.04*t,.146-.04*t,7)
    for j in range(32):
        d = rng.uniform(-.931,.937)
        p = d,.011,rng.uniform(3.07,3.741)
        size = rng.uniform(.051,.141)
        chipped(m,rng,p,size*1.24,size,size,BURNT)
        if abs(d)<.71 and j%3:
            q = add(p,(.0,.81*size,.0))
            m.branch(('d34819',10),q,add(q,(.021,.013,.039)),size*.224,.011,4,caps=True)
    return m


def hearth():
    m = Part()
    last = []
    for i in range(25):
        a = tau*i/24
        row = []
        for r in (.021,.224,.479,.716,.888,1.):
            point = 2.531*r*cos(a),.0,3.284+1.793*r*sin(a)
            row.append((point,(r,a)))
        for a,b,c,d in zip(last,last[1:],row[1:],row):
            pts,uv = zip(a,b,c,d)
            m.face(IRON,pts,uv=uv)
        last = row
    return m


def fire():
    """Small tongues with closed sides. UV.y runs from the embers to
    each tip, UV.x changes phase and width at the base of the flame."""
    m = Part()
    rng = Random(6172)
    for j in range(16):
        x = rng.uniform(-.881,.783)
        z = rng.uniform(3.013,3.423)
        y = .083+rng.uniform(.0,.178)
        h = rng.uniform(.613,1.483)*(1.-.47*abs(x))
        r = rng.uniform(.112,.279)
        prev = []
        for i in range(6):
            row = []
            v = i*.2
            for k in range(6):
                a = tau*k/6
                width = r*(1.-.976*v**1.72)
                p = x+width*sin(a),y+v*h,z+width*cos(a)
                row.append((p,(j*.064,v)))
            if prev:
                for k in range(6):
                    pts,uv = zip(prev[k-1],prev[k],row[k],row[k-1])
                    m.face(BLOOD,pts,uv=uv)
            prev = row
    return m


def gate():
    # The cloth and debris remain after the fighting. The glow and
    # smoke are retired with the last teams rather than baked here.
    return {"CourtClimb":ladder(),"CourtTorn":tattered(),"CourtRuin":collapse()}


def battlegear():
    # The four colours, axles and wheel ruts recur from the first
    # assault to the final charge. Omit the late earthworks until needed.
    return {"CourtAxle":axle(),"CourtSparks":smoke(),"CourtDebris":litter(),
            "CourtGuidon":guidon(),"CourtTurns":furrows(),"CourtShade":footprint(),
            "CourtTyre":tyre(),"CourtPostShade":shadow()}


def parts():
    return {"CourtBank":bank(False),"CourtBreach":bank(True),"CourtScreen":screen(),
            "CourtRise":loam(False),"CourtCut":loam(True),"CourtScree":scree(),
            "CourtBroken":broken(),"CourtCover":cover(0),"CourtShelter":cover(1),
            "CourtVolley":volley(),"CourtBeam":cover(2),
            "CourtEmbers":embers(),"CourtFire":fire(),"CourtHearth":hearth(),
            "CourtLongShade":footprint(True)}
