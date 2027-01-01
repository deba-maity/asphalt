"""What the west road witnesses actually saw.

Close study distance is about two metres. The knot encloses a thorn
branch, the repaired felloe carries a split clamp, and the leaking oil
leaves a separate trail from the spilled grain. The four frames are
local to the signs, not the gate, to keep the close-up cameras intact.
"""
from math import atan2, ceil, cos, hypot, pi, sin, sqrt, tan, tau
from random import Random

from contact import contact, trunk
from fortress import BRONZE, CORD, GOLD, IRON, PLATE, WOOD, cloth, curl
from mesh import Part, add, cross, mul, sub, tint, unit
from sally import CLAY, GRANITE, STRAW, TIMBER
from suvela import chipped

SCARLET = ('cb2124',12)
MULBERRY = ('a31127',12)
IVORY = ('f5ce77',12)
DUST = ('bd875a',14)
ASH = ('656159',14)
CHAR = ('342922',3)
BARK = ('89513a',3)
BARE = ('c39c6d',3)
COPPER = ('b86e31',4)
LEAVES = [('5f632e',8),('889248',8),('53552c',8),('a78337',8)]


def thorn():
    m=Part()
    rng=Random(12763)
    # A twisted sapling rooted beside the road. Only this one side
    # bough reaches across the cart track at the player's eye line.
    root=(-.794,-.061,-.687)
    fork=(-.713,.929,-.528)
    main=[root,(-.671,.251,-.624),(-.765,.58,-.543),fork,
          (-.871,1.387,-.514),(-.732,1.649,-.679),(-.79,2.048,-.67),
          (-.651,2.334,-.714),(-.826,2.604,-.54)]
    curl(m,WOOD,main,.149,.016,11)
    for j in range(7):
        a=j*tau/7
        outer=add(root,(.417*sin(a),.0,.511*cos(a)))
        p=add(main[1],(.091*sin(a),-.082,.089*cos(a)))
        curl(m,BARK,[p,add(root,(.186*sin(a),.126,.136*cos(a))),outer],.066,.014,7)
    for j in range(6):
        p=add(main[1],(.116*cos(j),.0,.113*sin(j)))
        q=add(main[2],(.114*cos(j+.166),.0,.116*sin(j+.166)))
        r=add(main[3],(.09*cos(j+.323),.0,.094*sin(j+.323)))
        curl(m,BARK if j%2 else CHAR,[p,q,r],.013,.01,5)
    # Preserve the large broken end and exposed splinters in the close lens.
    bough=[fork,(-.496,.978,-.489),(-.204,1.041,-.442),
           (.196,1.089,-.386),(.534,1.211,-.328),(.946,1.277,-.363),
           (1.196,1.372,-.324)]
    curl(m,BARK,bough,.066,.034,10)
    for j in range(6):
        p=add(bough[-1],(-.029,.021*cos(j),.022*sin(j)))
        q=add(p,(.084+rng.random()*.081,.012+.022*cos(j),.023*sin(j)))
        m.branch(BARE,p,q,.015,.003,5)
    for j in range(18):
        i=j//3
        a,b=bough[i:i+2]
        p=add(a,mul(sub(b,a),(.33+j%3)/3))
        if -.515<p[0]<-.137:continue
        d=1 if j%3 else -1
        q=add(p,(.047,.092*d,-.061*sin(j*1.433)))
        r=add(q,(.027,.062*d,.022))
        m.branch(CHAR,p,q,.019,.014,7)
        m.branch(BARE,q,r,.015,.002,6)
    for n,i in enumerate((3,4,4,5,6,6,7,8)):
        # Let the secondary bough recede behind the knot's inspection
        # lens. Its front twig must never cover the crossing of the silk.
        a=-2.199 if n==0 else n*2.36+.741
        start=main[i]
        p=add(start,(.373*sin(a),.083+.077*sin(n),.326*cos(a)))
        q=add(p,(.314*sin(a+.119),.19,.217*cos(a+.293)))
        r=add(q,(.283*sin(a),.262,.213*cos(a+.817)))
        if n==0:r=add(q,(-.074,.421,-.116))
        curl(m,BARK,[start,p,q,r],.044,.009,7)
        for j in range(4):
            left,right=(p,q) if j<2 else (q,r)
            stem=add(left,mul(sub(right,left),.134+.516*(j%2)))
            tip=add(stem,(.21*cos(1.87*n+j),.178+rng.random()*.191,.213*sin(1.97*n+j)))
            m.branch(BARK,stem,tip,.017,.006,6)
            for k in range(5):
                h=(k+.53)/5
                t=add(stem,mul(sub(tip,stem),h))
                leaf(m,rng,t,rng.uniform(.073,.181),k*2.412+j)
    return m


