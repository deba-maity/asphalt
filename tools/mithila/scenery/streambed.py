"""Seasonal forest streams, from the ashrams to the pursuit.

Positions use the challenge coordinates. Keep each reach in its own
location file and instance the repeated leaves and plants in the scene.
"""
from math import cos, pi, sin, tau
from random import Random
from mesh import Part, add, sub, mul, unit, tint
from rivers import OAK, WOOD, ROPE, CANE, FIBRE, MUD, stone, tuft
from woodland import DARK, BARK, FROND, CANARY, MOSS, fern, ginger
from contact import contact

SILT = ('987056', 7)
SOIL = ('8b6d51', 0)
LOAM = ('837949', 0)
SURFACE = ('6d8c87', 0)
RUSH = ('7b8c47', 8)


def smooth(lo, hi, x):
    t = max(0., min(1., (x-lo)/(hi-lo)))
    return t*t*(3.-2*t)


def course(name, x):
    if name == 'watch':
        return 6.241+.39*sin(x*.54), 1.571
    if name == 'spring':
        return 1.451+.461*sin(x*.911), 1.201
    return -2.64+.094*sin(x*.85), 1.851+.141*sin(x)*sin(x*.426)


def shore(name, x, bank):
    """Meet the water on the same sampled contour at both sides."""
    bend, width = course(name, x)
    edge = .089*sin(x*2.31+bank*1.71)+.066*cos(x*4.17+bank*2.41)
    radius = {'spring':7.131,'watch':9.311,'ford':9.732}[name]
    end = smooth(.757,1.,abs(x)/radius)
    width = width*(1.-.761*end)
    return bend+(.31*sin(3.1*x)+.142*cos(1.91*x))*end+(width+edge)*bank


def water(name, start, end, h):
    m = Part()
    count = round((end-start)*2.386)
    last = []
    for i in range(count+1):
        x = start+(end-start)*i/count
        lo, hi = shore(name,x,-1), shore(name,x,1)
        row = []
        for j in range(7):
            t = j/6
            z = lo+(hi-lo)*t
            y = h+.005*sin(3.371*x+4.373*z)+.009*sin(t*pi)
            y -= (h-.029)*(2*t-1)**8
            row.append((x,y,z))
        if last:
            for j in range(6):
                m.face(SURFACE,[last[j],last[j+1],row[j+1],row[j]],
                       uv=[(u/count,v/6) for u,v in [(i-1,j),(i-1,j+1),(i,j+1),(i,j)]],
                       normals=[(0,1,0)]*4)
        last = row
    return m


def flats(name, radius):
    m = Part()
    last = []
    n = round(2*radius*2.386)
    for i in range(n+1):
        x = radius*(2*i/n-1)
        sides = []
        for side in (-1,1):
            z = shore(name,x,side)
            r = .104+.041*cos(x*2+side)+.024*sin(x*3.43+side)
            if name=='spring' and 1.88<abs(x)<3.42:
                r *= .47
            apron = .367+.151*cos(2.6*x+.821*side)
            row = [(x,.011,z-side*.186),(x,r*.53,z-side*.054),
                   (x,r,z+.079*side),(x,.028,z+apron*side),(x,-.047,z+side*(apron+.32))]
            if last:
                prior = last[0 if side<0 else 1]
                for k in range(4):
                    choice = SILT if k<2 else SOIL if k==2 else LOAM
                    m.face(choice, [prior[k],prior[k+1],row[k+1],row[k]],
                           shade=(.742,1.,.939,.861),reverse=side<0)
            sides.append(row)
        if last:
            m.face(('b48766',7),[last[0][0],last[1][0],sides[1][0],sides[0][0]],
                   shade=(.731,.69,.726,.742))
        last = sides
    for side in (-1,1):
        # Return the two loose banks into the grass at the end of the stream.
        x = radius*side
        a,b = shore(name,x,-1),shore(name,x,1)
        last = []
        for j in range(9):
            z = a+(b-a)*j/8
            row = [(x-.173*side,-.033,z),(x+.017*side,.146,z),(x+.664*side,-.081,z)]
            if last:
                for k in range(2):
                    m.face(SILT,[last[k],row[k],row[k+1],last[k+1]],
                           shade=(.56,.57,.94,.947),reverse=side<0)
            last = row
    rng = Random(214)
    for i in range(int(radius*27)):
        x = rng.uniform(-radius,radius)
        side = -1 if i%2 else 1
        p = x,.007,shore(name,x,side)+side*rng.uniform(.24,.684)
        tuft(m,rng,p,rng.uniform(.087,.216),3)
    for s in (-1,1):
        z = course(name,s*radius)[0]
        for j in range(9):
            a = tau*j/9
            p = s*(radius+.324+.418*cos(a)),.0,z+.568*sin(a)
            stone(m,rng,p,(.37,.458 if j%2 else .292,.419),6)
            if j%2==0:
                rushes(m,rng,p,.723)
        ginger(m,(s*(radius+.663),.0,z+.419),1.461,s,True)
    return m


