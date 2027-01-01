"""Parched river terraces separating the seven Vindhya search stages.

The rock pillar and its vegetation share transforms. Grass and quivering
leaves stay off the route so they cannot be mistaken for a green marker.
"""
from math import cos, sin, tau, copysign
from random import Random
from mesh import Part, add, sub, mul, tint
from rivers import stone, tuft
from streambed import spray
from coast import spur
from contact import contact

SHALE = ('684d42',0)
RUST = ('9e603b',0)
SAND = ('b17a54',0)
GREY = ('846751',0)
PALE = ('c59161',1)
BARK = ('775132',3)
TWIG = ('90643d',3)


def mud():
    """A tapered floor to join the new bends and pale bluffs.

    The central part is flat for the first approach and the landing
    under the wet flock. The asymmetric rim sinks into the forest floor.
    """
    m = Part()
    previous = []
    rng = Random(41598)
    count = 66
    angles = [tau*(i+rng.uniform(-.213,.213))/count for i in range(count)]
    for j in range(1,13):
        r = j/12
        row = []
        for a in angles:
            rough = .061*sin(7*a)+.047*cos(11*a)+rng.uniform(-.043,.081)
            radius = r*(1.+rough*.653*r)
            u,v = sin(a),cos(a)
            depth = (.121+.096*sin(u*6.31-v*5.65))*max(.0,r-.854)
            x = copysign(abs(u)**.524,u)
            z = copysign(abs(v)**.548,v)
            row.append((radius*x,-depth-.0006+.00018*cos(a*7)*r,radius*z))
        for i in range(count):
            if previous:
                m.face(('bf8c5d',3),[previous[i-1],row[i-1],row[i],previous[i]],
                       shade=(.932,.796,.787,.941) if j==11 else (1.,.982,.983,.97))
            else:
                m.face(('ba835f',3),[(0,-.0006,0),row[i-1],row[i]])
        previous = row
    return m


def root(m,leaves,rng,p,k):
    """A shear-pruned cliff shrub, one branch hanging over the stone."""
    yaw = rng.random()*tau
    d = (sin(yaw),0.,cos(yaw))
    start = add(p,(.0,-.231*k,.0))
    stem = add(p,mul((d[0]*.186,.491,d[2]*.23),k))
    top = add(p,mul((d[0]*.58,1.46,d[2]*.638),k))
    m.branch(BARK,start,stem,.151*k,.112*k,6)
    m.branch(BARK,stem,top,.108*k,.053*k,6)
    for i in range(6):
        a = yaw+2.416*i
        right = sin(a),0.,cos(a)
        length = k*(.803+.297*cos(i*4.728))
        base = top if i%2 else stem
        rise = -.276 if not i else .581+.417*cos(i*4.117)
        elbow = add(base,mul((right[0]*.412,.341,right[2]*.412),length))
        tip = add(base,mul((right[0],rise,right[2]),length))
        m.branch(BARK,base,elbow,.058*k,.041*k,4)
        m.branch(TWIG,elbow,tip,.042*k,.021*k,4)
        for j in range(7):
            heading = a+j*2.364
            extent = rng.uniform(.629,1.074)*k
            spray(leaves,tip,heading,extent,.789*k,(.211+.53*cos(j*2.862))*k,
                  rng.choice((0,0,1,2,2)),rng.uniform(.61,.959))


def tower():
    """Two generations of red sandstone along the abandoned waterline.

    The low fragments point back towards the old bank. Roots start at the
    actual centroid of the highest face, including each column's shear.
    """
    m, wood, leaves = Part(),Part(),Part()
    rng = Random(44716)
    blocks = [
        (-.843,.471,2.993,2.634,7.16,RUST,.927),
        (1.328,-1.481,2.715,2.463,9.25,SAND,1.36),
        (1.848,1.348,2.104,2.431,4.638,GREY,.711),
        (-2.512,-1.037,2.186,2.572,6.277,SAND,.0),
        (1.774,-2.841,1.164,1.421,8.633,SHALE,.0),
        (-2.173,2.087,1.521,1.578,2.32,RUST,.724),
        (.143,2.327,1.031,1.547,3.321,SAND,.0)]
    for i,(x,z,w,d,h,paint,plant) in enumerate(blocks):
        spur(m,rng,(x,-.156,z),(w,d),h,paint,count=9,top=tint(PALE,1.-.033*i),flat=True)
        if plant:
            centre = list(m.vertices)[m.triangles[-3]][:3]
            root(wood,leaves,rng,centre,plant)
            with wood.place(centre):
                for j in range(4):
                    a = j*2.714
                    tuft(wood,rng,(.47*sin(a),-.062,.461*cos(a)),rng.uniform(.291,.743),6)
    for i in range(12):
        a = tau*(i+.418)/12
        x,z = 3.456*sin(a),3.726*cos(a)
        width = rng.uniform(.492,1.231)
        h = rng.uniform(.472,1.747)
        spur(m,rng,(x,-.171,z),(width,width*1.22),h,rng.choice([RUST,GREY,SHALE]),count=5)
    return m,wood,leaves


