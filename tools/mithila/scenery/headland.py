"""A southern beach, weathered laterite headlands and an offshore sea arch."""
from math import pi, sin, cos, tau
from random import Random

from coast import spur, cluster
from contact import contact, trunk
from mesh import Part, add, mul, tint, unit
from pampa import vines
from rivers import tuft, stone
from woodland import fern


ROCK = ('886b52', 14)
RUST = ('99573a', 14)
SHADE = ('655446', 14)
SALT = ('b59470', 14)
REEDS = ('7c8e3e', 8)
OLIVE = ('526431', 8)


def apron():
    """Continuation of the playable sand in world space. The dry area
    under the offering starts at the existing ground height and ends
    past the furthest retreat of the breaking wave."""
    m = Part()
    profile = [(42.,-.008), (43.74,-.0254), (44.48,-.241), (45.84,-.74), (47.37,-1.19)]
    last = []
    for i in range(121):
        x = -79.+i*158./120
        offset = .172*sin(x*1.983)+.101*cos(x*1.141)
        row = [(x,y,z+(offset if j>1 else 0.)) for j,(z,y) in enumerate(profile)]
        if last:
            for j in range(1,len(row)):
                m.face(SALT, [last[j-1], last[j], row[j], row[j-1]])
        last = row
    return m


def tor():
    """An exposed rock spine with orange seams and a windward shoulder."""
    m = Part()
    rng = Random(221)
    towers = [(0.,.23,2.38,2.71,6.23), (-2.147,.47,1.88,1.76,4.46),
              (2.27,-.541,2.01,1.72,4.98), (.78,1.61,1.661,1.56,3.711),
              (-.846,2.07,1.25,1.34,2.78), (-3.56,-.57,1.337,1.371,2.39)]
    for i,(x,z,a,b,h) in enumerate(towers):
        spur(m,rng,(x,-.233,z),(a,b),h,[ROCK,RUST,ROCK,SHADE][i%4],
             count=10,top=('636935',14))
    for i in range(16):
        ang = i*tau/16
        size = rng.uniform(.62,1.5)
        x,z = 3.45*sin(ang),2.59*cos(ang)
        spur(m,rng,(x,-.17,z),(size*1.124,size*.776),size*1.52,rng.choice([ROCK,RUST,SHADE]))
        if i%3==1:
            cluster(m,(x,size*1.36-.29,z),ang,.89,OLIVE)
            cluster(m,(x,size*1.36-.29,z),ang-.68,.99,REEDS)
    return m


def tor_shade():
    m = Part()
    contact(m, (0,0,0), (5.541,4.512), .777, solid=.614)
    contact(m, (0,3.44,0), (4.841,3.862), .39, solid=.63)
    contact(m, (0,5.84,0), (2.482,2.71), .32, solid=.38)
    return m


def arch(mantle):
    """Weather a portal out of a continuous seam. The lower ring runs
    through the underside of the arch from one pier to the other."""
    m = Part()
    rng = Random(248)
    rings = []
    n = 28
    for i in range(n+1):
        u = -1.+2*i/n
        x = 6.41*u
        vault = max(0.,1.-(u/.624)**2)
        broad = .87+.37*cos(u*3.71)-.22*sin(5.27*u)
        h = 7.337+broad*.53+1.113*sin(4.*u+.33)+.57*cos(13*u)+rng.uniform(-.19,.19)
        h -= 2.52*abs(u)**3
        roof = -1.76+6.413*vault**.461+.218*sin(12.4*u)+.326*u
        # Slanted shoulders break the silhouette of the arch above each foot.
        z = .44*sin(2.61*u)+.377*cos(u*4.8)
        width = 1.526+.38*cos(u*4.8)+.31*sin(1.97*u)+rng.uniform(-.168,.164)
        row = []
        for k,(v,depth) in enumerate([(0.,-.47),(.08,-.94),(.51,-.814),(.558,-.988),(.89,-.87),
                (1.,-.48),(.96,.34),(.763,1.),(.433,.946),(.281,.74),(.229,.841),(.042,.706),(.0,.23)]):
            bend = .216*sin(u*6.3+v)+.186*cos(3.17*u+v*4.8)
            dx = .04*sin(3.7*k+u*8.23)+.168*v
            y = roof+(h-roof)*v+.09*sin(7.12*k+v+u*14.41)
            row.append((x+dx,y,z+width*depth+bend))
        if rings:
            prev = rings[-1]
            for j in range(len(row)):
                k = (j+1)%len(row)
                tinting = [SHADE,ROCK,SHADE,RUST,ROCK,('7f753e',14),SALT,
                           RUST,ROCK,SHADE,SHADE,ROCK,SHADE][j]
                shade = [.39,.61,.73,.93,.91,1.,.91,.79,.713,.53,.59,.393,.34]
                m.face(tint(tinting,.96+.122*sin(i*3.71)),
                       [prev[j],prev[k],row[k],row[j]],shade=(shade[j],shade[k],shade[k],shade[j]))
        rings.append(row)
    gallery(mantle,rings)
    for end in (0, -1):
        row = rings[end]
        center = tuple(sum(coords)/len(row) for coords in zip(*row))
        for i in range(len(row)):
            m.face(ROCK,[center,row[i],row[(i+1)%len(row)]],reverse=end==0)
    for flank in (-1,1):
        for i in range(7):
            x = flank*(5.184+rng.uniform(.051,2.832))
            z = rng.uniform(-2.157,2.158)
            size = rng.uniform(1.027,1.891)
            h = rng.uniform(2.119,7.16) if i<4 else rng.uniform(1.17,2.46)
            spur(m,rng,(x,-.71,z),(size,size*1.104),h,rng.choice([SHADE, ROCK,RUST]))
    for i in range(9):
        side = 1 if i%2 else -1
        x = side*rng.uniform(5.3,9.4)
        z = rng.uniform(-3.64,3.57)
        stone(m,rng,(x,-.549,z),(1.46,1.174,1.651),7)
    return m