def rushes(m, rng, base, size):
    """Node-tipped reeds with blades folded back into the stream."""
    x,y,z = base
    tuft(m,rng,base,size*.86,5)
    for j in range(3):
        a = rng.uniform(.0,tau)
        r,h = size*rng.uniform(.12,.31), size*rng.uniform(.76,1.31)
        tip = (x+r*sin(a),y+h,z+r*cos(a))
        top = add(tip,(.034*cos(a),size*.129,.029*sin(a)))
        m.branch(RUSH,base,tip,.014,.01,4)
        m.branch(('ae783c',8),tip,top,.024,.014,5,caps=True)


def watch():
    """The two routes through the Sutikshna channel share one shoreline."""
    rng = Random(2137)
    m = flats('watch',9.311)
    for side in (-1,1):
        for i in range(40):
            x = -9.116+i*.462+rng.uniform(-.08,.08)
            z = shore('watch',x,side)
            r = rng.uniform(.164,.39)
            high = 1.88<abs(x)<6.93
            stone(m,rng,(x,-.019,z+.062*side),(r,.097 if high else .217,.82*r),6)
            if not high and i%2:
                rushes(m,rng,(x,-.013,z-.16*side),rng.uniform(.42,1.07))
            if not high and i%4==0:
                ginger(m,(x,.0,z+.371*side),.89,x,i%3==1)
    # The lamp reveals heel marks at y=.148 above these three stones.
    for x,z in [(3.33,7.65),(5.02,6.19),(3.86,4.51)]:
        stone(m,rng,(x,.001,z),(.692,.136,.591),12)
    return {'WatchShore':m, 'WatchStream':water('watch',-9.311,9.311,.041)}


def path_point(u, side):
    points = [(2.723*side,3.), (2.69*side,-2.43), (-2.961,-6.73), (-6.804,-10.214)]
    i = min(2,int(u*3))
    x,z = points[i]
    a,b = points[i+1]
    length = ((a-x)**2+(b-z)**2)**.5
    return (x+(a-x)*(u*3-i),.0,z+(b-z)*(u*3-i)), ((b-z)/length,.0,(x-a)/length)


def stair(side):
    """At Panchavati, retain the exact three bends in the walkable path."""
    m = Part()
    rng = Random(663)
    count = 27 if side>0 else 41
    previous = []
    for i in range(count):
        t = i/(count-1)
        p,across = path_point(t,side)
        if side>0:
            for k in (-1,1):
                d = .31*k+rng.uniform(-.047,.047)
                q = add(p,mul(across,d))
                stone(m,rng,q,(rng.uniform(.28,.392),rng.uniform(.062,.097),.407),7)
        else:
            rail = [add(p,mul(across,k*.454)) for k in (-1,1)]
            for a,b in zip(previous,rail):
                m.branch(OAK,a,b,.047,.047,6)
            previous = rail
            p = add(p,(.0,.021,.0))
            origin = add(p,mul(across,-.718))
            end = add(p,mul(across,.708))
            m.branch(BARK if i%2 else WOOD,origin,end,.084,.096,9,caps=True)
            for k in (-1,1):
                cap = add(p,mul(across,k*.728))
                m.branch(OAK,add(cap,mul(across,-k*.058)),cap,.081,.079,7,caps=True)
                for j in range(2 if i%3==0 else 1):
                    d = k*(.429+j*.058)
                    m.branch(FIBRE,add(p,mul(across,d)),add(p,mul(across,d+.037)),.103,.104,9)
    return m


