"""Shabari's orchard. All four stems end at the selectable fruit marks.

The stand extends to the right of the picking lane. The ripest bunches
move to a 45 cm woven tray, where both must sit without passing through
the weave or intersecting each other.
"""
from math import cos, sin, pi, tau
from random import Random

import shabari_spring
import shabari_court
from mesh import Part, add, mul, sub, tint, unit
from streambed import spray
from woodland import BARK, DARK, fern, ginger
from rivers import tuft

MARKS = [(-.79,1.32,-.3),(-.21,1.79,-.44),(.37,1.55,-.48),(.901,1.27,-.39)]
PETIOLE = ('856434',3)
SKIN = ('7b8944',0)
LEAF = ('759c36',0)
LAUREL = ('417535',0)
BLOOM = ('ffdaa1',0)
TENDRIL = ('516838',0)


def leaf(m,base,yaw,length,spread,rise,curve,paint):
    """A folded blade broadest near the stem, with a fine raised rib."""
    n = (sin(yaw),.0,cos(yaw))
    side = (cos(yaw),.0,-sin(yaw))
    def mid(t):
        p = add(add(base,mul(n,t*length)),mul(side,spread*.29*sin(t*pi)))
        return add(p,(.0,rise*t+curve*sin(t*pi),.0))
    def edge(t,r):
        width = (sin(t*pi)**.76)*spread*(1.16-.341*t)
        return add(add(mid(t),mul(side,width*r)),(.0,-.391*width,.0))
    for k in range(5):
        a,b = k*.2,(k+1)*.2
        m.branch(TENDRIL,mid(a),mid(b),spread*(.043-.005*k),sides=4)
        for turn in (-1,1):
            points = [mid(a),mid(b)]
            if k!=4:points.append(edge(b,turn))
            if k:points.append(edge(a,turn))
            values = [.626+.377*a,.626+.377*b,1.051,.944][:len(points)]
            for back in (False,True):
                m.face(paint,points,shade=values,reverse=back)


def berry(m,at,size,skin,blush,rng):
    """The clusters use a gentle tint towards the stem. A tiny dark
    blossom scar on the lower end breaks a perfectly spherical profile.
    """
    with m.place(at,rng.uniform(.0,tau),size):
        lat = [(-.984,.097),(-.871,.463),(-.55,.812),(-.112,.983),
               (.318,.917),(.689,.697),(.928,.329),(.919,.067)]
        pigments = zip(bytes.fromhex(blush),bytes.fromhex(skin))
        paint = (''.join('%02x'%round(.592*i+.408*k) for i,k in pigments),5)
        ring = []
        for h,r in lat:
            last,ring = ring,[]
            for j in range(14):
                a = tau*j/14
                d = r*(1.+.018*sin(a*4.138))
                p = (d*sin(a),h,d*cos(a))
                n = unit((p[0],h+.081,p[2]))
                light = 1.021+.237*h+.071*cos(a+.563)
                ring.append((p,n,light))
            if last:
                for j in range(14):
                    points,normal,light = zip(last[j-1],last[j],ring[j],ring[j-1])
                    m.face(paint,points,normals=normal,shade=light)
        m.profile(DARK,.0,.0,[(-1.,.113),(-.941,.14)],7,caps=True)
        for j in range(5):
            with m.place((.0,.948,.0),j*tau/5):
                m.face(SKIN,[(-.061,.0,.0),(.0,-.102,.441),(.12,.0,.048)],reverse=True)
        m.branch(PETIOLE,(.0,.873,.0),(.0,1.131,.0),.073,.043,6,caps=True)


def cluster(ripe):
    m = Part()
    rng = Random(89311)
    colours = (('ffce56','da4d1d'),('ffc745','ba3119'),('ffb526','d44c1c')) if ripe else (
               ('c7dc67','6a9139'),('c9dd6a','608341'),('d7db56','7e9041'))
    ripe_scale = 1. if ripe else .787
    locations = [(-.063,-.046,-.012,.051),(.042,-.024,-.048,.055),
                 (.016,-.082,.043,.058),(-.027,.023,.062,.046),(.072,.029,.031,.044)]
    for j,(x,y,z,r) in enumerate(locations):
        point = (x*ripe_scale,y*ripe_scale,z*ripe_scale)
        size = r*ripe_scale
        berry(m,point,size,*colours[j%3],rng)
        m.branch(SKIN,(.0,.069,.0),add(point,(.0,size,.0)),.007,.004,5)
    m.branch(PETIOLE,(.0,.053,.0),(.0,.116,.0),.009,.006,6,caps=True)
    leaf(m,(.0,.089,.0),1.96,.109,.027,-.035,.012,LEAF)
    leaf(m,(.0,.071,.0),-1.471,.123,.036,-.044,.019,LAUREL)
    return m


