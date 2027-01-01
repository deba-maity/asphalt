"""Kishkindha at ground level.

The upper halls are the ones seen from the returning Pushpaka. These
bases and bridges let us place them on the actual steep ground behind
Tara, Vali, the scouts and the first meeting on the bank of Pampa.
"""
from math import cos, sin, pi, tau
from random import Random
from mesh import Part, add, tint, cross, sub, unit
from contact import contact, trunk
from coast import spur
from palace import GOLD, BRONZE, WOOD, ROSE, FRIEZE, urn
from pampa import vines, WARM as GRANITE, MOSS, SLATE
from rivers import tuft
from streambed import spray

HEMP = ('c1985d',3)
BARK = ('6f5132',3)
LIMB = ('80502b',3)
FERN = ('678746',8)
BUD = ('de6732',8)
AMBER = ('fbb23d',8)
FLOWER = ('ffe9a3',8)


def tor():
    """Fused granite boulders, rising to an 8 m ledge. The final
    ring is wider than a hall's base so the plinth is never exposed."""
    m = Part()
    rng = Random(47317)
    angles = [tau*(j+rng.uniform(-.11,.17))/19 for j in range(19)]
    outline = [(sin(a),cos(a),.218*sin(a*3.117)+.097*cos(6*a)+.079*sin(a*11.417))
               for a in angles]
    bands = [(-.56,4.36,.41,SLATE),(.852,4.187,.747,SLATE),(1.897,4.024,.83,GRANITE),
             (2.618,3.816,.981,MOSS),(2.871,3.216,.848,MOSS),(3.331,3.087,.717,SLATE),
             (4.029,3.276,.964,GRANITE),(4.551,3.331,.846,SLATE),(5.331,3.431,.829,GRANITE),
             (5.983,3.227,1.136,MOSS),(6.159,3.01,.64,SLATE),(6.942,3.378,.896,SLATE),
             (7.789,3.46,1.026,GRANITE),(8.,3.218,.734,MOSS)]
    prev = []
    for j,(height,radius,light,colour) in enumerate(bands):
        row = []
        edge = min(1.,(8.-height)*.463)
        for i,(x,z,crack) in enumerate(outline):
            wave = .098*sin(i*1.924+height*1.513)
            r = radius+edge*(wave+crack)+.153*crack
            y = height+edge*(.194*x-.18*z+.117*cos(7.417*x+6.532*z+height*.82))
            row.append((x*r-.304*edge,y,z*r+.139*edge))
        if prev:
            for k in range(len(row)):
                m.face(tint(colour,.934+.102*sin(k*4.916)),
                       (prev[k-1],prev[k],row[k],row[k-1]),shade=(old,old,light,light))
        prev,old = row,light
    for i in range(len(row)):
        m.face(MOSS,[(0,8.,0),row[i-1],row[i]],shade=(.54,.793,.894))
    for j in range(15):
        a = tau*(j+.357)/15
        r = 3.511+.244*cos(j*4.328)
        h = rng.uniform(2.27,7.861)
        w = 1.239+.352*cos(1.269*j)
        spur(m,rng,(r*sin(a),-.323,r*cos(a)),(w,w*1.263),h,
             SLATE if j%3==1 else GRANITE,top=MOSS,count=7)
    for j in range(17):
        a = j*tau/17+.096
        s = rng.uniform(.78,1.168)
        r = 4.208+.361*sin(2.141*j)
        h = .951+.365*cos(2.138*j)+.446*cos(j*.72)
        with m.place((r*sin(a),-.274,r*cos(a)),a+.35*sin(j*2.19)):
            spur(m,rng,(0.,0.,0.),(s*1.46,s*.959),h+.741,
                 GRANITE if j%3 else SLATE,count=7,top=GRANITE if j%4==1 else MOSS)
            if j%3==0:continue
            spur(m,rng,(.674,.196,.796),(.854,.623),.491+.38*s,SLATE,count=6,top=MOSS)
            for k in range(3):
                tuft(m,rng,(.68*k-.916,.319,.955+.24*cos(a+k)),.742+.46*sin(a*k+1.47*j),7)
    return m