def scree():
    """Soft shoulder of loose rock between cliffs, with low woody shrubs."""
    m = Part()
    rng = Random(74139)
    for j in range(9):
        a = j*2.413
        reach = .183*j
        x,z = reach*sin(a),.442*reach*cos(a)
        size = rng.uniform(.117,.614)*(1.-.046*j)
        stone(m,rng,(x,.013,z),(1.51*size,size*.857,size),5)
        if j%2:
            p = x-.178,-.048,z+.24
            tuft(m,rng,p,rng.uniform(.389,.861),9)
    return m


def creeper():
    """Short runs of climbing stems spilling out over a shelf lip."""
    m = Part()
    dry = ('99844b',8)
    shade = ('55602d',8)
    tip = ('b6b252',8)
    for branch in range(6):
        u = .137*(branch-2.5)
        a = 2.684*branch
        spread = .41+.139*cos(a*3.448)
        drop = .907+.532*sin(a+1.234)
        prev = (u*.3,-.089,-.482)
        for j in range(9):
            t = j*.125
            extent = min(1.,t*1.47)
            x = u*(.847+t)+.081*sin(a+t*7.116)
            y = .117-.057*abs(x)-t*t*drop
            z = .039+spread*extent+.067*cos(a+t*8.17)
            foot = (x,y,z)
            m.branch(shade,prev,foot,.021-.014*t,.018-.013*t,4)
            heading = a+t*11.323
            for side in (-1,1):
                theta = heading+side*1.414
                reach = .217-.102*t
                ray = (sin(theta),.217-.751*t,cos(theta))
                end = add(foot,mul(ray,reach))
                roll = mul((cos(theta),.134,-sin(theta)),.389*reach)
                bend = add(add(foot,mul(ray,reach*.486)),(0,.044,0))
                paint = dry if (branch+j)%4==2 else shade if side<0 else tip
                for rev in (True,False):
                    m.face(paint,[foot,add(bend,roll),end,sub(bend,roll)],
                           shade=(.41,.789,1.043,.863),reverse=rev)
            prev = foot
    return m


def fan():
    """Loose windrows beyond the bank, below the colour-coded clues."""
    m = Part()
    rng = Random(72395)
    for i in range(20):
        x = rng.uniform(-1.24,1.22)+.91*sin(i*4.27)
        z = rng.uniform(-.38,.39)+.28*cos(i*3.72)
        size = rng.uniform(.024,.127)
        # No rings beneath the soil on these repeated fragments.
        a = rng.random()*tau
        rim = [(x+size*sin(a+tau*k/5),-.016,z+size*.77*cos(a+tau*k/5)) for k in range(5)]
        peak = (x+size*.11,.54*size,z+size*.074)
        for k in range(5):
            m.face(('967859',0),[peak,rim[k-1],rim[k]],shade=(1.,.494,.564))
        if i%3:continue
        for k in range(7):
            a = k*2.374
            root = x,-.007,z
            length = rng.uniform(.079,.247)
            point = (x+length*sin(a),.111+.061*sin(k),z+length*cos(a))
            rim = mul((cos(a),.0,-sin(a)),.029)
            for rev in (True,False):
                m.face(('b29b4c',8),[sub(root,rim),point,add(root,rim)],
                       shade=(.41,.983,.461),reverse=rev)
    return m


def shade():
    floor, foot, lip = Part(),Part(),Part()
    contact(floor,(0,.0,0),(1.641,1.666),.728,count=15,solid=.493)
    contact(floor,(0,.427,0),(1.846,1.812),.237,count=13,solid=.284)
    contact(foot,(0,.0,0),(.842,.619),.752,count=8,solid=.254)
    contact(foot,(0,.321,0),(.696,.512),.407,count=6,solid=.173)
    # The deepest part lies down the throat of the cave. Keep the front
    # edge narrow enough to show both pale and yellow-green markers.
    contact(lip,(.18,.0,-3.87),(4.513,5.361),.978,count=19,solid=.548)
    contact(lip,(.0,.0,-3.971),(2.868,4.733),.985,count=13,solid=.622)
    for side in (-1,1):
        contact(lip,(side*2.687,.0,-.237),(2.168,2.312),.763,count=11,solid=.272)
    return dict(PlateauShade=floor, TrailShade=foot, MouthShade=lip)


def parts():
    mesa,stems,leaves = tower()
    return dict(SandBasin=mud(), AridMesa=mesa, BluffTree=stems, BluffLeaves=leaves,
                BrokenShale=scree(), CliffCreeper=creeper(), Windrow=fan(), **shade())