def gallery(m, rings):
    """Salt-cut ledges embedded in the same folds as the offshore arch.
    The central vault remains open, seen from both southern camps.
    """
    rng = Random(24162)
    olive = ('868041',14)
    chalk = ('c8a475',14)

    def blend(a,b,t):
        return add(mul(a,1.-t),mul(b,t))

    def ridge(a,b,k,value,depth,height,colour):
        prev = []
        for i in range(a,b+1):
            edge = min(1.,(i-a+.117)/2.,(b-i+.126)/2.)
            d = depth*(.81+.217*cos(i*1.474))*(.133+.867*edge)
            f = value+.111*sin(i*.737+a)+.061*cos(i*.873+k)
            p = blend(rings[i][k],rings[i][k+1],f)
            h = height*(.861+.177*sin(i*1.613+k))*edge
            dx = .104*sin(.62*i)
            now = [add(p,(.0,-h,.513)),add(p,(dx,-h*.536,-.71*d)),
                   add(p,(dx-.071,h*.144,-d)),add(p,(.119*dx,.671*h,-.924*d)),
                   add(p,(.0,h*.867,.42))]
            if prev:
                light = [.54,.672,.921,1.036,.864]
                for j,ink in enumerate([SHADE,colour,chalk,olive]):
                    m.face(tint(ink,rng.uniform(.816,1.082)),
                           [prev[j],prev[j+1],now[j+1],now[j]],
                           shade=(light[j],light[j+1],light[j+1],light[j]))
            if i in [a+1,b-1] and h>.187:
                ledge = now[3]
                cluster(m,ledge,.973*pi,.694,OLIVE)
                tuft(m,rng,ledge,.554,7)
            if i%3==0 and depth>.57:
                vines(m,rng,now[3],rng.uniform(.741,1.774),pi)
            prev = now

    for row in [(0,8,1,.613,.819,.453,ROCK),(4,16,1,.47,.627,.31,RUST),
                (16,25,1,.424,.711,.261,SALT),(21,28,1,.863,.873,.481,ROCK),
                (3,14,3,.72,.437,.331,SALT),(13,24,3,.32,.713,.316,RUST),
                (22,28,3,.655,.587,.387,ROCK)]:
        ridge(*row)
    # A continuous fringe of scrub, with shoots down the rock face
    # where the sparse soil is still held by a seam of harder stone.
    for i in range(1,len(rings)-1):
        p = blend(rings[i][5],rings[i][6],rng.uniform(.086,.547))
        for j in range(3):
            start = add(p,(.087*(j-1),-.127,.134*j))
            cluster(m,start,2.444*i+2.171*j,rng.uniform(.477,1.12),REEDS if i%3 else OLIVE)
        q = rings[i][4]
        if i%4==0:
            tuft(m,rng,p,rng.uniform(.311,.774),8)
            vines(m,rng,q,rng.uniform(.7,1.226),pi)
        if i in (5,11,22):
            top = add(p,(.264,.987,.0))
            m.branch(('714031',3),add(p,(.0,-.176,.0)),top,.137,.049,5)
            for j in range(8):
                a = j*2.413+i
                tip = add(top,(.8*sin(a),.263+.243*cos(j*2.741),.714*cos(a)))
                m.branch(('815538',3),top,tip,.054,.026,4)
                cluster(m,tip,a,1.331,OLIVE if j%2 else REEDS)
                cluster(m,tip,a+1.403,.927,OLIVE)
    for sign in (-1,1):
        for i in range(12):
            x = sign*(4.097+.438*i)
            z = -2.451-.69*cos(2.143*i)
            height = rng.uniform(.821,2.42) if i<10 else .814
            spur(m,rng,(x,-.562,z),(.728,.691),height,
                 rng.choice([ROCK,SHADE,olive]),count=6,top=SALT)