def footings():
    """Contour the same earth as the district. The outer rings settle
    into the existing trails without leaving vertical edges or a gap."""
    m = Part()
    rows = []
    for j,(r,h,light) in enumerate([(2.81,.45,.48),(4.33,.418,.54),
                                     (4.71,.49,.57),(5.16,.311,.62),
                                     (5.621,.108,.77),(6.324,.021,.921),
                                     (7.192,-.057,1.)]):
        row = []
        for i in range(37):
            a = tau*i/37
            crest = .118*sin(a*6+.613*r)+.164*cos(4*a+.438*r)+.088*cos(11*a)
            radius = r+.491*sin(a*5)+.317*sin(a*8)+.105*cos(j*.73+a*6)
            y = h+crest*min(1.,abs(h*2.154))
            p = (radius*sin(a),y,radius*cos(a))
            row.append((p,light*(1.+crest*.11)))
        rows.append(row)
    for j in range(1,len(rows)):
        for i in range(37):
            points,normals,bounce = [],[],[]
            for v,u in [(j-1,i-1),(j,i-1),(j,i),(j-1,i)]:
                inside = rows[max(0,v-1)][u][0]
                outside = rows[min(len(rows)-1,v+1)][u][0]
                side = sub(rows[v][(u+1)%37][0],rows[v][u-1][0])
                normals.append(unit(cross(sub(outside,inside),side)))
                p,k = rows[v][u]
                points.append(p)
                bounce.append(k)
            m.face((1.,1.,1.,.5),points,normals=normals,shade=bounce)
    return m


def stair():
    """A stepped spiral followed by a radial flight onto the plinth.
    The lookout walkways used by the scouts are above the upper steps."""
    m = Part()
    shade = Part()
    count = 40
    def line(t):
        return 1.21+2.188*t,6.842-1.481*t,.083+7.251*t
    def point(t,offset,h):
        a,r,y = line(t)
        return ((r+offset)*sin(a),h,(r+offset)*cos(a))

    def blocks(t,u,lo,hi,width,colour):
        row = [(t,-width),(t,width),(u,width),(u,-width)]
        foot = [point(v,side,lo) for v,side in row]
        top = [point(v,side,hi) for v,side in row]
        for k in range(4):
            m.face(colour,(foot[k-1],foot[k],top[k],top[k-1]),shade=(.643,.657,1.,1.))
        m.face(colour,top)
        m.face(colour,foot,reverse=True)

    def post(x,y,z):
        m.profile(ROSE,x,z,[(y-.241,.117),(y+.207,.106),(y+.258,.071),(y+.852,.073)],6)
        m.profile(BRONZE,x,z,[(y+.731,.098),(y+.906,.103)],6,caps=True)
        urn(m,x,y+.881,z,.424,True)

    def rail(a,b):
        for delta,paint,r in [(.842,WOOD,.055),(.451,HEMP,.028)]:
            m.branch(paint,add(a,(.0,delta,.0)),add(b,(.0,delta,.0)),r,sides=5)

    def pier(x,y,z):
        m.box(ROSE,(x,y*.5-.271,z),(.376,y+.062,.489),bevel=.064)
        m.box(BRONZE,(x,y-.374,z-.097),(.559,.183,.818),bevel=.067)
        m.box(('b47d59',0),(x,.018,z),(.691,.322,.783),bevel=.071)
        m.box(FRIEZE,(x,.217,z),(.578,.119,.677),bevel=.051,repeat=1.)
        m.box(BRONZE,(x,.321,z),(.444,.088,.573),bevel=.043)
        foot = m.transform((x,.0,z))
        contact(shade,foot,(.976,.981),.769,solid=.351)
        trunk(shade,foot,add(foot,(.0,y,.0)),.381,.356)

    for j in range(count+1):
        t = j/count
        a,r,y = line(t)
        if j<count:
            blocks(t-.0007,(j+1)/count+.0007,y-.359,y-.038,.769,ROSE)
            blocks(t-.0013,(j+1)/count+.0013,y-.057,y,.787,('dcab73',0))
        if j%5==0:
            with m.place(yaw=a):
                if y>.661:
                    pier(.0,y,r+.437)
                    m.branch(WOOD,(.0,y-.211,r+.177),(.0,y-1.731,2.891),.14,.16,7)
                post(.0,y,r+.707)
                if j not in [count,0]:
                    m.box(FRIEZE,(.0,y*.41,r+.439),(.402,.274,.507))
        now = point(t,.707,y)
        if j:rail(last,now)
        last = now

    with m.place(yaw=a):
        m.box(ROSE,(.563,y-.291,r), (1.411,.539,1.503),bevel=.091)
        m.box(('dcb486',0),(.563,y-.026,r),(1.444,.055,1.527),bevel=.074)
        pier(1.157,y,r+.419)
        post(1.217,y,r+.702)
        rail((0.,y,r+.707),(1.217,y,r+.702))
        for j in range(1,5):
            z = r-.619-.359*j
            height = y+.184*j
            m.box(ROSE,(.491,height-.219,z),(1.521,.416,.396),bevel=.033)
            m.box(('e1be8b',0),(.491,height-.026,z),(1.542,.052,.399))
        last = (1.217,y,r+.702)
        for j in (0,2,4):
            at = (1.217,y+.184*j,r-.619-.359*j)
            post(*at)
            rail(last,at)
            last = at
    return m,shade


