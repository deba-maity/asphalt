"""The simsapa shelter, flowering orchard and garden walks at Lanka.

All tree meshes are local to the original pivots. The large tree's +X side
is open for Sita and the two conversation cameras. The other trunks and their
crowns can fall together during the guard encounter.
"""
from math import sin, cos, tau, pi
from random import Random

from mesh import Part, add, sub, mul, unit, cross, tint

# The two trees share Kosala's bark shader and the existing spray atlas.
# Slot 2 in a scenery GLB maps to kind 1 in the craft material.
BARK = ("805335", 2)
BUTTRESS = ("785136", 2)
CAMBIUM = ("b7976a", 2)


def smooth(knots, steps):
    values = []
    ns = len(knots)
    for i in range(ns-1):
        for j in range(steps):
            t = j/steps
            values.append(tuple(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
                                for a,b,c,d in zip(knots[max(0,i-1)], knots[i], knots[i+1], knots[min(ns-1,i+2)])))
    return values+[knots[-1]]


def limb(m, points, colour, sides=9, *, ridges=.087, flatten=False, phase=0.):
    # Parallel transport limits twisting of the woody fibres at branch forks.
    prior = (0.,1.,0.) if flatten else (0.,0.,1.)
    rows = []
    v = 0.
    for j, p in enumerate(points):
        prev, nxt = points[max(0,j-1)], points[min(len(points)-1,j+1)]
        direction = unit(sub(nxt[:3], prev[:3]))
        if abs(sum(k*l for k,l in zip(direction, prior)))>.988:
            prior = (1.,0.,0.)
        side = unit(cross(direction, prior))
        prior = unit(cross(side, direction))
        v += sum((p[i]-prev[i])**2 for i in range(3))**.5
        row = []
        for i in range(sides+1):
            a = tau*(i%sides)/sides+.031*sin(v*.81+phase)
            vein = sin(7.*a+.357*v+phase)*.692+.51*sin(3.*a-.13*v)
            factor = 1.+ridges*vein
            d = add(mul(prior, cos(a)),mul(side,sin(a)))
            n = unit(add(d,mul(direction,(prev[3]-nxt[3])*.73)))
            if flatten:
                d = (d[0]*1.16, d[1]*.71, d[2]*1.16)
            q = add(p[:3],mul(d,p[3]*factor))
            uv = (i/sides*max(1, round(points[0][3]*4.6)), -v*.44)
            tone = (.831+.116*vein+.068*sin(a*17.))*(.63+.37*min(1.,max(0.,q[1])/.537))
            row.append((q,uv,n,tone))
        rows.append(row)
    for before, after in zip(rows,rows[1:]):
        for i in range(sides):
            xyz, uv, n, shade = zip(before[i],before[i+1],after[i+1],after[i])
            m.face(colour, xyz, uv, n, shade)
    for i in range(sides):
        m.face(colour, [rows[-1][i][0],rows[-1][i+1][0],points[-1][:3]])


def spray(m, base, angle, pitch, reach, breadth, atlas, shade):
    half = mul((cos(angle), 0, -sin(angle)),breadth)
    axis = mul((sin(angle),0,cos(angle)),reach)
    tip = add(add(base,axis),(0,pitch,0))
    mid = add(add(base,mul(axis,.481)),(0,pitch*.451+.196*breadth,0))
    normal = unit((sin(angle),.92+.14*pitch,cos(angle)))
    dye = (.56,.39,.743,(32+atlas)/255.)
    sections = [(base,.42,.983,.54), (mid,.899,.56,.824), (tip,1.,.018,1.)]
    for low, high in zip(sections,sections[1:]):
        a, b = mul(half,low[1]),mul(half,high[1])
        m.face(dye,[sub(low[0],a),add(low[0],a),add(high[0],b),sub(high[0],b)],
               [(.019,low[2]),(.981,low[2]),(.981,high[2]),(.019,high[2])],
               normals=[normal]*4, shade=[low[3]*shade]*2+[high[3]*shade]*2)