def trough():
    """The bindings sit outside the two grips at +/- .136 m. Local +Z
    stretches between the live hand pivot and the end of the chute."""
    m = Part()
    for j in range(7):
        a = (j/6-.5)*2.34
        x,y = .109-.146*cos(a),.146*sin(a)
        m.branch(tint(CANE,.87+.132*cos(2.41*j)),(x,y,0),(x,y,1.),.037,.038,8,caps=True)
    for side in (-1,1):
        m.branch(OAK,(.077,.136*side,-.013),(.077,.136*side,1.032),.041,.041,9,caps=True)
        m.branch(FIBRE,(.108,.136*side,.016),(.108,.136*side,.993),.012,.013,6)
    for j in range(5):
        for k in range(3):
            z = .133+.2*j+.013*k
            last = None
            for i in range(13):
                a = (i/12-.5)*2.913
                p = (.109-.184*cos(a),.184*sin(a),z)
                if last:
                    m.branch(ROPE if k!=1 else FIBRE,last,p,.013,.012,5)
                last = p
    return m


def sluice():
    """The water accelerates past the end of the cane chute and drops
    exactly .514 m past the mouth. X is across the flow, Y is world up."""
    m = Part()
    last = []
    for j in range(31):
        channel = min(1.,j/16)
        u = max(.0,(j-16)/14)
        z = .781*channel+.219*u
        y = .084-.349*channel-.117*u-.481*u*u
        r = .093-.029*u+.029*u**8
        ring = [(r*sin(tau*i/8),y+.028*cos(tau*i/8),z) for i in range(8)]
        if last:
            for i in range(8):
                uv = [(k/8,v/30) for k,v in [(i,j-1),(i+1,j-1),(i+1,j),(i,j)]]
                m.face(SURFACE,[last[i-1],last[i],ring[i],ring[i-1]],uv=uv)
        last = ring
    return m


def blade(m, base, tip, across, colour):
    """Curve a leaf around a raised midrib so it reads in a glancing view."""
    delta = sub(tip,base)
    lo = add(add(base,mul(delta,.29)),(0,.036,0))
    hi = add(add(base,mul(delta,.64)),(0,.051,0))
    for side in (-1,1):
        a = add(add(lo,mul(across,.786*side)),(0,-.021,0))
        b = add(add(hi,mul(across,.857*side)),(0,-.029,0))
        for back in (False,True):
            m.face(colour,[base,lo,a],shade=(.412,.653,.583),reverse=back)
            m.face(colour,[lo,hi,b,a],shade=(.653,1.,.793,.583),reverse=back)
            m.face(colour,[hi,tip,b],shade=(1.,.831,.793),reverse=back)


def guide(side):
    """The two marker posts keep the same socket and hand clearance."""
    m = Part()
    x,z = 3.328*side,1.774
    m.branch(WOOD,(x,-.063,z),(x,.997,z),.067,.062,10,caps=True)
    for j in range(5):
        y = .714+.041*j
        m.profile(FIBRE if j%2 else ROPE,x,z,[(y,.082),(y+.019,.087),(y+.041,.081)],10)
    if side>0:
        rng = Random(731)
        for j in range(5):
            p = x+.226+.027*sin(j*2.24),.931+.093*j,z+.021*cos(j*1.712)
            r = .221-.021*j
            stone(m,rng,p,(r,.076,.781*r),8)
        m.branch(OAK,(x,.918,z),(x+.417,.918,z),.054,.047,7,caps=True)
    else:
        end = (x-.481,1.171,z+.017)
        m.branch(BARK,(x,.966,z),end,.062,.031,7,caps=True)
        for j in range(9):
            a = tau*j/9
            tip = add(end,(.342*sin(a),.111+.163*cos(2.91*j),.327*cos(a)))
            across = mul((cos(a),0,-sin(a)),.103)
            blade(m,end,tip,across,FROND if j%3 else CANARY)
        m.branch(OAK,end,add(end,(.0,-.272,.0)),.014,.01,5)
        flower(m,add(end,(.0,-.176,.0)),.071)
    return m