def forest():
    """Wet star-shaped leaves and exposed roots clinging to the granite."""
    m = Part()
    rng = Random(52187)
    for j in range(9):
        with m.place(yaw=tau*(j+.14)/9):
            for k in range(3):
                vines(m,rng,(k*.322-.334,7.721,3.179),rng.uniform(.793,2.961),pi)
            tuft(m,rng,(-.026,7.873,3.034),rng.uniform(.366,.94),8)
            a = (-.157,7.794,2.857)
            for k in range(7):
                b = (.18*sin(k*2.113),7.683-.846*k,3.547+.194*sin(1.77*k))
                m.branch(BARK,a,b,.133-.013*k,.098-.009*k,5)
                if k%2==1:
                    m.branch(LIMB,b,add(b,(-.847,-.786,-.377)),.054,.017,5)
                a = b
    return m


def shade():
    m = Part()
    contact(m,(.0,.0,.0),(6.884,6.427),.887,count=21,solid=.417)
    contact(m,(.0,4.337,.0),(6.178,6.288),.483,count=21,solid=.527)
    contact(m,(.0,7.969,.0),(5.182,5.192),.337,count=17,solid=.464)
    return m


def bridge():
    """The chord starts at (0,0,0) and ends at (0,0,12). Its placement
    can shear along +Z to meet higher or lower cliff pavilions exactly."""
    m = Part()
    timber = ('9b6743',3)
    def plank(t):
        return .164*sin(pi*t),-4.117*t*(1.-t),12.*t
    last = []
    count = 32
    for j in range(count+1):
        t = j/count
        u,y,z = plank(t)
        if j<count:
            x,h,d = plank((j+.5)/count)
            length = 1.751+.069*sin(j*3.111)
            m.box(tint(timber,1.+.133*sin(j*1.514)),(x,h-.079,d),(length,.148,.354))
        row = []
        for side in (-1,1):
            x = u+.811*side
            post = j%4==0
            if post:
                m.branch(WOOD,(x,y-.363,z),(x,y+1.033,z),.089,.051,6)
                for h in (-.167,.734):
                    m.profile(HEMP,x,z,[(y+h,.087),(y+h+.144,.093)],6)
                urn(m,x,y+.946,z,.293,True)
            for paint,r,h in [(BRONZE,.077,-.139),(HEMP,.032,.842),
                              (HEMP,.04,.341-.131*sin((j%4)*pi/4))]:
                point = (x,y+h,z)
                if last:m.branch(paint,last[len(row)],point,r,sides=4)
                row.append(point)
            if j in (0,count):
                m.profile(ROSE,x,z,[(-1.183,.351),(.246,.237)],8,caps=True)
                m.profile(FRIEZE,x,z,[(.086,.294),(.23,.273)],8)
                m.branch(GOLD,(x,.963,z),(x,1.441,z),.048,.033,6)
        last = row
    return m


def blossoms(m,p,index):
    with m.place(p,2.137*index):
        root = (.017,.347,.073)
        top = (.056,.573+.184*cos(index*2.471),.131)
        m.branch(FERN,(0.,0.,0.),root,.019,.013,4)
        m.branch(FERN,root,top,.014,.007,4)
        for j in range(4):
            with m.place((.013,.079+.066*j,.034),2.296*j):
                a,b,c = (-.056,.111,.143),(.021,.158,.283),(.063,.137,.103)
                m.face(('648037',8),[(0.,0.,0.),a,b,c],shade=(.47,.82,1.17,.81))
                m.face(('9eb54f',8),[(0.,0.,0.),b,c],reverse=True)
        with m.place(top):
            colour = BUD if index%3 else AMBER
            for i in range(6):
                with m.place(yaw=tau*i/6):
                    a,b = (-.047,.053,.081),(.051,.049,.084)
                    rim = (.01,.037+.031*cos(index+i*1.127),.123)
                    m.face(colour,[(0.,0.,0.),a,rim,b],shade=(.67,.93,1.27,1.11))
                    m.face(colour,[(0.,.009,.0),b,a],reverse=True)
            m.profile(FLOWER,0.,0.,[(.003,.019),(.062,.033),(.071,.013)],5,caps=True)