def leaf(m,rng,p,size,yaw):
    with m.place(p,yaw,size):
        tip=(.083,rng.uniform(-.39,.26),1.)
        vein=(.0,.146,.43)
        left=(-.246,.139,.358)
        right=(.244,.147,.374)
        dye=rng.choice(LEAVES)
        m.face(dye,[(0,0,0),left,tip,vein],shade=(.81,.968,.821,.987))
        m.face(dye,[(0,0,0),vein,tip,right],shade=(.62,.918,.801,1.))


def knot():
    m=Part()
    # Three overlapping turns and a tightened reef in front of them.
    def wrap(u,v):
        x=-.352+.112*(u-.5)+.105*(v-.5)
        a=tau*(.021+2.288*v)
        r=.089+.012*v+.007*sin(3.74*pi*u)
        return x,1.011+.211*(x+.35)+r*cos(a),-.467+.16*(x+.35)+r*sin(a)
    cloth(m,SCARLET,6,41,wrap)
    for s in (.022,.908):
        def trim(u,v):
            x,y,z=wrap(s+.063*u,v)
            return x,1.011+(y-1.011)*1.031,-.467+(z+.467)*1.031
        cloth(m,IVORY,1,38,trim)
    for i in range(2):
        def reef(u,v):
            a=tau*v
            r=.052+.031*sin(pi*u)
            return (-.333+r*sin(a)+.069*(u-.5),
                    1.029+(.122-.042*i)*(u-.5)-.037*sin(a),
                    -.373+r*cos(a)+.043*i)
        cloth(m,MULBERRY if i==0 else SCARLET,5,16,reef)
    # The wide end falls across the nearest branch, then hangs freely.
    for j in range(2):
        def trail(u,v):
            e=u-.5
            if j:
                x=-.308+.854*v+.063*sin(2.*pi*v)+.152*e
                y=1.024-.611*v-.237*v**5+.091*e+.063*sin(pi*v)+.024*sin(5.*pi*u)*v**6
                z=-.327+.174*v+.059*sin(9.41*v)+.031*cos(4.*pi*u+.781*v)
            else:
                x=-.341-.144*v+.156*e+.061*sin(7.*v)
                y=.979-.446*v+.023*cos(u*pi*4.)*v**5
                z=-.344+.033*sin(9.*v)+.056*v+.022*sin(3.51*pi*u)
            return x,y,z
        cloth(m,SCARLET if j else MULBERRY,13,23,trail)
        for a in (.046,.877):
            def selvage(u,v):
                return add(trail(a+.053*u,v),(.0,.002,.005))
            cloth(m,IVORY,2,23,selvage)
        for k in range(13):
            p=trail((k+.4)/13.,.994)
            end=add(p,(.01*sin(k),-.026-.023*cos(4.21*k),.011))
            m.branch(CORD if k%3==0 else MULBERRY,p,end,.003,.0014,4)
    return m


def thorn_shade():
    m=Part()
    contact(m,(-.719,.0,-.622),(.511,.462),.684,solid=.263)
    trunk(m,(-.794,.0,-.687),(-.804,2.417,-.711),.113,.486)
    trunk(m,(-.713,.934,-.528),(1.196,1.372,-.324),.067,.397)
    contact(m,(-.684,1.91,-.781),(1.136,.873),.219,solid=.531)
    return m


