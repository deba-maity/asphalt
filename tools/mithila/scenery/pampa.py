"""Pampa lake. Ballistic cascades, mossy granite tors and rooted lotus beds."""
from math import cos, sin, sqrt, tau
from random import Random

from coast import cluster, crown, spur
from mesh import Part, add, mul, tint, unit
from rivers import stone, tuft
from woodland import fern


SLATE = ('686455', 14)
DARK = ('484e45', 14)
WARM = ('967553', 14)
MOSS = ('547441', 14)
FERN = ('83aa51', 8)
LOTUS = [('ffbe7b',8), ('fa91aa',8), ('a59ddb',8), ('fbebe2',8)]


def ledge(m, center, size, paint):
    """A shallow trough between solid shoulders. The water rounds the
    edge at exactly the upper lip instead of floating over the rock."""
    x,y,z = center
    w,h,d = size
    prev = []
    for j in range(13):
        u = j/6.-1.
        bend = .099*sin(8*u+z)+.068*sin(17*u)
        points = []
        for v, depth in [(-1.,.248),(-.541,.153),(-.42,.173),(-.36,.116),
                         (-.112,.048),(-.017,0.),(0.,.142),(.017,.704),(.011,1.)]:
            p = (x+u*w*.5,y+h*v+.116*abs(u)**3,z+d*depth+bend)
            points.append(p)
        if prev:
            for k in range(1,len(points)):
                light = [.5,.69,.44,.764,.716,.96,1.,.87,.74]
                colour = tint(paint,.881+.124*sin(j*3.18))
                m.face(colour,[prev[k-1],prev[k],points[k],points[k-1]],
                       shade=(light[k-1],light[k],light[k],light[k-1]))
        prev = points


def vines(m,rng,root,length,angle):
    """Trailing foliage hangs down from the damp rims of the pool."""
    with m.place(root,yaw=angle,scale=length):
        last = (0.,.073,.061)
        for i in range(6):
            t = (i+1)/6
            point = (.038*sin(6.281*t),-t,-.096-.063*t+.034*sin(1.41*i))
            m.branch(('666039',8),last,point,.012,.009,3)
            side = 1 if i%2 else -1
            tip = add(point,(side*.123,-.153,-.063))
            mid = mul(add(point,tip),.5)
            a,b = add(mid,(side*.069,.057,.0)),add(mid,(-side*.052,-.031,.0))
            col = tint(FERN,rng.uniform(.619,1.24))
            for flip in (False,True):
                m.face(col,[point,a,tip,b],shade=(.57,.99,.81,.84),reverse=flip)
            last = point


