"""The western shallows of Pampa. The bramble and wet stone routes
meet again below the granite ridge. A second flow feeds the blue lotus
bed, with the largest bloom directly at the brothers' point of interest.
"""
from math import cos, sin, pi, tau
from random import Random

import pampa_flood
from mesh import Part, add, mul, tint, unit
from palace_garden import limb, smooth
from pampa import DARK, SLATE, WARM
from rivers import stone, tuft
from streambed import spray
from woodland import BARK, fern, ginger, ledge

SLOPE = ('957559',14)
BRIAR = ('75492d',3)
TIP = ('ddd399',0)
LEAF = ('728737',8)
SCARLET = ('f68b29',8)
BLOSSOM = ('ffb947',8)
SAFFRON = ('ffcb64',8)
STEM = ('4e8c54',8)


def blue():
    """Fold a blue water lily around a ring of golden stamens."""
    m = Part()
    m.branch(STEM,(.019,-.077,-.021),(.0,.073,.0),.007,.004,6)
    for tier,count,colour in [(0,12,('4355f1',8)),(1,9,('607dff',8)),(2,8,('8fb5ff',8))]:
        for j in range(count):
            angle = j*tau/count+.289*tier
            reach = .139-.037*tier
            height = .048+.032*tier+.013*sin(j*3.36+tier)
            width = .033-.006*tier
            dye = tint(colour,.969+.083*sin(1.743*j))
            with m.place((.0,.068,.0),angle):
                old = []
                for t,w in [(.0,.121),(.24,.761),(.53,1.),(.81,.632),(1.,.013)]:
                    y = height*t*t+.018*sin(t*pi)
                    z = .011+reach*t
                    row = [(s*w*width,y+abs(s)*w*.011,z-.011*w*abs(s)) for s in (-1.,.0,1.)]
                    n = [unit((-.427*s,1.,-2.*height*t/reach)) for s in (-1.,.0,1.)]
                    light = .53+.761*t
                    if old:
                        for i in range(2):
                            nodes = [old[i],row[i],row[i+1],old[i+1]]
                            normal = [normals[i],n[i],n[i+1],normals[i+1]]
                            for back in (False,True):
                                m.face(dye,nodes,normals=normal,reverse=back,shade=(shade,light,light,shade))
                    old,normals,shade = row,n,light
    m.profile(SAFFRON,.0,.0,[(.057,.013),(.085,.031),(.111,.023),(.119,.017)],9,caps=True)
    for i in range(15):
        a = tau*i/15
        p = (.013*sin(a),.083,.013*cos(a))
        q = (.033*sin(a),.143+.008*cos(i*1.719),.033*cos(a))
        m.branch(BLOSSOM,p,q,.004,.003,4,caps=True)
    return m


def thorn(m,rng,base,heading,scale):
    """Arched stems with paired points and a handful of visible flowers."""
    with m.place(base,heading,scale):
        stem = [(.0,-.101,.0,.048),(.014,.342,.011,.036),
                (-.067,.712,.083,.024),(.042,.931,.331,.016),(.09,.879,.592,.009)]
        limb(m,smooth(stem,2),BRIAR,6)
        for k in range(9):
            a = k*2.587+rng.uniform(-.236,.236)
            i = 1+k//3
            t = (k%3)*.343
            origin = add(mul(stem[i],1.-t),mul(stem[i+1],t))
            tip = add(origin,(.253*sin(a),.213+.117*cos(i),.187*cos(a)))
            m.branch(BRIAR,origin,tip,.011,.005,5)
            side = (.049*cos(a),.0,-.049*sin(a))
            for sign in (-1.,1.):
                joint = add(mul(origin,.573),mul(tip,.427))
                barb = add(add(joint,mul(side,1.37*sign)),(.0,.077,.0))
                m.branch(TIP,joint,barb,.013,.001,4)
                p = add(tip,mul(side,2.803*sign))
                middle = add(add(tip,mul(side,1.411*sign)),(.0,.062,.0))
                for s in (-1.,1.):
                    edge = add(middle,(.024*s*sin(a),-.018,.024*s*cos(a)))
                    for back in (False,True):
                        m.face(LEAF,[tip,edge,p,middle],reverse=back)
            if k%3!=1:continue
            for i in range(6):
                with m.place(tip,i*tau/6):
                    p = [(.0,.0,.0),(-.021,.029,.038),(.0,.061,.064),(.02,.034,.042)]
                    for back in (False,True):
                        m.face(SCARLET if k==1 else BLOSSOM,p,reverse=back)
            m.branch(SAFFRON,tip,add(tip,(.0,.048,.0)),.013,.006,5,caps=True)