def shrub():
    """A wall-side sun pocket with hanging boughs and a low flower border."""
    m,leaves,pad = Part(),Part(),Part()
    rng = Random(29681)
    for j in range(5):
        p = (1.546*cos(j*2.763),-.192,.248*sin(j*1.471))
        h = .634+.247*cos(j*2.417)
        spur(m,rng,p,(.976,.764),h,GRANITE,count=8,top=MOSS)
    for j in range(3):
        at = (1.397*(j-1),-.117,.327*sin(j*2.714))
        k = (1.,.774,1.111)[j]
        with m.place(at,yaw=.613*j,scale=k),leaves.place(at,yaw=.613*j,scale=k):
            start = (.0,.0,.0)
            fork = (.23,.739,.121)
            head = (.147,1.281,.157)
            m.branch(BARK,start,fork,.121,.074,7)
            m.branch(BARK,fork,head,.069,.047,7)
            for i in range(7):
                a = 2.412*i
                foot = fork if i%3 else head
                top = add(foot,(.743*sin(a),.572+.267*cos(3.814*i),.573*cos(a)))
                m.branch(LIMB,foot,top,.049,.026,5)
                for s in range(4):
                    yaw = a+1.431*s
                    rise = .316+.43*sin(i*3.617+s*1.491)
                    spray(leaves,top,yaw,.641,.453,rise,rng.randrange(3),.686+.171*cos(i*1.742))
            for i in range(9):
                a = 2.417*i
                p = (.827*sin(a),.029,.761*cos(a))
                tuft(m,rng,p,.447+.174*sin(a*3.947),7)
                if i%3==2:continue
                blossoms(m,p,i+3*j)
        contact(pad,(at[0],.0,at[2]),(1.864,1.593),.674,solid=.293)
        contact(pad,(at[0],1.367,at[2]),(1.49,1.634),.376,solid=.279)
    return m,leaves,pad


def court():
    """A flush ceremonial compass at the gate. The frayed perimeter
    descends into the district surface, including the approach lane."""
    m = Part()
    rng = Random(43376)
    rows = [(.62,.0017),(.836,.0023),(1.12,.0015),(2.877,.0008),
            (3.871,.0014),(4.111,.0021),(4.861,.0011),(5.918,.0001),
            (6.581,-.0024),(7.846,-.02)]
    count = 72
    shape = []
    for j in range(count):
        a = j*tau/count
        shape.append((sin(a),cos(a),.347*sin(3*a)+.493*cos(7*a)+rng.uniform(-.147,.171)))
    for j,(r,h) in enumerate(rows):
        depth = min(1.,max(0.,r-5.21)*.51)
        ring = []
        for q,v,noise in shape:
            radius = r+depth*noise
            ring.append((q*radius,h-.004*depth*noise,v*radius))
        for k in range(count):
            if not j:
                m.face(('cb9562',10),[(0,.0017,0.),ring[k-1],ring[k]])
                continue
            tile = (k//2 if j in [3,5] else k)
            colour = tint(('ca9162',10),.954+.057*sin(3.119*tile+j*1.617))
            points = [last[k-1],ring[k-1],ring[k],last[k]]
            m.face(colour,points,shade=(.987,.936,.987,.987))
        last = ring
    return m


def parts():
    m,foliage,shade_bed = shrub()
    steps,foot = stair()
    porch = Part()
    contact(porch,(.0,.0,.0),(3.391,3.362),.849,solid=.516,count=16)
    contact(porch,(.0,2.839,.0),(3.187,3.228),.576,solid=.643,count=16)
    return dict(PavilionSeat=tor(), PavilionRoots=forest(), PavilionShade=shade(),
                PavilionMantle=footings(), PavilionStair=steps,
                PavilionFootShade=foot, PorchShade=porch,
                RopeWalk=bridge(), GateThicket=m, GateCanopy=foliage,
                GateBed=shade_bed, CompassCourt=court())