def gorge():
    """The main cascade drops into a shelf pond and fans out round a
    lodged boulder. The beach and flight corridor remain in front of it."""
    rng = Random(416)
    m = Part()
    ledge(m,(0.,8.24,.21),(5.046,9.1,3.34),DARK)
    ledge(m,(-.13,3.161,-2.939),(5.925,4.,3.884),SLATE)
    rock = [(-3.117,1.824,2.633,2.184,9.36), (3.164,1.437,2.477,2.374,8.934),
            (-5.887,.931,2.781,2.479,7.13),(-7.263,-.615,2.704,2.428,4.71),
            (-2.624,-.892,1.521,1.657,5.503), (2.841,-1.14,1.46,1.861,6.35),
            (5.571,.28,2.498,2.316,6.713),(8.415,.611,2.631,1.78,3.646),
            (-3.375,-2.677,1.612,1.438,3.331),(2.927,-2.593,1.276,1.6,4.19),
            (4.318,-2.113,1.047,1.644,2.84),(-4.86,-2.113,1.19,1.81,2.477)]
    for i,(x,z,w,d,h) in enumerate(rock):
        paint = rng.choice([SLATE, WARM, DARK])
        spur(m,rng,(x,-.37,z),(w,d),h,paint,count=10,top=MOSS)
        if i in (0,2,3,6,8):
            crown(m,Random(211+i),(x,h*.946-.173,z),min(h*.216,1.496))
        if i in (4,5,7,9,10):
            fern(m,(x,h*.847,z-.16),1.193,1.17*i,True)
    # Damp crags in the spray. Vary the face angles, keeping the lower
    # cataract's two channels and the pool between them open.
    for i in range(16):
        side = 1 if i%2 else -1
        x,z = side*rng.uniform(2.39,7.193),rng.uniform(-4.34,-2.62)
        scale = rng.uniform(.497,1.382)
        stone(m,rng,(x,-.193,z),(scale*1.113,scale,scale*.885),8)
        if i%4==0:cluster(m,(x,scale-.257,z),-.17*i,.877,FERN)
    spur(m,rng,(.396,-.643,-3.16),(.678,1.144),4.043,DARK,top=MOSS)
    cluster(m,(.356,3.29,-3.06),3.18,.71,FERN)
    cluster(m,(.411,3.29,-3.06),2.86,.51,FERN)
    for j in range(7):
        side = 1 if j%2 else -1
        p = (side*(2.36+.15*j),rng.uniform(2.1,4.45),-2.497)
        vines(m,rng,p,rng.uniform(.867,1.692),-.516*side)
    for x,z,h in [(-1.721,.274,8.247),(-1.57,.251,8.273),(1.34,.24,8.242),
                  (1.593,.199,8.241),(-2.39,-2.9,3.176),(1.971,-2.957,3.21)]:
        vines(m,rng,(x,h,z),rng.uniform(.72,1.971),rng.uniform(-.45,.403))
    return m


def sheet(m,start,end,w0,w1,phase,steps=16,lanes=8):
    """Use free-fall time as the vertical texture coordinate. Water
    accelerates all the way down the drop without a per-frame mesh update."""
    duration = sqrt(2*(start[1]-end[1])/9.81)
    rows = []
    for j in range(steps+1):
        t = j/steps
        row = []
        x = start[0]+t*(end[0]-start[0])
        y = start[1]+t*t*(end[1]-start[1])
        z = start[2]+t*(end[2]-start[2])
        for k in range(lanes+1):
            s = k/lanes
            r = s-.5
            shape = sin(1.41*phase+s*12.163)+.71*cos(s*23.62-t)
            ripple = .043*shape+.023*sin(4.7*t+11.3*s)
            width = w0+(w1-w0)*t+.19*ripple
            row.append((x+width*r,y+.043*ripple,z+ripple+.149*r*r))
        if rows:
            a,b = duration*(j-1)/steps,duration*j/steps
            for i in range(lanes):
                u,v = i/lanes,(i+1)/lanes
                m.face((1.,phase,duration*.5,1.),[rows[-1][i],rows[-1][i+1],row[i+1],row[i]],
                       uv=[(u,a),(v,a),(v,b),(u,b)])
        rows.append(row)


def basin(m,at,size,style):
    x,y,z = at
    sx,sz = size
    if style=='mist':
        points = [(x-sx,y,z),(x+sx,y,z),(x+sx,y+sz,z+.137),(x-sx,y+sz,z+.137)]
        colour = (.0,.0,1.,1.)
    else:
        points = [(x-sx,y,z-sz),(x-sx,y,z+sz),(x+sx,y,z+sz),(x+sx,y,z-sz)]
        colour = (.0,1.,.0,1.)
    m.face(colour,points,uv=[(-1.,-1.),(1.,-1.),(1.,1.),(-1.,1.)])


def cataract():
    m = Part()
    # Small whitewater tongues turn into two fans on the lower course.
    sheet(m,(-.136,8.371,.642),(-.451,3.19,-1.783),1.651,2.53,.17)
    sheet(m,(.951,8.36,.62),(1.176,3.13,-1.164),.278,.469,.693,14,3)
    sheet(m,(-.867,3.294,-2.612),(-1.168,-.216,-4.511),1.87,2.318,.836)
    sheet(m,(1.219,3.313,-2.613),(1.516,-.223,-4.142),.77,1.218,.515)
    basin(m,(-.213,3.256,-1.514),(2.311,1.561),'pool')
    basin(m,(-.011,-.092,-4.206),(3.811,1.991),'pool')
    basin(m,(-.371,3.277,-2.176),(1.942,.949),'mist')
    basin(m,(-.647,-.148,-4.793),(3.544,1.313),'mist')
    return m