def moraine():
    """The stone divider rises only between the two paths. Keep the
    northeastern corner low for the camera during the held handoff."""
    m = Part()
    rng = Random(1744)
    for i,(x,z,w,h,d) in enumerate([
            (-29.336,36.368,.752,.668,.767),(-30.418,36.426,1.021,1.17,1.036),
            (-31.417,36.539,.64,.921,.834),(-31.253,36.954,.711,.651,.73),
            (-30.12,37.027,.862,.554,.565),(-31.114,35.986,.613,.831,.521)]):
        ledge(m,rng,(x,-.164,z),(w,h,d),[WARM,SLATE,SLOPE,DARK][i%4],9,lean=-.137)
        if i%2==1:fern(m,(x,.141,z+d*.58),.72,.419*i,True)
    for i in range(20):
        x = -29.396-.119*i
        z = 36.111+.212*cos(i*1.133)
        side = 1. if i%2 else -1.
        p = (x,-.023,z+side*.761)
        scale = rng.uniform(.089,.241)
        stone(m,rng,p,(1.273*scale,.881*scale,1.1*scale),7)
        tuft(m,rng,add(p,(.111,.0,.087)),.316+.171*sin(5.161*i),7)
    for k in range(5):
        x = -29.619-.361*k
        z = 35.663+.116*sin(k*1.741)
        thorn(m,rng,(x,.0,z),2.218+.316*k,.887+.146*sin(k*4.126))
    for k in range(5):
        x = -28.832-.816*k
        z = 32.68+.127*sin(k*2.519)
        thorn(m,rng,(x,.0,z),.871+.33*k,1.177+.183*sin(k*1.857))
        tuft(m,rng,(x-.216,.0,z+.113),.63,8)
    # Tangle woody creepers around the large hooked stems. Their tips
    # stay on the north side of the high path.
    for j in range(3):
        knots = []
        for i in range(13):
            x = -28.034-.44*i
            z = 32.477+.237*sin(2.74*i+2.26*j)
            y = (.471+.211*cos(1.793*i+j))*sin(pi*i/12)-.051
            knots.append((x,y,z,.039+.009*cos(1.91*i)))
            if i%2==j%2:tuft(m,rng,(x,.0,z+.216),.681,8)
        limb(m,smooth(knots,2),BRIAR,6,phase=1.73*j)
    for i in range(14):
        x = -27.963-.43*i
        z = 32.273+.179*cos(2.139*i)
        r = rng.uniform(.266,.581)
        stone(m,rng,(x,-.071,z),(r,.971*r,.88*r),7)
    return m