def tree(shelter):
    m, canopy = Part(), Part()
    rng = Random(71652 if shelter else 627)
    height = 6.3 if shelter else 9.943
    r = 1.123 if shelter else .683
    def centre(t):
        return (-.183*sin(t*5.62)+.037*sin(17.*t),height*t,-.361*t+.068*sin(t*8.66))
    path = [(*centre(t),k*r) for t,k in [(-.027,1.26),(.016,1.051),(.089,.876),
            (.213,.732),(.429,.599),(.641,.511),(.771,.319),(.918,.152),(1.,.043)]]
    limb(m,smooth(path,3),BARK,43 if shelter else 27,ridges=.151,phase=.91)
    for i in range(13 if shelter else 9):
        a = 1.084+i*.339 if shelter else i*tau/9
        extent = rng.uniform(2.414,3.947) if shelter else rng.uniform(1.612,2.544)
        start = rng.uniform(.136,.397)
        def root(t, bend, rise, girth):
            theta = a+bend*sin(1.9*i+5.11*t)
            x, h, z = centre(rise*start)
            d = .517*r+(extent-.517*r)*t
            return x+d*cos(theta),h-.193*t*t,z+d*sin(theta),girth*r
        roots = [root(0,.0,1.,.197),root(.063,.13,.601,.214),root(.214,.142,.196,.286),
                 root(.511,.22,.075,.189),root(.81,.166,.013,.097),root(1.,.083,.0,.029)]
        limb(m,smooth(roots,2),tint(BUTTRESS,rng.uniform(.93,1.26)),10,
             ridges=.197,flatten=True,phase=a)
        if i%2==1:
            x,y,z,_=roots[3]
            limb(m,[(x,y,z,.116*r),(x+.28*cos(a+.97),.083,z+.28*sin(a+.97),.083*r),
                    (x+1.07*cos(a+.71),-.136,z+1.07*sin(a+.71),.031*r)],BUTTRESS,7,flatten=True)
    for i in range(11 if shelter else 9):
        t = .437+.047*i if shelter else .46+.055*i
        a = 2.41*i+.32
        if shelter and t<.6 and cos(a)>.059:
            a+=pi
        origin = centre(t)
        rise = rng.uniform(1.71,3.12)
        extent = rng.uniform(2.47,4.81) if shelter else rng.uniform(2.017,3.63)
        girth = rng.uniform(.159,.314)*r
        def stem(u, turn, h, radius):
            angle = a+turn
            return (*add(origin,(cos(angle)*extent*u,rise*h,sin(angle)*extent*u)),radius*girth)
        joints = [stem(0,0,0,1.),stem(.23,.092,.463,.848),stem(.519,.16,.638,.537),
                  stem(.794,.034,1.,.296),stem(1.,.12,.916,.09)]
        limb(m,smooth(joints,2),tint(BARK,1.062),8)
        for j in range(3):
            side = (-1.,1.,1.)[j]
            u = (.528,.608,.926)[j]
            tip = stem(u+.164,side*.611,1.144+.129*j,.047)
            midpoint = stem(u+.051,side*.254,.861+.091*j,.263)
            limb(m,[(*joints[2+j//2][:3],.39*girth),midpoint,tip],BARK,6)
            for k in range(7):
                angle = tau*k/7+a
                dye = (0,1,2,3,5,4,7)[k] if not shelter else (0,1,2,3,1,4,7)[k]
                spray(canopy,tip[:3],angle,rng.uniform(-1.283,1.274),rng.uniform(1.04,1.871),
                      rng.uniform(.92,1.396),dye,rng.uniform(.67,1.))
        # Branch tips break up the regular line of the canopy.
        for j in range(5):
            spray(canopy,joints[-1][:3],tau*j/5+a,rng.uniform(-1.051,.42),
                  rng.uniform(.636,1.44),.78,7 if j%2 else 3,.841)
        if shelter and cos(a)<.29 and i%3!=1:
            x,y,z,_ = joints[2]
            # Aerial roots reach the earth, tapering tendrils end under a leaf.
            for k in range(3):
                end = -.163 if k==0 else y*rng.uniform(.23,.69)
                tendril = [(x+.083*sin(4.8*t+k),y+(end-y)*t,z+.066*k*t+.103*sin(6.*t),.063+.021*t if k==0 else .026-.02*t)
                           for t in (0.,.13,.34,.61,.74,.914,1.)]
                limb(m,tendril,BUTTRESS,7)
                if k:
                    for j in range(3):
                        spray(canopy,tendril[-1][:3],a+2.26*j,-.281,.417,.284,7,.812)
    return m,canopy


def fallen():
    # Broken timber in the later visits sits below Hanuman's line of sight.
    # The animated fall still uses the standing design until the scene cuts.
    wood, sprays = Part(), Part()
    path = [(.0,-.037,.0,.671),(.072,.769,-.018,.513),(.021,1.871,-.116,.443),
            (-.12,2.412,-.082,.38),(-.144,3.601,-.156,.302),(-.109,4.334,-.287,.253)]
    limb(wood,smooth(path,4),BUTTRESS,21,ridges=.139)
    x,y,z,r = path[-1]
    for i in range(17):
        a = tau*i/17
        h = .336+.259*sin(i*1.91)+.058*sin(i*.71)
        limb(wood,[(x+r*cos(a)*.816,y-.036,z+r*sin(a)*.816,.063),
                   (x+r*cos(a)*.91,y+.083,z+r*sin(a)*.927,.044),
                   (x+r*cos(a)*.981,y+h,z+r*sin(a)*1.11,.013)],CAMBIUM,5)
    for j in range(4):
        sign = -1 if j%2 else 1
        start = path[2+j//2][:3]
        tip = add(start,(sign*(.714+.139*j),1.39+.192*j,.371+.154*sin(j*2.53)))
        limb(wood,[(*start,.152),(*add(start,(sign*.436,.579,.229)),.114),(*tip,.052)],BARK,7)
        for k in range(8):
            spray(sprays,tip,tau*k/8,.369*cos(k*2.19),.573,.397,7 if k%5==0 else (k%3),.806)
    return wood,sprays


def shade():
    trunk, crown=tree(True)
    sal, blossoms=tree(False)
    debris, twigs=fallen()
    return {"SimsapaWood":trunk,"SimsapaCrown":crown,"SalWood":sal,"SalCrown":blossoms,
            "BrokenWood":debris,"BrokenCrown":twigs}
