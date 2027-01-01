"""Repeatable stream, ridges and ice walls for the two medicine flights.

Each face spans exactly 28 metres, the leg length in ridgeflight.gd. Corners
at z = +/-14 are shared between faces, so a turn can shear the complete
section rather than moving one side of a mountain through the next one.
"""
from math import sin, cos, tau, pi
from random import Random

from mesh import Part, add, mul, tint
from himalayan import FIRN, GNEISS, SLATE, GOLD, ICE, SNOW, massif, icicles
from coast import GRANITE, SHALE, FERN, spur, palm
from maelstrom import rock_surf


def glacier():
    m = Part()
    massif(m,(.0,-.716,.0),5.613,14.176,.768,2,segments=21)
    massif(m,(-3.21,-.561,2.74),3.049,9.167,.871,1,segments=17)
    return m


def outer_isle():
    """A low broken spit at the margin of the night approach to Lanka."""
    m = Part()
    rng = Random(7319)
    for i in range(8):
        x = (i-3.5)*1.308
        h = 1.791+2.214*sin(i*.431)**2+.674*cos(i*2.7)
        z = 1.624*cos(1.37*i)
        spur(m,rng,(x,-.791,z),(1.867,2.091),h,GRANITE if i%2 else SHALE,count=8,top=FERN)
        if i in [2,5]:
            palm(m,(x,h-1.381,z),.614 if i%2 else .841,i*1.63,True)
    return m


PINE = ('435442',3)
LIMB = ('62412b',3)
FROST = ('bbc8c5',3)


def cedar(m,root,yaw,h):
    """Snow collects at the outer edges of three uneven branch tiers."""
    with m.place(root,yaw,h):
        m.branch(LIMB,(.0,-.136,.0),(.032,.961,.0),.047,.012,5)
        for tier in range(4):
            centre = (.027*tier,.229+tier*.164,.0)
            spread = .31-.054*tier
            for j in range(5):
                a = j*tau/5+1.517*tier
                d = (sin(a),.0,cos(a))
                reach = spread*(.934+.227*cos(j*2.33+tier*.841))
                cross = mul((cos(a),.0,-sin(a)),reach*.39)
                tip = add(centre,add(mul(d,reach),(.0,-.113+.117*sin(a),.0)))
                top = add(centre,(.0,.287-.017*tier,.0))
                mid = add(centre,mul(d,reach*.371))
                left = add(mid,cross)
                right = add(mid,mul(cross,-1.))
                dye = tint(PINE,.918+.213*cos(a*3.641))
                snow = tint(FROST,.894+.124*cos(a))
                m.face(dye,[centre,left,tip,right],shade=(.334,.639,.727,.511))
                m.face(snow if (j+tier)%3!=1 else dye,[top,right,tip,left],
                       shade=(.916,.836,.997,.739))


def turn(t):
    # Both sides and the river share the exact boundary section.
    a = t*tau
    return 1.653*sin(a)+.719*sin(3*a),2.313+.443*sin(2*a)+.318*cos(4*a)


def moraine(m,rng,root,scale):
    """Broken teeth and boulders at the heel of the ice sheet."""
    for i in range(5):
        a = rng.uniform(0,tau)
        sx = rng.uniform(.374,.786)*scale
        sz = rng.uniform(.621,1.41)*scale
        h = rng.uniform(.26,.94)*scale
        x,y,z = add(root,(i*.456*sin(a),-.319,i*.474*cos(a)))
        last = []
        for r,t in [(1.092,-.491),(.981,.446),(.617,.812),(.427,1.)]:
            row = []
            for j in range(6):
                b = a+j*tau/6+.217*t
                xx = x+sx*(r*sin(b)+.387*t)
                yy = y+h*(t+.316*sin(b)+.184*cos(2*b))
                zz = z+sz*(r*cos(b)-.147*t)
                row.append((xx,min(2.091,yy),zz))
            if last:
                for j in range(6):
                    d = tint(GNEISS,.821+.137*cos(2.1*j+a))
                    m.face(d,[last[j-1],last[j],row[j],row[j-1]],shade=(.661,.753,.917,1.))
            last = row
        for j in range(2,6):
            m.face(FIRN,[row[0],row[j-1],row[j]])