def crown():
    """A flowering tree rising between two ribs of weathered granite.
    Trunks and supporting rocks cast into the ground mask. Sprays share
    the atlas and camera cutout already used by the lakeside trees.
    """
    m,leaves = Part(),Part()
    rng = Random(9952)
    for i in range(6):
        p = (-2.214+i*.83,-.214,.315*cos(i*1.381))
        h = .981+.761*sin(i*.627+.387)+.311*cos(3.09*i)
        ledge(m,rng,p,(.972,h+.274,.877),SLOPE if i%2 else DARK,8,lean=.317)
        tuft(m,rng,add(p,(.14,.213,.872)),.671,9)
        if i%2==0:ginger(m,add(p,(-.224,.197,.763)),.831,2.297*i,True)
    for i in range(5):
        p = (1.788*cos(2.971*i)+.574*sin(i),-.083,1.057+.481*sin(1.43*i))
        scale = .314+.117*cos(i*1.514)
        stone(m,rng,p,(.629,scale+.271,.43),8)
        tuft(m,rng,add(p,(.363,.147,.391)),.641,7)
    limb(m,smooth([(.0,-.15,-.027,.636),(-.181,1.684,.061,.486),(.511,3.244,-.071,.337),
                   (.187,4.631,.161,.214),(-.286,5.614,.761,.089)],4),
         BARK,13,ridges=.176)
    for j in range(6):
        a = j*1.051-.138
        bend = sin(a),.0,cos(a)
        cross = cos(a),.0,-sin(a)
        base = add((-.164,1.946,.032),mul(bend,.311))
        root = add((.0,.357,.0),mul(bend,1.417))
        foot = add(add((.0,-.161,.0),mul(bend,1.874)),mul(cross,.473))
        limb(m,smooth([(*base,.179),(*add(mul(add(base,root),.5),mul(cross,.171)),.137),
                       (*root,.073),(*foot,.044)],3),BRIAR,6)
    for j in range(9):
        a = j*2.41
        start = (.27,2.877+.174*j,.037)
        reach = rng.uniform(2.627,3.76)
        side = (sin(a),.0,cos(a))
        cross = (cos(a),.0,-sin(a))
        h = .416+.881*sin(j*1.791)
        branch = add(start,add(mul(side,reach*.37),(.0,.669+h*.216,.0)))
        turn = add(branch,add(mul(side,reach*.319),(.0,.421+h*.366,.0)))
        tip = add(turn,add(mul(side,reach*.276),(.0,.441+h*.418,.0)))
        limb(m,smooth([(*start,.176),(*branch,.141),(*turn,.096),(*tip,.032)],3),BARK,7,phase=a)
        for i in range(3):
            d = 1.06*(i-1)
            b = add(tip,mul(cross,d))
            b = add(b,(.0,.297+.387*sin(i*2.514),.0))
            m.branch(BARK,turn,b,.052,.024,6)
            for k in range(9):
                r = rng.uniform(.974,1.781)
                yaw = a+2.354*k
                spray(leaves,b,yaw,r,.526*r,rng.uniform(-.714,.94),
                      (k+j)%4,.68+.114*cos(i+1.631*k))
            if j%3==2:continue
            # The flowers hang in curved racemes rather than rising
            # through the upper leaf plane like spikes.
            base = add(mul(b,.789),mul(turn,.211))
            old = base
            for k in range(8):
                q = add(old,(.017*sin(1.17*k),-.076-.016*sin(3.174*j),.018*cos(i)))
                m.branch(STEM,old,q,.011,.007,4)
                for side in (-1.,1.):
                    root = add(q,(.023*side,-.024,.0))
                    p = add(q,(.116*side,-.113,.098*cos(k*2.133)))
                    for back in (False,True):
                        m.face(SCARLET if k<5 else BLOSSOM,
                               [old,add(root,(.0,.018,-.072)),p,add(root,(.0,.018,.069))],
                               reverse=back,shade=(.484,.713,1.274,.883))
                old = q
    return m,leaves


def lookout():
    """A shoulder of Rishyamuka, outside the final sightline at x=-37."""
    m = Part()
    rng = Random(14439)
    for i,(x,z,w,h) in enumerate([(-3.241,.278,1.481,2.233),(-1.971,-.396,1.461,3.761),
                                  (-.329,-.171,1.463,5.352),(1.417,-.268,1.957,4.261),
                                  (3.231,.071,1.264,2.646),(-.43,1.481,1.34,1.718)]):
        ledge(m,rng,(x,-.261,z),(w,h,1.27),WARM if i%2==0 else SLATE,9,lean=.26)
        for k in range(3):
            p = (x+.46*k,-.111,z+.787+.261*k)
            h = rng.uniform(.421,1.184)
            ledge(m,rng,p,(.583,h,.571),DARK,6,True)
            tuft(m,rng,add(p,(.014,.248,.493)),.531,7)
        fern(m,(x+.59,.163,z+1.991),.862,1.352*i,True)
    return m


def parts():
    wood,leaves = crown()
    return {**pampa_flood.parts(),"BlueWaterlily":blue(),"ThornBank":moraine(),
            "FloweringRock":wood,"FloweringLeaves":leaves,"RishyaTor":lookout()}
