"""The living and winter faces of the Himalayan medicine meadow.

Coordinates match summit_range.elevation. The two visits share one mesh.
The winter shader applies the same sloping drift that changes the player's
foot level on the second visit.
"""
from math import cos, sin, tau, pi
from random import Random

from alpine import BARK, flower, rosette
from herbpeak import dent, ROOT
from himalayan import GNEISS, SLATE, ICE, FIRN, icicles
from mesh import Part, add, mul, unit, tint
from medicinals import blossom

STONE = ('756456',0)
SCHIST = ('574850',0)
COPPER = ('e7a04a',4)
TURF = ('918046',5)


def elevation(x,z):
    fall = .0064*x*x+.0047*z*z
    relief = .118*sin(.575*x+.873*z)+.078*cos(x*.777-z*.491)
    return 3.716+.771*cos(x*.247)*cos(z*.208)+relief-fall


def field():
    m = Part()
    last = []
    # Four 0.25 m samples per metre keep ground near the planted foot even
    # at the height of the moving camera. Every interior vertex is shared.
    for i in range(129):
        x = i*.25-16.
        row = []
        for j in range(129):
            z = j*.25-16.
            h = elevation(x,z)
            normal = unit((elevation(x-.05,z)-elevation(x+.05,z),.1,
                           elevation(x,z-.05)-elevation(x,z+.05)))
            row.append(((x,h,z),normal))
            if i and j:
                corners = (last[j-1],last[j],row[j],row[j-1])
                m.face(('ffffff',0),[c[0] for c in corners],normals=[c[1] for c in corners])
        last = row
    return m


def conifer(m,rng,foot,h,phase,tiers):
    """Each bough is a bent, cupped fan of overlapping needle sprays."""
    with m.place(foot,phase,h):
        def trunk(y):
            return (sin(y*3.416)*.034,y,.121*y*y-.061*y)
        last = trunk(-.134)
        for i in range(5):
            t = (i+1)/5.
            end = trunk(t)
            m.branch(BARK,last,end,.006+.047*(1.2-t),.003+.047*(1.-t),7)
            last = end
        for k in range(tiers):
            u = k/(tiers-1)
            level = .143+.836*u
            n = 6 if k<tiers-2 else 4
            for j in range(n):
                y = level+rng.uniform(-.041,.027)
                point = trunk(y)
                a = 2.384*k+j*tau/n+rng.uniform(-.263,.193)
                ray = (sin(a),0,cos(a))
                side = (cos(a),0,-sin(a))
                length = (.34-.258*u)*rng.uniform(.731,1.173)
                rise = rng.uniform(-.117,.013)+.094*u
                reach = length*.517
                mid = add(point,add(mul(ray,length*.723),(0,.743*rise-.063,0)))
                m.branch(BARK,point,mid,.012,.004,3)
                dye = tint(('31563d',13),rng.uniform(.726,1.41))
                for whorl in [0,2]:
                    pierce = (whorl-1)*.279
                    last = []
                    for t,width in [(.0,.153),(.319,.918),(.647,.77),(1.,.076)]:
                        bow = sin(pi*t)
                        dx = length*t
                        dz = length*pierce*bow
                        high = rise*t-.049*bow+.023*(whorl-1)
                        core = add(add(point,mul(ray,dx)),add(mul(side,dz),(0,high,0)))
                        w = width*reach*(.847+.149*cos(3.61*k+1.471*whorl))
                        row = []
                        for off in (-1.,0.,1.):
                            leaf = add(core,mul(side,w*off))
                            drop = abs(off)*(.029+.037*bow)
                            row.append(add(leaf,(0,-drop+.063*pierce*off,0)))
                        if last:
                            for s in [0,1]:
                                uv = [(s*.5,prev_t),(s*.5,t),((s+1)*.5,t),((s+1)*.5,prev_t)]
                                m.face(dye,[last[s],row[s],row[s+1],last[s+1]],uv=uv,
                                       shade=(.617+.271*prev_t,.671+.354*t,.763+.216*t,.696+.197*prev_t))
                        prev_t = t
                        last = row


def forest():
    m = Part()
    rng = Random(8371)
    conifer(m,rng,(0,-.037,0),1.,1.371,7)
    conifer(m,rng,(.294,-.073,.096),.417,3.73,4)
    return m


def heath():
    m = Part()
    rng = Random(62678)
    for i in range(11):
        a = tau*i/11.+rng.uniform(-.271,.219)
        d = (sin(a),.0,cos(a))
        start = mul(d,rng.uniform(.021,.146))
        rise = rng.uniform(.069,.214)
        tip = add(start,add(mul(d,.08+rng.uniform(-.046,.063)),(.0,rise,.0)))
        bend = add(mul(start,1.119),(.0,rise*.737,.0))
        edge = mul((cos(a),0.,-sin(a)),rng.uniform(.008,.019))
        p = add(start,(.0,-.057,.0))
        leaf = tint(('71924a',14),rng.uniform(.847,1.341))
        left,right = add(bend,edge),add(bend,mul(edge,-1.))
        m.face(leaf,[add(p,edge),left,right,add(p,mul(edge,-1.))],
               uv=[(0,0),(0,.68),(1,.68),(1,0)],shade=(.417,.931,.784,.38))
        m.face(leaf,[left,tip,right],uv=[(0,.68),(.5,1.),(1,.68)],shade=(.93,1.,.784))
    return m


def shade():
    # An undulating patch resists decimation to two triangles during
    # import. The shader sets all vertices on the active season's ground.
    m = Part()
    last = []
    for i in range(6):
        row = []
        for j in range(6):
            x,z = .4*i-1.,.4*j-1.
            row.append((x,.037*sin(2.717*x+1.68*z),z))
            if last and j:
                p = [last[j-1],last[j],row[j],row[j-1]]
                uv = [(x*.5+.5,z*.5+.5) for x,y,z in p]
                m.face(('ffffff',0),p,uv=uv)
        last = row
    return m