def col():
    """The northern valley has a common formation, an exposed seam
    towards the south, and a river or snowy corrie on the high route."""
    stone,water = Part(),Part()
    rng = Random(7121)
    rubble = Random(7559)
    # Distance from the axis, level and rock type. The shoulder merges
    # with the high back wall, interleaving short spurs and ice shelves.
    profile = [(.0,-1.932,SLATE),(1.137,-1.637,SLATE),(2.768,-1.59,GNEISS),
               (3.129,-.78,SLATE),(3.378,-.437,GNEISS),(3.796,-.349,ICE),
               (4.196,-.536,SLATE),(4.883,-.223,GNEISS),(6.317,-.389,SLATE),
               (8.576,-.131,GNEISS),(10.967,.414,SLATE),(12.719,.653,GNEISS),
               (14.139,1.117,FIRN),(15.468,1.382,SLATE),(16.189,1.372,ICE),
               (17.213,1.783,GNEISS),(17.648,3.173,SLATE),(17.91,4.739,GNEISS),
               (18.617,5.221,FIRN),(18.416,6.913,GNEISS),(18.935,8.216,SLATE),
               (19.781,8.849,ICE),(20.316,9.051,FIRN),(20.561,12.358,GNEISS),
               (21.261,15.231,GNEISS),(21.763,15.61,FIRN),(22.819,17.996,ICE),
               (25.451,19.317,SNOW),(26.272,18.94,GNEISS),(28.148,20.364,FIRN),
               (30.916,19.136,SLATE),(33.231,22.734,ICE),(35.23,21.366,FIRN),
               (36.691,15.421,GNEISS),(38.771,-2.351,SLATE)]
    count = 39
    for side in [-1,1]:
        last = []
        for i in range(count+1):
            t = i/count
            a = t*tau
            z = 14.-28.*t
            bend,width = turn(t)
            folds = .771*cos(a*5+.587*side)+1.27*sin(a*2)+1.761*cos(a*3+side*1.64)
            row = []
            for k,(x,y,dye) in enumerate(profile):
                bank = min(1.,x/3.041)
                ice = max(.0,min(1.,(x-7.)*.0667))
                height = max(.0,min(1.,y/16.3))
                shift = .044*sin(a*11+k*.173)+.057*cos(a*5+k*.137)
                strata = .087*sin(a*4.01+k*1.013)+.161*cos(a*3.146-k*.597)
                # Non-integer frequencies lose their displacement at the
                # join. Only the periodic terms may cross the seam.
                rough = (.517*sin(8.833*a+k*.913)+.684*cos(4.71*a-.073*k))*sin(t*pi)
                jaw = x+(width-2.314)*bank*(1.-ice)+shift*bank+ice*rough*.397
                jaw += .571*height*cos(a*9+side)*sin(pi*t)
                xx = side*jaw+bend*(1.-ice)
                drift = (.372*sin(2*a+.081*k)+.381*cos(5*a+side))*sin(pi*t)
                zz = z+drift*ice*.734
                hh = y*(1.+(folds+rough)*.052)+min(1.,x/12.)*(.317*rough+.741*shift)
                hh += (strata*sin(pi*t)+.47*folds)*height
                if 6<=k<=15:
                    hh += .387*cos(a*2+side+.93*k)+.197*sin(a*4+side*2.431-.417*k)
                if k==0:hh = -1.932+.136*sin(2*a)
                if x<17.3:hh = min(1.813,hh)
                p = (xx,hh,zz)
                row.append(p)
                if 5<i<count-6 and k in (8,10,12,15) and rubble.random()<.146:
                    moraine(stone,rubble,p,rubble.uniform(.631,1.327))
                    if 7<=k<=11 and hh<.431 and rubble.random()<.723:
                        cedar(stone,add(p,(.061,-.182,.229)),a,rubble.uniform(1.21,1.784))
                if k==22 and last and rng.random()<.223:
                    icicles(stone,rng,last[k],p,rng.uniform(1.02,2.007))
                if k==15 and 2<i<count-3 and i%6==1:
                    cedar(stone,add(p,(.0,-.196,.0)),a,rng.uniform(1.84,3.11))
            if last:
                for k in range(1,len(row)):
                    dye = profile[k][2]
                    if k in [6,13,14] and side>0 and sin(a*2.87)>.15:dye = GOLD
                    band = .976+.124*cos(a*6+side)+.081*sin(k*1.97+3*a)
                    low = .514 if k in (4,6,9,18,19,22,24,27) else .711
                    high = .786 if k in (6,9,14,16,20,23,28) else .981
                    stone.face(tint(dye,band),[last[k-1],last[k],row[k],row[k-1]],
                               reverse=side<0,shade=(low,high,high*.927,.953*low))
            last = row
            if side<0 and i%3==1 or side>0 and i%4==2:
                d = 3.731+1.263*cos(1.927*i+side)
                h = rng.uniform(.514,1.14)
                if 2<i<count-3:
                    spur(stone,rng,(bend+side*d,-.847,z),(.612,.73),h,GNEISS,count=6,top=FIRN)
    # A shallow meandering bed, with its own UVs across the current.
    last = []
    for i in range(count+1):
        t = i/count
        bend,width = turn(t)
        z = 14.-28.*t
        row = []
        for k in range(9):
            u = k*.25-1.
            x = bend+(width+.98)*u
            h = -.938+.059*sin(x*2.917+t*tau*3)+.031*cos(x*1.247-t*tau*5)
            row.append((x,h,z))
        if last:
            for k in range(8):
                uv = [(k/8,(i-1)/count),((k+1)/8,(i-1)/count),((k+1)/8,t),(k/8,t)]
                water.face(('83beb8',0),[last[k],last[k+1],row[k+1],row[k]],uv)
        last = row
    return stone,water


def high_crest():
    """Distant peaks in the gap beyond the rolling pass."""
    m = Part()
    for i,(x,z,extent,rise) in enumerate([(-22.,-48.,14.52,31.31),(-10.8,-57.2,14.,37.161),
                                         (2.1,-53.6,11.31,19.711),(14.2,-54.4,17.381,34.418),
                                         (24.5,-47.6,12.14,25.621)]):
        massif(m,(x,-11.571,z),extent,rise,.713,i%2+1,segments=26)
    return m


def parts():
    pass_floor,surface = col()
    return {'RidgeNeedles':glacier(),'OuterReef':outer_isle(),'OuterFoam':rock_surf(),
            'SkyPass':pass_floor,'SkyRiver':surface,'ColdCrest':high_crest()}