def wheel():
    m=Part()
    # The wheel lies on an angle. Its upper quarter was repaired with
    # two hammered bands and a pair of protruding iron bolts.
    center=(-.954,.346,-.391)
    axis=unit((.432,.887,.107))
    left=unit(cross(axis,(.0,.0,1.)))
    down=cross(left,axis)
    def point(t,r,h=.0):
        return add(add(add(center,mul(axis,h)),mul(left,r*sin(t))),mul(down,r*cos(t)))
    n=32
    for j in range(n):
        a,b=tau*j/n,tau*(j+1)/n
        m.branch(TIMBER,point(a,.604),point(b,.604),.071,.072,9)
        m.branch(IRON,point(a,.671),point(b,.671),.022,.021,6)
        m.branch(COPPER,point(a,.599,.061),point(b,.599,.061),.019,.019,6)
        if j%3==1:
            m.branch(GOLD,point(a,.609,.059),point(a,.609,.104),.022,.019,6,caps=True)
        if j in (27,28,29,30):
            m.branch(BRONZE,point(a,.593,.031),point(b,.593,.031),.091,.088,8)
            m.branch(GOLD,point(a,.576,.121),point(b,.576,.121),.011,.011,5)
            m.branch(GOLD,point(a,.616,.121),point(b,.616,.121),.011,.011,5)
            m.branch(IRON,point(a,.594,.102),point(a,.594,.141),.023,.021,6,caps=True)
    for j in range(12):
        a=tau*j/12
        m.branch(BARK,point(a,.107),point(a,.586),.048,.027,9)
        m.branch(COPPER,point(a,.182),point(a,.217),.051,.052,7)
        m.branch(IRON,point(a,.493),point(a,.54),.043,.048,7)
    for dye,x,y,r0,r1 in [(TIMBER,-.119,.161,.124,.143),(IRON,.069,.113,.157,.161),
                          (BRONZE,.149,.196,.17,.153),(PLATE,.181,.256,.13,.074),(GOLD,.237,.271,.073,.059)]:
        m.branch(dye,point(.0,.0,x),point(.0,.0,y),r0,r1,13,caps=True)
    # Bent shanks, one still pinning a dark shard of wood.
    m.branch(CHAR,(-.188,.027,.521),(.196,.037,.794),.049,.024,8,caps=True)
    for j in range(7):
        a=j*2.417
        p=(.326*cos(a),.021,.757+.237*sin(1.839*j))
        q=add(p,(.097*sin(a),.021,.084*cos(a)))
        r=add(q,(.031*sin(a),.117 if j%3==0 else -.023,.074*cos(a)))
        m.branch(IRON,p,q,.012,.019,7,caps=True)
        m.branch(IRON,q,r,.019,.021,7)
        m.branch(COPPER,r,add(r,(.001,.026,.004)),.039,.033,6,caps=True)
    return m


def wheel_shade():
    m=Part()
    contact(m,(-.82,.0,-.344),(.84,.714),.68,solid=.281)
    contact(m,(-.954,.346,-.391),(.74,.749),.481,solid=.741)
    contact(m,(.076,.0,.742),(.623,.517),.411,solid=.251)
    return m