def spring():
    m = flats('spring',7.131)
    rng = Random(8161)
    for side in (-1,1):
        for j in range(31):
            x = -6.871+.461*j
            z = shore('spring',x,side)
            clear = 1.513 < abs(x) < 3.713 or abs(x)<.816
            stone(m,rng,(x,.003,z),(.29,.085 if clear else .133,.182),6)
            if not clear and j%2==1:
                tuft(m,rng,(x,.021,z+.181*side),rng.uniform(.142,.243),6)
            if abs(x)>5.35 and j%2==0:
                rushes(m,rng,(x,.0,z),.372)
    for side in (-1,1):
        # The trough drains into the socket at (+/-4.677, .111, -.193).
        x,z = 4.677*side,-.193
        for j in range(9):
            a = tau*j/9
            stone(m,rng,(x+.551*sin(a),.0,z+.453*cos(a)),(.24,.128,.211),6)
        m.profile(SILT,x,z,[(.023,.49),(.039,.377),(.046,.34)],13,caps=True)
    # Keep the two independently draining halves on opposite sides of a
    # low spine. The active channel drops alongside the stones.
    for j in range(9):
        stone(m,rng,(.041*sin(2.143*j),.0,.116+.343*j),(.29,.204,.288),7)
    return {'SpringGully':m, 'SpringShingle':stair(1), 'BanyanStair':stair(-1),
            'ShingleSign':guide(1), 'BanyanSign':guide(-1),
            'CaneTrough':trough(), 'SpringJet':sluice(),
            'WestRun':water('spring',-7.131,.0,.117),
            'EastRun':water('spring',.0,7.131,.117)}


def fallen_trunk():
    """Follow Rama's animated foot height, including the rise and the
    landing on the other bank. The broken fork stays to the left."""
    m = Part()
    rng = Random(4271)
    last = []
    for i in range(29):
        q = .539+4.189*i/28
        t = max(.0,min(1.,(q-.949)/(4.311-.949)))
        x = -2.871+1.429*t
        height = (.243+.21*sin(pi*t))*smooth(.674,1.253,q)*(1.-smooth(4.068,4.673,q))
        p = x, height-.317, -q
        row = []
        for j in range(16):
            a = tau*j/16
            radius = 1.+.047*sin(3*a+2.39*t)+.033*cos(7*a+t)
            dx = sin(a)*radius*.477
            dy = cos(a)*radius*.317
            # A worn flat down the upper side of an otherwise curved log.
            if cos(a)>.61:
                dy = .317-.033*sin(a)**2
            n = unit((sin(a)*.779,cos(a),-.241*sin(a)))
            row.append((add(p,(dx,dy,.0)),n))
        if last:
            for j in range(16):
                dye = ('9b815d',3) if j in (0,1,2,15) else ('84603d',3)
                points,normals = zip(last[j-1],last[j],row[j],row[j-1])
                uv = [(u*.194,v*.171) for u,v in [(j-1,i-1),(j,i-1),(j,i),(j-1,i)]]
                shade = .901+.123*sin(5.61*j+.41*i)
                m.face(tint(dye,shade),points,normals=normals,uv=uv)
                if j in (14,15,1,2,3):
                    # Splinters along the bark. Keep the top of the trunk
                    # free at each footfall, with moss in the forked end.
                    a,b = last[j][0],row[j][0]
                    m.branch(DARK if j%2 else BARK,a,b,.021,.023,5)
                if j==14 and i in (7,11,15,21):
                    tuft(m,rng,row[j][0],.173,7)
        last = row
        if i in (7,16,22):
            u = add(p,(-.213,.124,.0))
            v = add(u,(-.563,.224,.249))
            m.branch(BARK,u,v,.123,.068,7)
            m.branch(('b58152',0),v,add(v,(-.019,.011,.006)),.067,.051,7,caps=True)
            m.branch(DARK,add(u,(-.34,.136,.151)),add(v,(-.163,.029,-.127)),.063,.018,6,caps=True)
            tuft(m,rng,(v[0]-.179,.007,v[2]+.213),.391,7)
    return m