def skerry():
    m = Part()
    rng = Random(312)
    for dx,dz,width,height in [(0.,0.,1.21,3.37), (1.56,.047,.88,2.127),
                              (-.62,.774,.972,1.533), (1.04,1.29,.657,1.47)]:
        spur(m,rng,(dx,-.636,dz),(width,width*.943),height,ROCK,top=SALT)
    for i in range(8):
        size = rng.uniform(.377,.97)
        x,z = 2.39*sin(i*2.4),1.73*cos(i*2.4)
        stone(m, rng, (x,-.417,z), (size,.861*size,.854*size), count=7)
    return m


def frond(m, rng, start, angle, length, drop, paint):
    """A fine central rib and two rows of tapering leaflets."""
    ray = (sin(angle),0,cos(angle))
    across = (cos(angle),0,-sin(angle))
    def mid(t):
        curl = .793*sin(pi*t)-drop*t
        return add(add(start, mul(ray,length*t)),(0,curl,0))
    for j in range(5):
        m.branch(paint,mid(j*.2),mid((j+1)*.2),.036-.004*j,.032-.004*j,3)
    count = 11
    for side in (-1,1):
        for j in range(count):
            a = (j+.042+.018*side)/count
            b = (j+1.127)/count
            span = (.27+.309*sin(pi*a))*rng.uniform(.85,1.07)
            downward = rng.uniform(.86,1.37)
            offset = add(mul(across,side*span), (0,-span*downward,0))
            # The leaflet tip turns along the rib as the blade falls.
            tip = add(mid(b+.111),offset)
            back = add(mid(b+.017),mul(offset,.821))
            colour = tint(paint,rng.uniform(.81,1.1))
            for flip in (False,True):
                m.face(colour,[mid(a),mid(b),tip,back],shade=(.64,.79,1.133,.941),reverse=flip)


def pandanus():
    """Leaning palm with a continuous tapered trunk and raised leaf scars."""
    m = Part()
    rng = Random(920)
    last = []
    for j in range(14):
        for offset,bulge,light in [(0.,.018,.683),(.167,.011,1.13),(.899,0.,.777)]:
            t = (j+offset)/14
            x,y,z = .9*t*t+.219*t,-.194+4.971*t,.368*sin(4*t)
            r = .247-.122*t+bulge+.051*(1.-t)**9
            row = []
            normals = []
            for i in range(9):
                a = tau*i/9
                row.append((x+r*sin(a),y,z+r*cos(a)))
                normals.append(unit((sin(a),.058,cos(a))))
            if last:
                for i in range(9):
                    k = (i+1)%9
                    uv = [(i/9,old_t*2.4),((i+1)/9,old_t*2.4),
                          ((i+1)/9,t*2.4),(i/9,t*2.4)]
                    m.face(('945e39',3),[last[i],last[k],row[k],row[i]], uv=uv,
                           normals=(normals[i],normals[k],normals[k],normals[i]),
                           shade=(old,old,light,light))
            last,old,old_t = row,light,t
    for j in range(14):
        a = j*2.4
        drop = .67+1.275*sin(.56+j*2.781)
        colour = tint(REEDS if j%3 else OLIVE,.97+.217*cos(j*.91))
        frond(m,rng,(1.13,4.741,-.269),a,2.421+.551*cos(j*.91),drop,colour)
    for j in range(6):
        a = tau*j/6
        base = (1.15+.131*sin(a), 4.791, -.286+.128*cos(a))
        m.profile(('a08a4a',8),base[0],base[2],[(base[1]-.329,.066),
            (base[1]-.284,.127),(base[1]-.131,.145),(base[1],.081)],6,caps=True)
    for j in range(12):
        ang = tau*j/12
        with m.place(yaw=ang):
            m.branch(('714a2c',3),(.0,.371,.16),(.144,-.071,.443),.074,.061,sides=5)
            if j%3==0:
                fern(m,(0,0,.42),.723,ang,True)
        tuft(m,rng,(.41*sin(ang),-.035,.41*cos(ang)), rng.uniform(.221,.58), 8)
    return m