def basket():
    """A flared cane basket resting on its lip, tipped toward the grain."""
    m=Part()
    rng=Random(647)
    hub=(-.108,.258,-.262)
    axis=unit((-.887,.203,.416))
    rim=unit(cross(axis,(.0,1.,.0)))
    across=cross(rim,axis)
    def point(a,h,mult=.0):
        r=.203+.117*h+.016*sin(pi*h)+mult
        return add(add(add(hub,mul(axis,.47*h)),mul(across,r*sin(a))),mul(rim,r*cos(a)))
    m.branch(TIMBER,hub,add(hub,mul(axis,.032)),.214,.217,24,caps=True)
    for i in range(24):
        a=i*tau/24
        m.branch(TIMBER,point(a,.0),point(a,1.),.016,.013,6,caps=True)
    for i in range(13):
        h=i/13.
        for k in range(48):
            a,b=k*tau/48,(k+1)*tau/48
            offset=.013*sin((k+1)*pi*.5+pi*i)
            delta=.013*sin((k+2)*pi*.5+pi*i)
            points=[point(a,h,offset),point(b,h,delta),point(b,h+.079,delta),point(a,h+.079,offset)]
            m.face(tint(STRAW,.89+.127*cos(1.832*i)),points,shade=(.677,.769,.981,.953))
    for h,r,dye in [(1.,.026,BARK),(.141,.017,WOOD),(.927,.011,CORD)]:
        for i in range(24):m.branch(dye,point(i*tau/24,h),point((i+1)*tau/24,h),r,r,6)
    # The opening is dark, with grain still caught at the lower side.
    m.branch(CHAR,point(.0,.286,-.254),point(.0,.309,-.254),.241,.239,24,caps=True)
    for j in range(179):
        a=j*2.4
        r=rng.random()**.66
        x=-.839+.446*r*sin(a)
        z=.172+.311*r*cos(a)
        p=(x,.007+.061*(1.-r)**2+.004*rng.random(),z)
        colour=tint(IVORY,.817+rng.random()*.167)
        b=add(p,(.013*sin(a*1.654),.001,.013*cos(a*1.654)))
        m.branch(colour,sub(p,sub(b,p)),b,.008,.006,4,caps=True)
    # Wood ash with scattered char. Keep the oil and grain visually
    # separate, even when the lens looks towards the basket from above.
    for i in range(34):
        a=tau*.618*i
        r=rng.random()**.834
        p=(.231*r*sin(a),.003+.041*(1.-r),.311+.187*r*cos(a))
        chipped(m,rng,p,.071,.041,.059,tint(ASH,.691+.66*rng.random()))
    for j in range(7):
        a=j*2.34
        p=(.134*sin(a),.062,.317+.087*cos(a))
        q=add(p,(.116*sin(a*.713),-.039,.151*cos(a*.713)))
        m.branch(CHAR,p,q,.027,.021,6,caps=True)
        m.branch(ASH,p,add(p,mul(sub(q,p),.189)),.029,.029,6,caps=True)
    # An overturned ceramic oil flask and a rolled copper lip.
    axis=unit((.787,-.043,-.536))
    base=(.177,.131,-.281)
    for dye,radii in [(CLAY,[(.0,.091),(.1,.14),(.213,.131),(.259,.049),(.31,.04)]),
                      (PLATE,[(.301,.048),(.327,.063),(.343,.061)]),(GOLD,[(.138,.141),(.164,.14)])]:
        for (h,r),(k,s) in zip(radii,radii[1:]):
            m.branch(dye,add(base,mul(axis,h)),add(base,mul(axis,k)),r,s,13,caps=h==.0)
    m.branch(CHAR,add(base,mul(axis,.332)),add(base,mul(axis,.341)),.051,.052,12,caps=True)
    return m


def offering_shade():
    m=Part()
    contact(m,(-.371,.0,-.163),(.636,.497),.714,.381,solid=.491)
    contact(m,(-.786,.0,.214),(.491,.377),.481,.23,solid=.427)
    contact(m,(.0,.0,.321),(.341,.263),.646,solid=.566)
    contact(m,(.251,.0,-.313),(.314,.217),.544,solid=.341)
    return m


def waystone():
    m=Part()
    rng=Random(921)
    chipped(m,rng,(.0,-.019,.0),.419,.427,.33,GRANITE)
    for j in range(10):
        a=tau*j/10
        r=rng.uniform(.046,.121)
        chipped(m,rng,(.418*sin(a),-.013,.361*cos(a)),r,r*.71,r*.831,DUST if j%2 else ASH)
    for j in range(23):
        p=(rng.uniform(-.514,.416),-.071,-.241+rng.uniform(-.157,.171))
        tip=add(p,(.14*sin(j),rng.uniform(.153,.52),.133*cos(j*3.71)))
        m.branch(STRAW,p,tip,.009,.004,4)
        leaf(m,rng,add(p,mul(sub(tip,p),.821)),rng.uniform(.127,.277),j*1.493)
    return m


def shoe(m,p,yaw,scale,other,heel):
    """A depressed heel and tread, with the arch lightly marked."""
    with m.place(p,yaw,scale):
        for h,(z,length,width) in enumerate([(.119,.071,.073),(-.053,.136,.089)]):
            colour=(.319,.964 if h==0 and heel else .624,.0,1.)
            previous=[]
            for height,r,reach in [(.008,1.36,.0),(.023,.991,.73),(.013,.793,.92),(.01,.321,1.)]:
                row=[]
                for i in range(14):
                    a=tau*i/14
                    dx=sin(a)*(1.+.17*cos(a))-.123*(1. if other else -1.)*cos(a)
                    q=(width*dx*r,height,z+length*cos(a)*r)
                    row.append((q,(r*cos(a),float(h)),reach))
                if previous:
                    for i in range(14):
                        pts,uv,k=zip(previous[i-1],previous[i],row[i],row[i-1])
                        m.face(colour,pts,uv=uv,shade=k)
                previous=row
            for i in range(14):
                pts,uv,k=zip(row[i-1],row[i],((.0,.009,z),(.0,float(h)),1.))
                m.face(colour,pts,uv=uv)


