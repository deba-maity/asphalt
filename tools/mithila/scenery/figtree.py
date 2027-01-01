"""Stage banyan. The trunk, hair roots and fruit all share the cutaway
material. The existing leaf fans keep their own wind and silhouette.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, tint
from palace_garden import limb, smooth

BARK = ("815336", 2)
SHADE = ("5a4432", 2)
CAMBIUM = ("9b744c", 2)
RIND = ("716044", 2)
# (angle, reach, height, thickness) measured at the old canopy joints
# from tools/mithila/kosala/banyan.py. The same seed is used in the court.
CABLES = (
    (3.7333, 3.0528, 5.8211, 0.1865),
    (4.7780, 1.4618, 7.6986, 0.0804),
    (4.3604, 2.6901, 6.9135, 0.1847),
    (4.5593, 2.9057, 5.4276, 0.1164),
    (5.2580, 1.8933, 6.8215, 0.1808),
    (4.3036, 3.5636, 7.7259, 0.0645),
    (1.7760, 4.2633, 7.0205, 0.0574),
    (3.5283, 4.2406, 6.6176, 0.0546),
    (3.7057, 1.4279, 5.8829, 0.2274),
    (5.2117, 1.9205, 6.0825, 0.0588),
    (4.5874, 3.6231, 7.7435, 0.1017),
    (3.8987, 4.6644, 7.1391, 0.1563),
    (1.1056, 4.2840, 6.2186, 0.1369),
    (4.2909, 4.1087, 7.1682, 0.1939),
)


def broadfoot(m):
    # The open sector faces +X at the Yamuna prayer mark. Strong radial
    # fins fold into the root collar, leaving the same shoulder clearance.
    rows = [(-.18,1.341),(.092,1.176),(.369,1.057),(.674,.977),
            (1.19,.914),(1.784,.862),(2.536,.776),(3.231,.734),
            (4.122,.578),(4.876,.497),(5.561,.422),(6.373,.317),
            (7.043,.261),(7.813,.083)]
    def point(a,h,r,fold=1.):
        groove=.113*sin(7.*a+h*.209)+.124*cos(4.*a-.151*h)+.061*sin(17.*a-.511*h)
        radius=r*(1.+groove*fold)
        return (.103*sin(.85*h)+radius*cos(a), h, .057*sin(1.13*h)+radius*sin(a))
    old=[]
    n=64
    for h,r in rows:
        row=[]
        for j in range(n+1):
            a=tau*(j%n)/n
            w=.637+.438*max(0.,1.-h*.12)
            p=point(a,h,r,w)
            # Stretch the grain vertically and keep the seam on the back.
            row.append((p,(j*4/n,-h*.361),(.66+.19*sin(7.*a+h*.203)+.129*cos(9.*a))*(.69+.32*min(1.,max(.0,h)))))
        if old:
            for i in range(n):
                xyz,uv,shade=zip(old[i],row[i],row[i+1],old[i+1])
                m.face(CAMBIUM,xyz,uv,shade=shade)
        old=row
    rng=Random(73321)
    for j in range(21):
        a=tau*j/21+.113
        side=(cos(a),0.,sin(a))
        width=rng.uniform(.114,.206)
        reach=rng.uniform(1.999,3.821) if side[0]<.56 else rng.uniform(1.21,1.663)
        start=rng.uniform(2.619,4.783)
        bend=rng.uniform(-.117,.193)
        ribs=[]
        for t in (.0,.223,.479,.661,.847,1.):
            y=start*(1.-t)**2.71-.127*t
            r=.85-.099*y+.21*t+(reach-1.06)*t**3.97
            p=point(a+bend*t+.039*sin(5.471*t+j),y,r,.641)
            ribs.append((*p,width*(.581+1.031*sin(t*2.91))))
        limb(m,smooth(ribs,3),tint(BARK,rng.uniform(.931,1.277)),8,ridges=.183,phase=a)
        if j%3==1 or side[0]>.56:
            continue
        p=ribs[-2][:3]
        end=add(p,mul(side,.981))
        limb(m,smooth([(*p,.093),(end[0],.057,end[2]+.117,.071),
                       (end[0]+.083,-.184,end[2]+.27,.007)],3),SHADE,6,phase=a)


def fruit(m,rng,p,a):
    # A stem connects each fig to a spur on the descending root.
    q=add(p,(.184*cos(a),-.083,.184*sin(a)))
    m.branch(SHADE,p,q,.014,.009,5)
    for i in range(rng.randint(2,4)):
        j=a+2.177*i
        pos=add(q,(.069*cos(j),-.037*i-.028,.069*sin(j)))
        m.branch(RIND,q,pos,.008,.004,4)
        paint=(rng.choice(["c86531","8f5637","a1973a","9e2831"]),0)
        m.profile(paint,pos[0],pos[2],[(pos[1]-.081,.016),(pos[1]-.064,.047),
                    (pos[1]-.027,.051),(pos[1],.013)],6,caps=True)


def bridge(m, rng, i, a, length, top, width):
    v=(cos(a),0.,sin(a))
    s=(-v[2],0.,v[0])
    end=mul(v,length)
    join=(.0,rng.uniform(4.61,5.819),.0)
    lip=add(mul(end,.397),(0.,top-.473,.0))
    middle=add(mul(end,.739),(.0,top+.174,.0))
    station=add(end,(.0,top,.0))
    crown=add(station,add(mul(v,.782),(.0,rng.uniform(.39,1.159),.0)))
    knots=[(*join,.291),(*lip,.247),(*middle,.211),(*station,.187),(*crown,.063)]
    limb(m,smooth(knots,4),tint(BARK,rng.uniform(.836,1.127)),9,ridges=.131,phase=a)
    for side in (-1,1):
        start=middle if side<0 else station
        p=add(start,add(mul(s,side*.481),mul(v,.494)))
        tip=add(p,add(mul(s,side*.478),(.0,rng.uniform(.184,.813),.0)))
        limb(m,smooth([(*start,.125),(*p,.069),(*tip,.012)],3),BARK,6,phase=a)
    # Rootlets wind together, part and thicken where they touch the soil.
    def fall(t):
        cable=add(station,mul(s,.196*sin(t*5.413+i)*sin(t*3.142)))
        cable=add(cable,mul(v,.14*sin(3.17*t)-.143*t))
        return add(cable,(.0,-(top+.146)*t,.0))
    cord=[]
    for j in range(14):
        t=j/13.
        r=width*(.722+.394*(1.-t)**2+.854*t**12)
        cord.append((*fall(t),r))
    limb(m,cord,tint(BARK,rng.uniform(.74,1.006)),8,phase=a,ridges=.124)
    for side in (-1,1):
        foot=fall(.836)
        p=add(fall(.956),mul(s,.257*side))
        end=add(fall(1.),add(mul(s,.39*side),mul(v,rng.uniform(-.344,.284))))
        limb(m,smooth([(*foot,width*.574),(*p,width*.713),(*end,width*.184)],3),RIND,7,phase=a)
    for j in range(2 if i%3 else 3):
        reach=rng.uniform(.348,.962)
        def curl(t):
            angle=(2.613+1.14*i)*t+.873*j+a
            lateral=(width+.041+.041*j)*sin(2.84*t)
            return add(fall(t),add(mul(s,cos(angle)*lateral),mul(v,sin(angle)*lateral)))
        stalk=[(*curl(reach*j/14.),.047-.00281*j) for j in range(15)]
        limb(m,stalk,rng.choice((BARK,SHADE,RIND)),5,phase=a+j)
    for j in range(2):
        t=rng.uniform(.32,.743)
        fruit(m,rng,add(fall(t),mul(v,width*.693)),a+.41*j)


def make():
    m=Part()
    broadfoot(m)
    # Ground axes match the prayer, duel and glimpse staging. Keep the
    # floor beside the +X side free for each actor's existing mark.
    rng=Random(46355)
    for i,(a,r,h,d) in enumerate(CABLES):
        bridge(m,rng,i,a,r,h,d)
    return m