def palm_shade():
    m = Part()
    contact(m, (0,0,0), (1.184,1.046), .718)
    contact(m, (1.13,4.73,-.269), (2.391,2.69), .148)
    trunk(m, (0.,0.,0.), (.39,2.581,.272), .376,.453)
    trunk(m, (.39,2.581,.272), (1.13,4.73,-.269), .337,.394)
    for j in range(14):
        a = 2.4*j
        span = 1.07+.314*cos(j*.91)
        y = 4.593+.621*sin(.56+2.781*j)
        contact(m,(1.13+span*sin(a),y,-.269+span*cos(a)),(.421,span*1.34),.293,a,count=8)
    return m


def shingle():
    """Pebbles, dry pandan leaves and salt-tolerant grasses, rooted above
    high water. One batch of small debris follows the rock line."""
    m, shadow = Part(), Part()
    rng = Random(23)
    for j in range(15):
        size = rng.uniform(.092,.422)
        x,z = rng.uniform(-2.3,2.3),rng.uniform(-.71,.69)
        stone(m,rng,(x,-size*.29,z),(size*1.287,size*.823,size*.92), count=7)
        contact(shadow,(x,0,z),(size*1.53,size*1.37),.593,solid=.447)
        if j%2:
            tuft(m,rng,(x+.15,-.026,z+.116),rng.uniform(.22,.54),8)
    for j in range(4):
        ang = rng.uniform(-pi,pi)
        root = (rng.uniform(-2.1,2.1),-.008,rng.uniform(-.51,.52))
        with m.place(root,yaw=ang), shadow.place(root,yaw=ang):
            a,b = (0.,0.,0.),(.26,.068,.566)
            c,d = (.38,.04,.812),(.639,-.018,1.128)
            m.branch(('9c7743',3),a,b,.034,.022,5)
            m.branch(('84613c',3),b,c,.022,.015,5)
            m.branch(('ad915f',3),c,d,.015,.006,5)
            contact(shadow,(.31,.031,.61),(.11,.678),.39,.51)
    return m, shadow


def overhang():
    """The rocky verge at the search party's first view of the sea."""
    m = Part()
    rng = Random(53)
    spur(m,rng,(-.672,-.373,.04),(1.759,1.271),.878,SHADE,count=11,top=ROCK)
    spur(m,rng,(.946,-.218,.017),(1.351,.969),.618,ROCK,top=SALT)
    for i in range(6):
        x = i*.672-1.814
        z = -.87-.251*cos(2.*i)
        size = rng.uniform(.26,.49)
        stone(m,rng,(x,-.113,z),(size,size*.77,size*.81),6)
        if i%2:tuft(m,rng,(x-.24,-.038,z-.08),size*1.18,9)
    return m


def foothold(sand):
    """Low crossing markers. Keep the centre and rim at the existing
    ground contact so the playable positions and clearance stay fixed."""
    m = Part()
    rng = Random(713 if sand else 72)
    paint = ('efc28c',0) if sand else ('a38f7f',7)
    rays = []
    n = 15
    for j in range(n):
        a = tau*(j+rng.uniform(-.21,.21))/n
        rays.append((.69*sin(a)*rng.uniform(.91,1.09),.741*cos(a)))
    last = []
    for y,scale,light in [(-.064,1.,.57),(.014,.837,.86),(.049,.41,1.041)]:
        row = [(u*scale,y+.026*u-.013*v,v*scale) for u,v in rays]
        if last:
            for j in range(n):
                k = (j+1)%n
                m.face(paint,[last[j],last[k],row[k],row[j]],shade=(old,old,light,light))
        last,old = row,light
    for j in range(n):
        m.face(paint,[(0,.051,0),row[j],row[(j+1)%n]],shade=(1.077,1.,1.))
    for j in range(5):
        ang = -.611+.243*j
        r = .483+rng.uniform(-.067,.051)
        at = (r*sin(ang),.0,r*cos(ang))
        size = rng.uniform(.052,.11)
        stone(m,rng,at,(size,size*.48,size*.67),5)
    return m


def parts():
    debris,shade = shingle()
    mantle = Part()
    tufts = Part()
    rng = Random(59214)
    for j in range(5):
        tuft(tufts, rng, (.393*cos(j*2.7),-.073,.217*sin(j*2.7)),.623+.26*sin(j*3.721),11)
    return {'SaltApron': apron(), 'WindTor': tor(), 'TideArch': arch(mantle), 'BreakerGarden': mantle,
            'Skerry': skerry(), 'SeaPalm': pandanus(), 'Shingle': debris, 'ShingleShade': shade,
            'WindwardGrass': tufts,
            'WindTorShade': tor_shade(), 'SeaPalmShade': palm_shade(),
            'SaltRim': overhang(), 'ShellStep': foothold(True), 'BasaltStep': foothold(False)}