def patrol():
    m=Part()
    for i in range(11):
        s=1. if i%2 else -1.
        z=(i-5)*.481
        shoe(m,(s*(.116+.01*sin(i*2.178)),.0,z),s*(.096+.046*cos(i)),.93+.107*sin(i*3.87),i%2,True)
    return m


def trails(turn):
    m=Part()
    for x in ([1.319] if turn else [-1.128,1.143]):
        for i in range(8):
            s=1. if i%2 else -1.
            z=(i-3.5)*(.562 if x<.0 else .434)
            shoe(m,(x+.111*s,.0,z),.133*s,1.174 if x<.0 else .963,i%2,x>.0)
    return m


def groove(m,p,q,radius,depth,count=16):
    # A shallow irregular trough with packed inner edges. Vertex colour
    # controls rim shading and opacity. The shader uses the world position
    # for dust, so texture grain never stretches on a longer track.
    dx,dz=q[0]-p[0],q[1]-p[1]
    length=sqrt(dx*dx+dz*dz)
    prev=[]
    for j in range(count+1):
        t=j/count
        x,z=p[0]+dx*t,p[1]+dz*t
        width=radius*(.971+.073*cos(2.32*j))
        row=[]
        k=.73+.244*sin(t*pi)
        if depth and j<count//3: k=max(.0,.121*j)
        for off,y in [(-1.,.004),(-.65,.026),(-.437,.032),(-.301,.011),(.0,.009),(.346,.013),(.493,.034),(.726,.019),(1.,.004)]:
            v=off*width+.009*sin(t*13.2)
            row.append(((x+dz*v/length,y+(.017 if depth else .0),z-dx*v/length),(off,t*length)))
        if prev:
            for a,b,c,d in zip(prev,prev[1:],row[1:],row):
                pts,uv=zip(a,b,c,d)
                m.face((.491 if depth else .166,.92,.0,k),pts,uv=uv)
        prev=row


def ruts():
    m=Part()
    for s in (-1,1):groove(m,(.638*s,-.5),(.638*s,.5),.184 if s<0 else .153,False,24)
    return m


def gouge():
    m=Part()
    groove(m,(.437,.584),(2.83,-1.284),.194,True,36)
    return m


def cart_road():
    """Circular fillets between the five field choices. Both wheels
    follow the same axle, including the switchbacks near the towers.
    A radius of 2.13 m keeps every bend within the game's capture area.
    """
    m=Part()
    goals=[(.0,-15.113),(-3.167,-11.82),(6.673,-4.13),(.148,2.752),
           (-7.971,9.26),(.737,15.199)]
    radius=2.13
    samples=[]
    def line(p,q):
        dx,dz=q[0]-p[0],q[1]-p[1]
        yaw=atan2(dx,dz)
        n=ceil(hypot(dx,dz)/.341)
        for i in range(n):samples.append((p[0]+dx*i/n,p[1]+dz*i/n,yaw))
        return yaw
    here=goals[0]
    for p,q,r in zip(goals,goals[1:],goals[2:]):
        a=atan2(q[0]-p[0],q[1]-p[1])
        b=atan2(r[0]-q[0],r[1]-q[1])
        sign=1. if b>a else -1.
        run=radius*tan(abs(b-a)*.5)
        before=q[0]-sin(a)*run,q[1]-cos(a)*run
        line(here,before)
        cx=before[0]+cos(a)*radius*sign
        cz=before[1]-sin(a)*radius*sign
        n=ceil(abs(b-a)*radius/.196)
        for i in range(n):
            t=a+(b-a)*i/n
            samples.append((cx-cos(t)*radius*sign,cz+sin(t)*radius*sign,t))
        here=q[0]+sin(b)*run,q[1]+cos(b)*run
    last=goals[-1]
    heading=line(here,last)
    samples.append((*last,heading))
    profile=[(-1.,.004),(-.621,.026),(-.427,.029),(-.281,.016),
             (.0,.009),(.334,.014),(.514,.028),(.731,.019),(1.,.004)]
    for side in (-1.,1.):
        prev=[]
        walk=.0
        for j,(x,z,a) in enumerate(samples):
            if j:walk+=hypot(x-samples[j-1][0],z-samples[j-1][1])
            # Slight drift of the entire axle and local erosion.
            delta=.638*side+.037*sin(1.796*walk)+.027*cos(4.313*walk)
            width=.165+.021*cos(6.613*walk+side)
            row=[]
            for k,(u,h) in enumerate(profile):
                d=delta+u*width
                l,lh=profile[max(0,k-1)]
                r,rh=profile[min(k+1,len(profile)-1)]
                normal=unit(((lh-rh)*cos(a),(r-l)*width,(rh-lh)*sin(a)))
                row.append(((x+d*cos(a),h,z-d*sin(a)),(u,walk),normal))
            if prev:
                for i in range(len(row)-1):
                    pts,uv,normals=zip(prev[i],prev[i+1],row[i+1],row[i])
                    m.face((.166,.92,.0,.94),pts,uv=uv,normals=normals)
            prev=row
    return m