def stem(m,i):
    """Each fruit stalk grows from just below the bough. A small gap
    remains after picking, with the surrounding leaves still in place.
    """
    x,y,z = MARKS[i]
    tip = (x,y+.098,z)
    joint = (x-.099,2.067+.044*x,-.407+.041*x)
    half = add(mul(add(tip,joint),.5),(-.014+.023*cos(i*3.941),.0,-.014))
    m.branch(PETIOLE,joint,half,.018,.011,6)
    m.branch(PETIOLE,half,tip,.012,.007,6,caps=True)
    for k in range(4):
        a = .181+.176*k
        p = add(half,mul(sub(tip,half),2.*a-1.)) if a>.5 else add(joint,mul(sub(half,joint),a*2.))
        yaw = (-1.517 if k%2 else 1.33)+.667*cos(2.169*k+i)
        width = .056+.008*sin(i+2.431*k)
        drop = -.076+.084*cos(i+.712*k)
        if i==1:drop+=.121
        leaf(m,p,yaw,.222+.036*k,width,drop,.055,LEAF if k%2 else LAUREL)


def branch():
    """Continuous rings around the central trunk keep the bend welded."""
    m,crown = Part(),Part()
    rng = Random(77152)
    spine = [(1.741,-.27,.567,.337),(1.701,.22,.534,.237),(1.542,.824,.525,.187),
             (1.46,1.312,.318,.168),(1.37,1.777,-.086,.161),(1.278,2.138,-.332,.16),
             (1.294,2.46,-.307,.147),(1.087,2.937,-.214,.134),(.971,3.241,-.169,.108),
             (.847,3.683,-.087,.087),(.61,4.137,.21,.036)]
    last = []
    for x,y,z,r in spine:
        row = []
        for j in range(13):
            a = tau*j/13
            k = r*(1.+.081*cos(4.216*a+y*.523)+.087*sin(7.113*a+y))
            row.append((x+k*sin(a),y,z+k*cos(a)))
        if last:
            for i in range(13):
                colour = tint(BARK,.929+.113*sin(i*3.076))
                m.face(colour,[last[i-1],last[i],row[i],row[i-1]])
        last = row
    for i in range(8):
        a = i*2.4
        base = (1.616,.683,.529)
        root = (1.738+.317*sin(a),.128,.529+.341*cos(a))
        tip = add(root,(.387*sin(a+.168),-.203,.484*cos(a+.168)))
        m.branch(BARK,base,root,.127,.12,7)
        m.branch(BARK,root,tip,.137,.048,7)
        if i%2:tuft(m,rng,tip,.317,8)
    fern(m,(1.527,-.047,-.114),.431,.334,True)
    ginger(m,(1.838,.0,.876),.677,.142,True)
    points = [(1.349,2.123,-.331),(.857,2.121,-.379),(.314,2.084,-.399),
              (-.24,2.051,-.412),(-.883,2.036,-.452),(-1.376,1.997,-.497)]
    for j,(a,b) in enumerate(zip(points,points[1:])):
        m.branch(BARK,add(a,(.024,.0,.0)),b,.097-.012*j,.087-.012*j,8,caps=True)
        tip = add(b,(-.235,.287+.218*cos(j),.269))
        m.branch(BARK,b,tip,.034,.012,6)
        for k in range(4):
            leaf(m,tip,k*2.418,.216+.021*k,.061,.217*cos(k),.046,LEAF if k%2 else LAUREL)
    for i in range(11):
        x,y,z,r = spine[6+i%4]
        yaw = i*2.418
        reach = 1.663+.623*sin(i*3.074)
        a = (x,y,z)
        b = add(a,(.474*reach*sin(yaw),.57,.47*reach*cos(yaw)))
        c = add(b,(.54*reach*sin(yaw),.243+.211*sin(i*1.618),.54*reach*cos(yaw)))
        m.branch(DARK,a,b,.083,.063,7,caps=True)
        m.branch(BARK,b,c,.066,.032,5,caps=True)
        for k in range(4):
            p = add(c,(.461*sin(k*2.418),.196*cos(3.243*k),.462*cos(k*2.418)))
            m.branch(BARK,c,p,.034,.021,5)
            for j in range(7):
                s = rng.uniform(.544,1.271)
                spray(crown,p,j*2.356,s,.613*s,rng.uniform(-.486,.626),
                      (i+j+k)%4,.673+.167*sin(i*2.73))
    return m,crown


def parts():
    trunk,crown = branch()
    # Attach the hanging shoots during the picking activity. The road
    # passes beneath this bough before and after the fruit is gathered.
    stems = Part()
    for i in range(4):stem(stems,i)
    return {**shabari_spring.parts(),**shabari_court.parts(),
            "HostTree":trunk,"HostTreeLeaves":crown,"FruitStems":stems,
            "AutumnFruit":cluster(True),"YoungFruit":cluster(False)}
