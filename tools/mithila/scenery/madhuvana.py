"""Mahua flowers, a bee garden and the keeper's walk in Madhuvana.

The dropped comb is a separate small kit. Dadhimukha can bring it to
Sugriva without carrying any of the orchard geometry into that district.
"""
from math import cos, pi, sin, sqrt, tau
from random import Random

from contact import contact, trunk
from mesh import Part, add, mul, tint
from palace_garden import limb, smooth, spray
from rivers import binding, creel, tuft
from streambed import spray as foliage


def nectar():
    """Interlocking wax walls, filled cells and the torn edges of the comb.

    Both faces need a finished rim. One faces the camera while hanging,
    the other faces up when a section has fallen against the leaves.
    """
    m = Part()
    rng = Random(2413)
    # Integer keys let adjacent cells share corners including their depth.
    # One face at each exposed edge, no walls inside the solid mass.
    corners = [(2,0),(1,1),(-1,1),(-2,0),(-1,-1),(1,-1)]
    cells = []
    for i in range(-4,5):
        for j in range(-3,4):
            v = j*2+i%2
            radius = (i/4.314)**2+(v/5.17)**2
            if radius > .957+.209*sin(3.67*i-1.27*j):
                continue
            cells.append((3*i, v))
    wax = ('ffd07a',0)
    broken = ('e8a74b',0)
    def plane(k):
        return k[0]*.01281,k[1]*.01281*sqrt(3.)
    def point(key,side):
        x,y = plane(key)
        z = .0392-.0145*((x/.181)**2+(y/.127)**2)
        return x,y,side*(z+.00263*sin(x*62.+side*1.264)*cos(y*81.))
    for u,v in cells:
        keys = [(u+du,v+dv) for du,dv in corners]
        x,y = plane((u,v))
        for side in (-1,1):
            fill = rng.random()
            sealed = fill < .154
            level = .0023 if sealed else -.0124+.0098*fill
            paint = ('ffe99a',0) if sealed else tint(('ff9418',4),.711+.412*fill)
            rim = [point(k,side) for k in keys]
            centre = add(point((u,v),side),(0.,0.,level))
            inner = [(x+.746*(a-x),y+.746*(b-y),z+side*level) for a,b,z in rim]
            for i in range(6):
                j = (i+1)%6
                m.face(wax,[rim[i],rim[j],inner[j],inner[i]],reverse=side<0,
                       shade=(.946,1.037,.734+.229*fill,.804+.174*fill))
                m.face(paint,[inner[i],inner[j],centre],reverse=side<0,shade=(.832,.939,1.111))
        for i,(a,b) in enumerate(keys):
            c,d = keys[(i+1)%6]
            if (a+c-u,b+d-v) in cells:
                continue
            mid = [(a,b),(c,d)]
            left,right = [point(k,-1) for k in mid]
            top,end = [point(k,1) for k in mid]
            m.face(broken,[left,right,end,top],shade=(.78,1.,.953,.825))
    return {"ForestComb":m}

BARK = ("805537",2)
FORK = ("96603d",2)


def brush(leaves, rng, point, reach, height, *, count=10):
    """Feathered edges on each fan and a few warm inflorescences."""
    base = rng.uniform(0.,tau)
    for i in range(count):
        a = base + i*tau/count
        bloom = (1,2,0,4,2,5,3,0,1,3,6)[i%11]
        spray(leaves,point,a,rng.uniform(-.821,1.142)*height,
              reach*rng.uniform(.753,1.291),reach*rng.uniform(.489,.794),
              bloom,rng.uniform(.714,1.076))