def spill(m,p,scale,yaw):
    # Thin oil pools with a bright meniscus. Unlike mud, oil reflects
    # the sky in the grazing shot as Hanuman turns towards the wood.
    with m.place(p,yaw,scale):
        prev=[]
        n=13
        for t,y,alpha in ((1.,.017,.0),(.878,.029,.981),(.717,.021,1.),(.211,.021,1.)):
            row=[]
            for i in range(n):
                a=tau*i/n
                r=t*(.871+.083*sin(3.17*a)+.081*cos(4.*a))
                row.append(((.137*r*sin(a),y,.236*r*cos(a)),(t,.0),alpha))
            if prev:
                for j in range(n):
                    pts,uv,shade=zip(prev[j-1],prev[j],row[j],row[j-1])
                    m.face((.801,.917,.0,1.),pts,uv=uv,shade=shade)
            prev=row
        for j in range(n):
            pts,uv,shade=zip(row[j-1],row[j],((.0,.021,.0),(.0,.0),1.))
            m.face((.801,.917,.0,1.),pts,uv=uv)


def spout():
    m=Part()
    for j in range(9):
        p=(.473+j*.274+.063*sin(j*4.31),.006,-.427-j*.181-.107*sin(j*.71))
        spill(m,p,1.171-.091*j+.183*cos(j*1.47),-.817+.521*sin(1.979*j))
        spill(m,add(p,(.136,.0,.099+.084*sin(j))),.131+.145*abs(cos(j)),.114)
    return m


def drops():
    m=Part()
    spill(m,(.0,.002,.0),.916,-.099)
    spill(m,(.083,.009,.268),.28,.173)
    spill(m,(-.063,.007,.329),.183,-.213)
    spill(m,(.176,.006,-.084),.319,.344)
    return m


def runner_mark():
    m=Part()
    m.branch(TIMBER,(.0,-.016,.0),(.0,.797,.0),.069,.041,8,caps=True)
    for h in (.371,.631):
        m.profile(CORD,.0,.0,[(h,.069),(h+.071,.07)],8)
    m.profile(IRON,.0,.0,[(.776,.071),(.829,.073),(.921,.009)],8,caps=True)
    for j in range(3):
        m.branch(TIMBER,(.22*sin(2.09*j),-.031,.22*cos(2.09*j)),(.0,.276,.0),.033,.03,6)
    return m


def jar():
    m=Part()
    m.profile(CLAY,.0,.0,[(-.004,.112),(.071,.182),(.184,.189),(.277,.094),(.318,.081),(.343,.098)],18)
    m.profile(PLATE,.0,.0,[(.312,.092),(.331,.117),(.35,.111),(.354,.078)],16)
    m.profile(GOLD,.0,.0,[(.169,.196),(.187,.194)],16)
    m.profile(('64acae',15),.0,.0,[(.306,.073),(.333,.076)],16,caps=True)
    return m


def parts():
    return {"TraceThorn":thorn(),"TraceCloth":knot(),"TraceThornShade":thorn_shade(),
            "TraceWheel":wheel(),"TraceWheelShade":wheel_shade(),"TraceBasket":basket(),
            "TraceFoodShade":offering_shade(),"TraceStone":waystone(),"TraceHeel":patrol(),
            "TracePrints":trails(False),"TraceBoot":trails(True),"TraceRut":ruts(),
            "TraceGouge":gouge(),"TraceStream":spout(),"TraceDrop":drops(),
            "TracePost":runner_mark(),"TraceJar":jar(),"TraceRoad":cart_road()}