def lotus(colour):
    """An open, cupped flower. Scale by stem height in the garden."""
    m = Part()
    m.branch(('527140',8),(.09,-1.27,-.086),(0,1.,0),.067,.043,5)
    m.profile(('ffc044',8),0,0,[(.988,.217),(1.233,.296),(1.327,.163)],7,caps=True)
    for tier,n,width,length,height in [(0,8,.307,1.017,.497),(1,6,.217,.621,.788)]:
        for i in range(n):
            a = tau*i/n+tier*.317
            ray = (sin(a),0.,cos(a))
            across = (cos(a),0.,-sin(a))
            opening = height+.067*cos(i*5.73)
            col = tint(colour,.916+.105*sin(i*2.44))
            prev = []
            for t,w in [(0.,.127),(.37,.827),(.681,1.),(.894,.671),(1.,.063)]:
                y = 1.+opening*(.428*t+.572*t*t)
                center = add(mul(ray,length*t),(0.,y,0.))
                fold = .121*w
                row, normals = [], []
                for side in (-1.,0.,1.):
                    offset = add(mul(across,side*width*w),(0.,abs(side)*fold,0.))
                    row.append(add(center,offset))
                    slope = opening*(.428+1.144*t)/length
                    normal = add(add(mul(ray,-slope),(0.,1.,0.)),mul(across,-.42*side))
                    normals.append(unit(normal))
                if prev:
                    light = .594+.451*t
                    dark = .594+.451*old_t
                    for j in (0,1):
                        k = j+1
                        shades = (dark,dark*.897,light*.901,light) if j==1 else (
                            dark*.897,dark,light,light*.901)
                        for flip in (False,True):
                            m.face(col,[prev[k],prev[j],row[j],row[k]],shade=shades,
                                   normals=[last[k],last[j],normals[j],normals[k]],reverse=flip)
                prev,last,old_t = row,normals,t
    return m


def pad(paint):
    m = Part()
    last = []
    for i in range(15):
        a = tau*i/15.32
        r = 1.+.073*sin(4*a)
        row = [(.53*sin(a),.091+.017*cos(a*5),.451*cos(a)),
               (r*sin(a),.127+.054*cos(a*4),r*.819*cos(a))]
        if last:
            m.face(paint,[(0,0,0),last[0],row[0]],shade=(.41,.972,.86))
            m.face(paint,[last[0],last[1],row[1],row[0]],shade=(.972,1.14,.92,.86))
        last = row
    return m


def reed():
    m = Part()
    tuft(m,Random(361),(0,-.16,0),.963,9)
    for i in range(2):
        with m.place(yaw=i*2.91):
            tip = (.184,1.15+i*.14,.067)
            m.branch(('648247',8),(0.,-.19,0.),tip,.017,.008,4)
            m.branch(('94602a',8),(.156,tip[1]-.201,.051),tip,.036,.028,5,caps=True)
    return m


def parts():
    bank = Part()
    stone(bank,Random(13),(0.,0.,0.),(1.,.647,.793),7)
    plant = Part()
    tuft(plant,Random(279),(0.,-.071,0.),1.04,11)
    return {'CascadeCrags': gorge(), 'Cataract': cataract(), 'PampaReed': reed(),
            'LotusGold': lotus(LOTUS[0]), 'LotusRose': lotus(LOTUS[1]),
            'LotusViolet': lotus(LOTUS[2]), 'LotusCream': lotus(LOTUS[3]),
            'PadMoss': pad(('60874c',8)), 'PadJade': pad(('458161',8)),
            'GrassBlade': plant, 'PampaPebble': bank}
