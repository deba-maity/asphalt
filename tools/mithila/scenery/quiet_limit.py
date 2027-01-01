"""Wetter, unworked forest beyond the last pair of flowering trees.

Low shelves grip either side of the old route. The broken sal leans in
high above it, its open heartwood and bark chambers facing the travellers.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, sub, tint, unit, cross
from palace_garden import limb, smooth
from rivers import tuft
from woodland import fern, ginger, ledge, GREY, SLATE

CHAR = ('362e2b',2)
BARK = ('70513a',2)
SCAR = ('b08554',2)
HEART = ('b58b64',2)
SPLIT = ('4f412f',2)
MOSS = ('687040',2)


def relief(m):
    """Find the changing face of the trunk under the nest rim."""
    vertices = list(m.vertices)
    triangles = []
    for i in range(0,len(m.triangles),3):
        a,b,c = [vertices[k] for k in m.triangles[i:i+3]]
        u,v = sub(b,a),sub(c,a)
        det = u[0]*v[1]-u[1]*v[0]
        if det>.000001:
            triangles.append((a,u,v,det))

    def depth(x,y):
        found = []
        for a,u,v,det in triangles:
            dx,dy = x-a[0],y-a[1]
            s = (dx*v[1]-dy*v[0])/det
            t = (dy*u[0]-dx*u[1])/det
            if s>=-.0001 and t>=-.0001 and s+t<=1.0001:
                found.append(a[2]+s*u[2]+t*v[2])
        return max(found)
    return depth


def rim(m,depth,x,y,width,height):
    """Scalloped collar and recessed, dark nest cavity."""
    old = None
    for h,r,ink in [(-.014,1.14,SPLIT),(.027,.968,BARK),(.036,.849,SCAR),
                    (.041,.817,HEART),(.017,.747,CHAR)]:
        row = []
        for i in range(13):
            a = tau*i/13
            q = r*(1.+.126*sin(7.143*i))
            u,v = x+q*width*cos(a),y+q*height*sin(a)
            row.append((u,v,depth(u,v)+h+.005*cos(2.1*i)))
        if old:
            for i,p in enumerate(row):
                j = (i+1)%len(row)
                m.face(ink,[old[i],old[j],row[j],p])
        old = row
    for i,p in enumerate(row):
        m.face(('141112',2),[p,row[(i+1)%len(row)],(x,y,depth(x,y)+.011)])


def bole(m,rng):
    # Paired splinters surround the missing inner cylinder. The same
    # outline is carried through the hollow down to the low fork.
    n = 19
    chips = [.366+.29*sin(.73*j)+rng.uniform(-.38,.27) for j in range(n)]
    rows = []
    for x,y,z,r,chip,ink,light in [
            (.0,-.381,.0,.833,.0,CHAR,.596),(.21,.41,.08,.624,.0,SPLIT,.756),
            (.089,1.231,.114,.521,.0,BARK,.847),(-.038,1.947,.0,.469,.0,BARK,.911),
            (.311,2.991,-.153,.432,.0,BARK,.979),(.529,3.464,-.036,.374,.0,BARK,.904),
            (.729,4.192,.097,.298,.0,SPLIT,.821),(.754,4.65,.131,.271,1.,BARK,1.),
            (.754,4.65,.131,.241,1.,SCAR,1.),(.756,4.644,.134,.227,.955,HEART,.919),
            (.737,4.315,.116,.211,.134,SPLIT,.693),(.723,4.088,.096,.189,.0,CHAR,.336),
            (.693,3.651,.041,.054,.0,CHAR,.137)]:
        row = []
        for j in range(n):
            theta = j*tau/n
            radii = r*(1.+.097*sin(7.*theta)+.041*sin(3.*theta+.79*y))
            row.append((x+sin(theta)*radii,y+chip*chips[j],z+cos(theta)*radii))
        if rows:
            old,lum = rows[-1]
            for j in range(n):
                k = (j+1)%n
                m.face(tint(ink,.881+.189*sin(j*1.868)),
                       [old[j],old[k],row[k],row[j]],shade=(lum,lum,light,light))
        rows.append((row,light))
    for j in range(n):
        m.face(CHAR,[row[j],row[(j+1)%n],(.68,3.464,.041)])
    depth = relief(m)
    rim(m,depth,.044,2.067,.126,.156)
    rim(m,depth,.131,2.453,.078,.103)
    rim(m,depth,.611,3.61,.107,.164)
    for j in range(4):
        with m.place((.118,.0,.081),j*1.571):
            line = [(.13,1.161,.304,.277),(.0,.898,.487,.236),
                    (-.044,.386,.657,.307),(.126,.171,1.297,.191),
                    (.211,.089,1.783,.087),(.073,-.241,2.461,.059)]
            limb(m,smooth(line,3),SPLIT,9,flatten=True)


def twig(m,p,q,r,rng):
    ray = unit(sub(q,p))
    side = unit(cross(ray,(0,0,1)))
    scale = rng.uniform(.56,.821)
    joint = add(add(p,mul(sub(q,p),scale)),mul(side,.177))
    limb(m,smooth([(*p,r),(*joint,r*.579),(*q,.009)],2),BARK,5)
    tip = add(joint,add(mul(sub(q,p),.489),mul(side,.344)))
    m.branch(BARK,joint,tip,r*.38,.006,5)


def snag():
    m = Part()
    rng = Random(7193)
    bole(m,rng)
    for knots,dye in [
            ([(.259,2.546,-.036,.381),(1.13,2.886,.086,.284),
              (1.759,3.354,.48,.217),(2.266,3.717,.311,.203),
              (3.309,4.676,.161,.146),(4.51,4.993,.277,.08),(5.386,4.874,.06,.034)],BARK),
            ([(.284,1.754,-.077,.391),(-.671,1.937,-.038,.376),
              (-1.214,2.489,.029,.303),(-1.571,3.251,.446,.186),
              (-1.827,3.991,.917,.147),(-2.463,4.978,.68,.043)],SPLIT),
            ([(2.372,3.89,.233,.189),(2.881,4.516,-.637,.124),
              (3.076,5.121,-.837,.073),(3.277,6.127,-1.139,.036)],CHAR),
            ([(.527,3.397,-.016,.211),(.349,4.239,-.857,.194),
              (.295,5.941,-.951,.087),(.716,6.661,-.787,.024)],BARK),
            ([(-1.201,2.413,-.086,.201),(-2.317,2.815,-.514,.087),
              (-3.38,2.977,-.48,.061)],SPLIT)]:
        limb(m,smooth(knots,4),dye,9,ridges=.149)
        for t in knots[1:]:
            q = add(t,((1 if t[0]>.0 else -1)*rng.uniform(.457,1.17),
                       rng.uniform(.364,1.632),rng.uniform(-.97,.54)))
            twig(m,t[:3],q,t[3]*.495,rng)
        high = knots[-1][:3]
        m.branch(SCAR,high,add(high,(.073,.166,-.077)),.076,.016,6,caps=True)
    # Fragments of shelf fungus layered into the damp root collar.
    for i in range(11):
        a = -.14*i+.523
        b = 1.617-.084*i
        z = .352+.023*i
        with m.place((.073+.047*i*.34,b,.114),a):
            m.branch(MOSS,(0,0,z-.039),(0,.04,z+.027),.076,.084,9,caps=True)
    return m


def scree():
    m = Part()
    rng = Random(7392)
    for j,(x,z,w,h,d) in enumerate([(-.13,-.319,1.09,1.814,.973),
                                    (-.92,.096,1.11,1.073,.767),
                                    (-1.823,.483,.859,.71,.761),
                                    (.537,.687,.823,.997,.718),
                                    (1.337,.373,.776,.621,.757),
                                    (1.981,.331,.536,.397,.711),
                                    (-.991,-.721,.736,1.366,.612)]):
        ledge(m,rng,(x,-.156,z),(w,h,d),SLATE if j%2 else GREY,9)
    for j in range(15):
        x = .583*cos(j*1.155)+2.07*sin(j*2.1781)
        z = 1.292+.312*sin(j*2.487)
        ledge(m,rng,(x,-.071,z),(.194,.097+abs(x*.073),.249),GREY,6,True)
        if j%3<2:tuft(m,rng,(x-.083,-.03,z+.133),.271,7)
    for j in range(6):
        x = 2.317-.932*j
        z = 1.129+.319*sin(1.747*j)
        p = (x,-.036,z)
        if j%2:
            fern(m,p,.811+.109*cos(j),j*1.247,True)
        else:
            ginger(m,p,.917,.732*j,False)
    return m


def parts():
    return {'HollowSal':snag(),'ForestSchist':scree()}