def mahua(elder):
    """The two great spreading trees over the orchard each carry one comb.

    The sockets at (12.971,5.208,0) line up with both moving branches.
    Smaller companion trees form a hollow around the runnable lane.
    """
    wood,crown,shade = Part(),Part(),Part()
    rng = Random(6128 if elder else 6102)
    if elder:
        path = [
            (.0,-.321,.0,1.292),(.0,.32,.0,1.061),(.266,1.313,.141,.827),
            (.064,2.651,.332,.817),(.463,4.319,.229,.808),
            (.021,5.678,.467,.697),(.443,7.246,.682,.493),
            (.897,9.412,.361,.273),(.694,10.481,.481,.153),(.837,11.806,.447,.065)]
    else:
        path = [
            (.0,-.213,.0,.607),(.0,.214,.0,.549),(.146,1.281,-.044,.422),
            (.036,2.382,.117,.327),(.216,3.72,.312,.249),
            (.017,4.962,.143,.181),(-.307,5.511,.249,.093),(-.241,5.78,.172,.031)]
    limb(wood,smooth(path,3),BARK,24 if elder else 14,ridges=.178)
    trunk(shade,path[1][:3],path[5][:3],1.24 if elder else .632,.47)
    foot = 3.142 if elder else 1.644
    contact(shade,(.0,.0,.0),(foot,foot*.936),.782,solid=.294)
    for j in range(12 if elder else 7):
        a = 2.392*j
        def bend(h,k,r):
            x,y,z,w = path[3]
            b = a+.143*sin(6.21*k+.371*j)
            d = distance*k
            return x*h+d*cos(b),y*h-.148*k*k,z*h+d*sin(b),r*w
        distance = foot*rng.uniform(.563,.816)
        roots = [bend(*row) for row in [(1.,.0,.197),(.541,.244,.212),
                                          (.182,.417,.331),(.084,.744,.224),(.0,1.,.043)]]
        limb(wood,smooth(roots,2),tint(BARK,rng.uniform(.932,1.277)),8,
             ridges=.176,flatten=True,phase=a)
        contact(shade,roots[2][:3],(.689,.845),.294,a)
    brush(crown,rng,path[-1][:3],2.421 if elder else 1.443,1.514)
    for j in range(13 if elder else 8):
        a = 2.393*j+1.341
        origin = path[(4+j//3) if elder else (3+j//3)]
        reach = rng.uniform(2.4,5.1) if elder else rng.uniform(1.36,2.284)
        rise = rng.uniform(2.367,4.278) if elder else rng.uniform(1.124,2.283)
        def q(t,h,turn,w):
            x,y,z,r = origin
            return x+reach*t*cos(a+turn),y+rise*h,z+reach*t*sin(a+turn),r*w
        knots = [q(.0,.0,.0,.571),q(.243,.338,-.018,.413),q(.614,.51,.149,.262),
                 q(.811,.922,-.043,.156),q(1.,1.,.023,.057)]
        limb(wood,smooth(knots,2),FORK,7 if elder else 5,phase=a)
        for k in range(2 if elder else 1):
            side = 1.-2*k
            tip = q(.947,.873,.471*side,.035)
            limb(wood,[(*knots[2][:3],origin[3]*.154),q(.79,.711,.347*side,.078),tip],BARK,5)
            brush(crown,rng,tip[:3],.363*reach+.617,1.49,count=7)
        brush(crown,rng,knots[-1][:3],.443*reach+.51,1.366)
        contact(shade,knots[3][:3],(.948*reach,.551*reach),.193,-a)
    if elder:
        arm = [(.17,3.873,.19,.624),(1.721,4.816,.294,.566),
               (3.251,5.749,-.427,.453),(4.617,5.861,-.613,.364),
               (6.201,6.012,-.586,.327),(8.421,5.449,.483,.263),
               (10.521,5.642,.676,.161),(12.971,5.208,.0,.088),
               (14.246,5.774,-.342,.034)]
        limb(wood,smooth(arm,3),FORK,13,ridges=.123)
        for j in range(1,len(arm)):
            trunk(shade,arm[j-1][:3],arm[j][:3],.627,.141)
        for i in range(2,9):
            x,y,z,r = arm[i]
            for sign in [-1,1]:
                if i>=7 and sign==1:
                    continue
                head = (x+.491,y+rng.uniform(.79,2.638),z+sign*rng.uniform(1.358,3.14))
                side = ((head[0]+x)*.5,y+.713,(z+head[2])*.5)
                limb(wood,smooth([(x,y,z,.613*r),(*side,.373*r),(*head,.083*r)],2),BARK,7)
                brush(crown,rng,head,1.978 if i<6 else 1.398,1.442)
                contact(shade,head,(2.641,1.743),.239,i)
        brush(crown,rng,arm[-1][:3],1.131,.812)
    else:
        # A folded honey curtain grows from the lowest branch.
        axis = [(.063,2.441,.143,.197),(.572,2.686,.527,.159),
                (1.162,2.941,.663,.094),(1.537,3.241,.781,.039)]
        limb(wood,smooth(axis,3),BARK,9)
        brush(crown,rng,axis[-1][:3],.761,.986)
        for i in range(3):
            x = .791+.121*i
            y = 2.766+.06*i
            z = .524+.084*i
            h = .413+.206*sin(i*1.679)
            for j in range(7):
                def rib(t,along):
                    a = t*pi
                    return x+.371*cos(a),y-h*along*sin(a)+.141*cos(a),z+.141*cos(a)
                outer = [rib(j/7,1.),rib((j+1)/7,1.)]
                top = (x,y+.031,z)
                wood.face(('ce7217',0),[top,*outer],shade=(.78,1.,1.08))
                p,q = [rib(k/7,.845) for k in (j,j+1)]
                wood.face(('c48a37',0),[p,q,add(outer[1],(.0,.0,.024)),add(outer[0],(.0,.0,.024))])
                wood.face(('af712c',0),[outer[0],outer[1],add(outer[1],(.0,.0,.027)),add(outer[0],(.0,.0,.027))])
    name = "OrchardArm" if elder else "Mahua"
    return {name+"Wood":wood,name+"Crown":crown,name+"Shade":shade}


TEAK = ("995132",3)
SAFFRON = ("f69230",6)
CHALK = ("f9d48d",0)
COPPER = ("d78945",4)
LEAF = ("88a749",8)
SILK = ("b32d17",6)


def earthenware(m,x,z,size):
    with m.place((x,-.033,z),scale=size):
        m.profile(('a95935',0),0.,0.,[(.0,.169),(.16,.302),(.48,.359),(.622,.271),
                  (.737,.144),(.793,.173),(.843,.192),(.842,.152),(.757,.114),(.556,.14)],14)
        m.profile(('4a210e',0),0.,0.,[(.572,.138),(.583,.139)],12,caps=True)
        for h,r,tone in [(.463,.361,CHALK),(.519,.341,SILK),(.821,.193,CHALK)]:
            m.profile(tone,0.,0.,[(h-.016,r),(h+.008,r+.008),(h+.026,r)],14)


def keeper():
    """Harvest gate seen at the end of the swarm run. The wild honey is
    brought here in creels before being decanted into the terracotta jars.
    """
    m,shade = Part(),Part()
    rng = Random(7136)
    for sign in (-1.,1.):
        x = sign*2.217
        contact(shade,(x,.0,.0),(1.241,1.118),.74,solid=.221)
        m.profile(TEAK,x,.0,[(-.12,.224),(.581,.19),(2.314,.177),
                  (2.611,.197),(2.98,.181),(3.411,.211)],10,caps=True,repeat=3)
        m.profile(('a07e57',14),x,.0,[(-.197,.473),(.194,.481),(.241,.406),(.426,.339)],8,caps=True)
        for h,r in [(.587,.201),(2.44,.198),(3.19,.22)]:
            m.profile(SILK,x,.0,[(h-.078,r),(h+.094,r)],12)
            for y in (h-.074,h+.076):
                m.profile(CHALK,x,.0,[(y-.016,r*1.041),(y+.013,r*1.036)],12)
        m.branch(TEAK,(x,2.141,.0),(x*.648,3.136,.0),.09,.102,7)
        m.branch(COPPER,(x,3.41,.0),(x,3.749,.0),.163,.019,9,caps=True)
        m.branch(TEAK,(x,1.437,.0),(x+sign*3.7,1.12,-.427),.079,.06,6)
        for j in range(13):
            t = (j+1)/13
            p = (x+sign*3.7*t,-.093,-.427*t)
            h = 1.622-.313*t+.064*cos(j*1.73)
            m.branch(tint(TEAK,rng.uniform(.81,1.324)),p,add(p,(.047*sin(j),h,.0)),.081,.066,6,caps=True)
            if j%4==0:
                binding(m,p[0],p[2],h-.19,.115,2)
        for j in range(3):
            m.branch(('deae61',3),(x,.362+.296*j,.094),(x+sign*3.7,.317+.281*j,-.349),.056,.047)
        for j in range(5):
            xpos = x+sign*(j*.753+.416)
            tuft(m,rng,(xpos,.0,.374),.631+.281*cos(j),8)
            contact(shade,(xpos,.0,.433),(.614,.872),.525)
    for h,r,reach in [(2.927,.082,2.674),(3.137,.143,2.887),(3.341,.061,2.791)]:
        m.branch(TEAK,(-reach,h,.0),(reach,h,.0),r,r,10,caps=True)
    # Raised lotus around a seven-cell honey seal. The recessed centre
    # picks up the same colours as the comb in Dadhimukha's hands.
    for z,r,dye in [(-.182,.697,TEAK),(.117,.601,COPPER),(.143,.55,SILK),(.18,.37,TEAK)]:
        m.branch(dye,(.0,3.537,z-.093),(.0,3.537,z),r,r*.976,18,caps=True)
    for i in range(18):
        a = i*tau/18
        def bud(turn,r,z):
            return r*sin(a+turn),3.537+r*cos(a+turn),z
        base = bud(0.,.358,.173)
        tip = bud(0.,.591,.129)
        seam = bud(.0,.491,.232)
        m.face(COPPER,[base,bud(.137,.469,.166),tip,seam],shade=(.641,1.,.772,1.241))
        m.face(CHALK,[base,seam,tip,bud(-.141,.476,.184)],shade=(.623,1.074,.819,.713))
    for x,y in [(.0,.0)]+[(.187*sin(i*tau/6),.187*cos(i*tau/6)) for i in range(6)]:
        m.branch(CHALK,(x,3.537+y,.181),(x,3.537+y,.247),.111,.103,6,caps=True)
        m.branch(COPPER,(x,3.537+y,.247),(x,3.537+y,.259),.077,.069,6,caps=True)
    for j in range(41):
        t = j/40
        x = 4.434*t-2.217
        y = 3.139-.483*abs(sin(2.*pi*t))
        r = .069+.054*(j%10==5)
        dy = .034*cos(2*pi*t)*(1. if j<20 else -1.)
        m.branch(SAFFRON if j%5 else CHALK,(x-.068,y+dy,.2),(x+.07,y-dy,.2),r,r*.96,7,caps=True)
        offset = .121*sin(2.17*j)
        p = (x,y-.046,.194)
        mid = add(p,(offset*.41,-.173,.08))
        tip = add(p,(offset,-.33-.116*cos(j*2.61),.051))
        m.face(LEAF,[p,add(mid,(-.048,.0,-.058)),tip,mid],shade=(.695,.98,.814,1.13))
        m.face(LEAF,[p,mid,tip,add(mid,(.051,.0,-.053))],shade=(.617,.974,.76,.83))
    creel(m,(2.691,-.011,.862),1.174)
    for row in [(-2.616,1.057,.898),(3.418,.763,.746),(-3.323,.837,1.187)]:
        earthenware(m,*row)
        contact(shade,(row[0],.0,row[1]),(.862,.671),.627)
    return {"HoneyGate":m,"HoneyGateShade":shade}


def leaf(m,root,angle,size,paint,reach=.0,*,folded=True):
    with m.place(root,angle,size):
        # Arched midrib and pair of narrowing laminae, with a lifted tip.
        left = right = centre = (.0,.0,.0)
        sections = [(.141,.09),(.325,.172),(.591,.209),(.847,.11),(.991,.017)] if folded else [(.436,.224),(.914,.033)]
        for j,(t,width) in enumerate(sections):
            x = .189*t*t
            h = .187*sin(t*pi)+.038*t+reach*t
            p = (x,h,t)
            a,b = (x-width,h-.397*width,t+.026),(x+width,h-.574*width,t-.011)
            c = .737+.221*t
            if j==0:
                m.face(paint,[centre,a,p],shade=(.417,c,1.126))
                m.face(paint,[centre,p,b],shade=(.51,.811,c*.871))
            else:
                m.face(paint,[left,a,p,centre],shade=(c,.891*c,1.083,1.171))
                m.face(paint,[centre,p,b,right],shade=(.957,.847,.739*c,.871*c))
            left,right,centre = a,b,p


def twig():
    """A flexible fruiting whip. Its bent upper part ends at a tear on
    the bark. A separate straight link can follow the moving lower end.
    """
    m = Part()
    stem = [(.0,.0,.0,.061),(.114,-.37,.027,.047),(-.081,-.64,.164,.032),(.0,-1.,.0,.019)]
    limb(m,smooth(stem,3),FORK,8)
    for j in range(7):
        a = 2.417*j
        p = stem[1+j%2][:3]
        q = add(p,(.271*sin(a),-.104+.268*cos(j*1.83),.217*cos(a)))
        m.branch(FORK,p,q,.023,.009,5)
        for k in range(3):
            leaf(m,q,a+1.724*k,.311-.027*k,tint(("92ad48",0),.881+.172*cos(k+j)),.434*k-.713)
    m.branch(('d79237',0),(.0,-.807,.0),(.0,-1.,.0),.037,.029,8,caps=True)
    return m


def spill(fresh):
    """Fallen comb bed. A living twig with a warm honey stain, or a
    curled dry leaf carpet on the two branches harvested long ago.
    """
    m,shade = Part(),Part()
    rng = Random(1834 if fresh else 1715)
    bark = ('925732',3) if fresh else ('655141',3)
    colour = ('a3b53a',0) if fresh else ('c49357',0)
    a = (-.38,.053,-.436)
    b = (-.173,.068,.013)
    c = (.117,.047,.164)
    d = (.288,.06,.571)
    for lower,upper,r in [(a,b,.056),(b,c,.041),(c,d,.032)]:
        m.branch(bark,lower,upper,r,r*.797,7,caps=True)
    for i in range(7):
        angle = i*2.425
        root = (b,c,d)[i%3]
        tip = (sin(angle)*.385,.041,cos(angle)*.427)
        m.branch(bark,root,tip,.019,.011,5)
        for j in range(3):
            leaf(m,tip,angle+j*1.483,.287-.016*j,tint(colour,rng.uniform(.72,1.131)),.174*cos(i*j))
    for i in range(47):
        angle = i*2.393
        d = rng.uniform(.262,1.133)
        p = (sin(angle)*d,.015+.009*sin(angle),cos(angle)*d*.783)
        leaf(m,p,angle*2.16,rng.uniform(.097,.221),tint(colour,rng.uniform(.474,1.132)),folded=False)
    if fresh:
        for i in range(6):
            a = 1.321*i
            x,z = (.16+.067*i)*cos(a),(.21+.072*i)*sin(a)
            r = .087-.014*i
            m.profile(('f2921e',4),x,z,[(.001,r),(.011,r*.826),(.016,r*.322)],7,caps=True)
    contact(shade,(.0,.0,.0),(.986,.767),.466,solid=.332)
    contact(shade,(.0,.0,.0),(.533,.431),.478,solid=.214)
    name = "FreshCombBed" if fresh else "SpentCombBed"
    return {name:m,name+"Shade":shade}


def flowerbed():
    """Low broad-leaved islands scattered between larger mahua trunks."""
    m,leaves,shade = Part(),Part(),Part()
    rng = Random(19901)
    for j in range(8):
        a = j*2.419
        p = (1.121*sin(a),-.027,.607*cos(a))
        contact(shade,p,(.861,.714),rng.uniform(.19,.428),a)
        for k in range(8):
            angle = a+k*2.329
            h = rng.uniform(.317,.646)*(.931+.216*cos(j*1.786))
            foliage(leaves,p,angle,rng.uniform(.376,.92),.357,h,rng.choice([3,14,15,1,14,2]),.565)
        if j%3!=2:
            origin = add(p,(.131,.0,.183))
            tuft(m,rng,origin,.481,5)
            for k in range(4):
                foliage(leaves,origin,k*2.531,.314,.211,.651-.084*k,[9,11,10,4,12,11,9,5][j],.886)
        if j in (1,4):
            top = add(p,(-.139,.693+.147*cos(j),.0))
            m.branch(('67883a',8),p,top,.012,.008,5)
            for k in range(8):
                angle = k*2.36
                start = add(top,(.0,-.026*k,.0))
                end = add(start,(.074*cos(angle),.034,.076*sin(angle)))
                m.branch(('ffb446',8) if j%2 else ('ffeb9c',8),start,end,.012,.029,4,caps=True)
    contact(shade,(.0,.0,.0),(2.436,1.72),.361,solid=.218)
    return {"BloomRoot":m,"BloomSpray":leaves,"BloomShade":shade}


def spillway():
    """Arching flowering grasses and litter lead towards the keeper.
    Along local -Z all grass sits outside both running lanes and combs.
    """
    m = Part()
    rng = Random(40410)
    for sign in (-1.,1.):
        for i in range(273):
            x = rng.uniform(.473,4.846)*sign
            z = rng.uniform(-20.318,2.806)
            if z+2*x>10.21:
                continue
            width = rng.uniform(.039,.241)
            paint = rng.choice(["fdb549","99552a","aca146","d78325","f8cb73"])
            leaf(m,(x,rng.uniform(.002,.013),z),rng.uniform(.0,tau),width,(paint,0),folded=False)
    return {"HoneyLane":m}


def parts():
    return {**mahua(True),**mahua(False),**keeper(),**flowerbed(),**spillway(),**spill(True),**spill(False),
            "CombTwig":twig()}