def lichens():
    m = Part()
    rng = Random(3947)
    for i in range(12):
        a = tau*i/12.
        d = .317+.321*cos(a)
        p = (.716*sin(a),-.163,.816*cos(a)*d)
        direction = (.643*sin(a),1.,-.341)
        dye = ICE if i in [2,7] else SLATE if i%2 else STONE
        dent(m,rng,p,direction,rng.uniform(.48,.931),rng.uniform(.316,.417),dye)
        if i in (2,6,9):
            rosette(m,add(p,(.0,.21,.28)),.713,a)
    return m


def bed(hue):
    m = Part()
    for j in range(8):
        a = j*2.399
        r = .177+.078*j
        size = .674+.361*sin(j*2.032)
        p = (sin(a)*r,-.021,cos(a)*r)
        blossom(m,p,size,hue,a+.834)
    blossom(m,(0,0,0),1.226,hue,.619*hue,large=True)
    return m


def sill(ice):
    """The lookout and the exposed root chamber have different rings."""
    rng = Random(3711 if ice else 1781)
    m = Part()
    count = 69
    field_tint = FIRN if ice else TURF
    profile = [(1.761,.0 if ice else -.131,field_tint),
               (2.681,.0,field_tint),(3.174,.0,field_tint),
               (3.449,-.093,ICE if ice else STONE),
               (3.74,-.164,FIRN if ice else TURF),
               (3.876,-.384,ICE if ice else SCHIST),
               (3.691,-.614,SLATE),(3.841,-.881,GNEISS),(3.951,-1.173,SLATE),
               (3.87,-1.641,GNEISS),(4.413,-1.972,ICE if ice else STONE),
               (4.237,-2.941,SLATE),(4.46,-4.311,GNEISS),
               (4.614,-5.018,SLATE),(5.809,-6.541,GNEISS)]
    if ice:
        profile += [(5.87,-7.223,ICE),(6.117,-8.177,SLATE),(7.446,-10.941,GNEISS),
                    (7.41,-11.743,SLATE),(8.219,-12.784,ICE),(9.44,-17.317,GNEISS),
                    (11.637,-26.237,SLATE)]
    last = []
    for k,(r,y,paint) in enumerate(profile):
        row = []
        for i in range(count):
            a = tau*i/count
            edge = min(1.,k*.276)
            noise = rng.uniform(-.117,.117)
            turn = (sin(4*a+.561*k)+.46*cos(9*a)+.37*cos(17*a+.331*k))
            shoulder = .191*sin(3*a)+.117*cos(5*a+.61)
            radius = r+edge*(.218*turn+.971*shoulder+noise)+(0.217 if ice else .0)
            h = y*(1.+.082*turn+.427*shoulder)+edge*noise*(1.9 if k>3 else .0)
            if ice and k<3:h=.0
            row.append((sin(a)*radius,h,cos(a)*radius))
        for i in range(count):
            if not k:
                center = (.0,.0 if ice else -.171,.0)
                m.face(field_tint,[center,row[i-1],row[i]],shade=(.771,.896,.941))
                continue
            dark = .438 if k in [5,8,11,16] else .73
            pale = .717 if k in [6,9,12,17] else .953
            m.face(paint,[last[i-1],last[i],row[i],row[i-1]],
                   shade=(pale,.913*pale,.891*dark,dark),reverse=True)
            if k==5 and ice and i%3==0:
                icicles(m,rng,row[i-1],row[i],.831+.316*cos(i*2.314))
            if k in [4,7,11] and (i+k)%3==0:
                a = i*tau/count
                d = (sin(a),0,cos(a))
                foot = row[i]
                tilt = add(mul(d,.417),(.0,1.,.0))
                rock = SLATE if i%2 else GNEISS
                dent(m,rng,foot,tilt,rng.uniform(.333,.918),rng.uniform(.216,.537),rock)
                if k==4 and ice and i%2:
                    rosette(m,add(foot,mul(d,-.316)),1.281,a)
        last = row
    if not ice:
        for i in range(16):
            a = tau*i/16
            d = (sin(a),0,cos(a))
            crosswise = (cos(a),0,-sin(a))
            last = add(mul(d,1.391),(.0,-.13,.0))
            radius = rng.uniform(.131,.237)
            for j in range(1,9):
                u = j/8.
                tip = add(mul(d,1.391+2.491*u),(.0,.321*sin(pi*u)-.129-.283*u**4,.0))
                tip = add(tip,mul(crosswise,.167*sin(u*8.366+1.94*i)))
                paint = ROOT if j%3 else BARK
                m.branch(paint,last,tip,radius*(1.11-u),radius*(1.034-u),6)
                if i%4==2:
                    # The four golden seams fall directly under the four
                    # interactive roots, in the order chosen by the player.
                    m.branch(COPPER,add(last,(0,.069,0)),add(tip,(0,.062,0)),
                             radius*(1.091-u)*.77,radius*(1.024-u)*.73,6)
                last = tip
    return m


def parts():
    m = {"MeadowFloor":field(),"CedarStand":forest(),"Heath":heath(),"HeathShade":shade(),
         "MoraineBlock":lichens(),"RootCradle":sill(False)}
    for i,name in enumerate(["SunBloom","MoonBloom","CoralBloom","LakeBloom"]):
        m[name] = bed(i)
        plant = Part()
        flower(plant,(0,0,0),1.,i,.714*i)
        m["Wild"+name] = plant
    return m