def ford_reeds(direction):
    m = Part()
    rng = Random(847)
    for i in range(86):
        q = .939+.379*(i%10)
        x = .149+.777*(i//10)+.282*sin(4.41*i)
        centre = 2.71+sin((q-.949)*1.116)*.891*direction
        if abs(x-centre)<1.133:
            continue
        p = (x,.02,-q)
        if i%3==2:
            tuft(m,rng,p,.616,6)
        else:
            rushes(m,rng,p,rng.uniform(.427,.87))
    return m


def ford():
    m = flats('ford',9.732)
    rng = Random(1378)
    for side in (-1,1):
        for i in range(38):
            x = -9.467+.513*i
            z = shore('ford',x,side)
            lane = -3.76<x<-.633 or 1.58<x<4.418
            r = rng.uniform(.131,.391)
            stone(m,rng,(x,.008,z+.061*side),(r,.053 if lane else .137,.826*r),6)
            if abs(x)>5.871:
                if i%3:
                    rushes(m,rng,(x,.0,z-.163*side),rng.uniform(.42,.917))
                else:
                    fern(m,(x,.0,z+.311*side),.613,x,True)
        x = (-2.871 if side<0 else 2.716)-.652
        # The grass knot is still tied to the playable marker at y=.672.
        m.branch(BARK,(x,.0,-.78),(x,1.18,-.78),.058,.041,8,caps=True)
        m.branch(BARK,(x,.631,-.78),(x+.37,1.,-.78),.036,.026,7,caps=True)
    return m


def spray(m,base,yaw,length,width,rise,atlas,exposure):
    direction = sin(yaw),0.,cos(yaw)
    half = mul((cos(yaw),.226*sin(yaw*4.27),-sin(yaw)),width)
    foot = mul(half,.527)
    tip = add(add(base,mul(direction,length)),(0.,rise,0.))
    n = unit((direction[0],.61+.171*rise,direction[2]))
    m.face((.71,exposure,.674,(32+atlas)/255.),
           [sub(base,foot),add(base,foot),add(tip,half),sub(tip,half)],
           uv=[(.016,.983),(.984,.983),(.984,.017),(.016,.017)],
           normals=[n]*4,shade=(.511,.565,1.,.975))


def puddle():
    """A narrow rim outside the expanding hoof rings on all three pools."""
    m, surface, plants = Part(), Part(), Part()
    rng = Random(1347)
    outline = []
    for i in range(48):
        a = tau*i/48
        r = .921+.037*sin(3*a)+.024*cos(5*a)+.019*cos(11*a)
        x,z = 1.61*r*sin(a),2.131*r*cos(a)
        outline.append((x,z))
        if i%3==0 and abs(x)<1.323:
            stone(m,rng,(1.071*x,.009,1.071*z),(.173,.084,.149),5)
        if i%3==2:
            tuft(m,rng,(1.017*x,.014,1.01*z),.219,4)
        if i%3!=1 and abs(x)<1.317:
            p = (1.093*x,.016,1.101*z)
            for j in range(4):
                spread = a-.917+.611*j
                spray(plants,p,spread,rng.uniform(.231,.657),.341,rng.uniform(.177,.493),j%3,.617)
    for i,(x,z) in enumerate(outline):
        u,v = outline[i-1]
        rim = [(u,.0,v),(x,.0,z)]
        for j,(r,y,dye) in enumerate([(.872,.006,SOIL),(.971,.029,MUD),(.998,.043,SILT),
                                        (1.047,.018,MUD),(1.113,-.036,LOAM)]):
            outer = [(r*u,y,r*v),(r*x,y,r*z)]
            if j:
                m.face(dye,[rim[0],outer[0],outer[1],rim[1]],shade=(.671,.856,.891,.717))
            rim = outer
        points = [(0,.031,0),(u,.024,v),(x,.024,z)]
        uv = [(.5+a/3.61,.5+b/4.32) for a,y,b in points]
        surface.face(SURFACE,points,uv=uv,normals=[(0,1,0)]*3)
    return m,surface,plants


def flower(m, p, height):
    """Five white, overlapping petals with a filament heart."""
    with m.place(p,scale=height):
        for j in range(5):
            a = tau*j/5
            mid = .54*sin(a),.29,.54*cos(a)
            offset = .36*cos(a),0,-.36*sin(a)
            for back in (False,True):
                m.face(('fff2c9',8),[(0.,0.,0.), sub(mid,offset), (sin(a),.381,cos(a)),add(mid,offset)],
                       shade=(.694,1.13,1.133,.91),reverse=back)
        m.branch(('ffbb43',8),(0.,0.,0.),(0.,.33,0.),.253,.179,6,caps=True)


def hedge(width, high, blossom):
    """Three-sided fans of leaves let shafts of light through the hedge."""
    m,leaves,shade = Part(), Part(), Part()
    rng = Random(177 if blossom else 277)
    foliage = Random(631 if blossom else 471)
    n = round(width/.19)
    for j in range(n+1):
        x = width*(j/n-.5)
        h = high*(.632+rng.random()*.368)
        p = x,-.023,rng.uniform(-.091,.083)
        end = x+.107*sin(j*2.613),h,p[2]+.117*cos(2.*j)
        m.branch(('7a5731',8),p,end,.027,.013,5)
        for k in range(6):
            a = j*.72+k*2.4
            root = add(p,mul(sub(end,p),.216+k*.144))
            r = rng.uniform(.164,.367)
            tip = add(root,(r*sin(a),.147,r*cos(a)))
            m.branch(('627034',8),root,tip,.013,.007,4)
            for i in range(2):
                b = a-.67+.936*i
                length = .171+.084*sin(i*1.913+j*2.412)
                side = mul((cos(b),.121*sin(i),-sin(b)),length*.337)
                step = min(1.,.611+.09*i)
                centre = add(root,mul(sub(tip,root),step))
                point = add(centre,(sin(b)*length,.074+.103*sin(i*2.212),cos(b)*length))
                dye = tint(CANARY if k>3 else FROND if k>1 else MOSS,
                           .96+.053*sin(i*2.419+k*1.48))
                blade(m,centre,point,side,dye)
            # Use the same wind map as the grove. Spray bases overlap
            # the physical branch and its two outer whorls of leaves.
            rise = foliage.uniform(.126,.297) if k<5 else foliage.uniform(.076,.151)
            spray(leaves,root,a,foliage.uniform(.31,.621),.267,rise,(k+j)%3,.418+.071*k)
            if k in (0,3):
                spray(leaves,add(p,(.0,.055,.0)),a+.817,.411,.391,.363*high,k//3,.429)
        if j%2==0:
            contact(shade,p,(.76,.739),.353,count=8)
            contact(shade,end,(.61,.537),.182,count=7)
        if j%2==0:
            tuft(m,rng,(x,.0,.114),.41,6)
        if blossom and (j%3==1 or j%5==0):
            flower(m,end,.126)
            flower(m,add(end,(.067,-.052,.046)),.096)
    return m,leaves,shade


def screen(key, width, height, flowers=False):
    hedge_mesh, branches, shade = hedge(width,height,flowers)
    return {key:hedge_mesh, key+'Leaves':branches, key+'Shade':shade}


def stepping(dry):
    """Ochre litter is noisy. The opposite side of the hedge is moss."""
    m = Part()
    rng = Random(615)
    bed = ('99572a',0) if dry else ('729e41',0)
    row = []
    for i in range(27):
        a = tau*i/27
        r = rng.uniform(.728,1.123)
        row.append((r*sin(a),.013,r*cos(a)))
    for i,p in enumerate(row):
        q = row[i-1]
        m.face(bed,[(0.,.041,0.),q,p],shade=(.92,.68,.71))
        m.face(bed,[q,(1.114*q[0],-.071,1.133*q[2]),(1.114*p[0],-.071,1.133*p[2]),p],
               shade=(.69,.579,.581,.72))
    for i in range(117 if dry else 82):
        a = i*2.4
        r = rng.random()**.5
        p = r*sin(a),.043-.027*r,r*cos(a)
        if not dry:
            tuft(m,rng,p,.083+.097*r,4)
            continue
        with m.place(p,rng.uniform(.0,tau),rng.uniform(.061,.147)):
            dye = (rng.choice(['d67931','e6a243','ca6938','ab5525']),0)
            for side in (-1,1):
                m.face(dye,[(0.,.11,.0),(0.,.0,.91),(.341*side,.251,.193),
                            (.286*side,.116,-.541)],reverse=side<0,shade=(.734,1.,.871,.913))
                m.face(dye,[(0.,.11,.0),(.286*side,.116,-.541),(0.,.067,-1.)],
                       reverse=side<0,shade=(.771,1.,.846))
    return m


def pursuit():
    rim, pond, leaves = puddle()
    return {'StagFord':ford(), 'FallenSal':fallen_trunk(),
            'CaneLeft':ford_reeds(-1), 'CaneRight':ford_reeds(1),
            'StagWater':water('ford',-9.732,9.732,.057),
            'HollowRim':rim, 'HollowWater':pond, 'HollowLeaves':leaves,
            **screen('StalkHedge',1.692,1.104)}


def garden():
    return {**screen('BloomHedge',4.728,.883,True), **screen('PostHedge',1.438,.469),
            'LooseLeaves':stepping(True), 'MossPad':stepping(False)}
