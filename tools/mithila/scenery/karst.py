"""Water and mineral formations inside the Vindhya chambers.

Cave geometry uses the shared basalt shader. The matching rings of water
and precipitate, and the aprons at the ends of the submerged route, are
made as separate surfaces so the underside stays still during a surge.
"""
from math import sin, cos, tau, pi, exp
from random import Random
from mesh import Part, add, tint
from rivers import stone
from coast import spur

FELDSPAR = ('907462', 0)
SHELL = ('868b8d', 0)
LIME = ('b0a68f', 0)
BLUE = ('86b1b8', 1)
SLATE = ('485f69', 0)
OCHRE = ('9c704c', 0)
CURRENT = ('69928d', 2)
GOLD = ('dda753', 4)


def curtain():
    """Scalloped flowstone. Positive Z is towards the chamber."""
    m = Part()
    rows = [(-.263,.472,.736),(.123,.558,.851),(.236,.409,1.03),(.384,.417,.713),
            (.677,.298,.911),(.942,.314,.827),(1.211,.232,.63),(1.392,.348,.881),
            (1.461,.425,1.13),(1.543,.416,.929),(1.876,.32,.77),(2.12,.414,.86),
            (3.141,.453,.957),(3.481,.459,.831),(3.671,.591,.736),(4.71,.784,.687),
            (5.781,.872,.43)]
    previous = []
    for j, (y,depth,value) in enumerate(rows):
        row = []
        for i in range(28):
            f = i/27
            t = f*2.-1.
            lateral = sin(f*pi)**.581
            dx = .063*sin(y*1.776+f*3.11)+.041*cos(y*2.31-.91)
            ripple = .099*sin(21*f+1.61)+.067*cos(51*f+1.841*y)+.057*cos(13*f+1.26*y)
            h = y+.081*cos(1.616*y+5.71*t)+.103*sin(y*.811+4.321*t)+.417*(.5-lateral)
            u = t*(1.38+.114*cos(y*2.511))+dx
            z = (depth+ripple+.53)*lateral-.543+.057*cos(y*3.61+2.18*t)
            row.append((u,h,z))
        if previous:
            for k in range(1,len(row)):
                shade = 1.+.121*cos(k*5.861)-.107*sin(1.131*j)
                wet = j in (2,8) and k%7 not in (2,3)
                paint = BLUE if wet else LIME if j in (2,7,8,12) else FELDSPAR if j<8 else SHELL
                lo = rows[j-1][2]
                m.face(tint(paint,shade),[previous[k-1],previous[k],row[k],row[k-1]],
                       shade=(lo,lo,value,value))
        previous = row
    # A broken rim at the waterline with two growing mineral spires.
    r = Random(6061)
    for i in range(12):
        x = (i-5.5)*.222
        p = (x,-.093,.54-.31*x*x)
        stone(m,r,p,(r.uniform(.118,.246),r.uniform(.091,.346),.127),6)
    for i in range(7):
        x = -.351+.197*i
        z = .49-.34*x*x
        h = .331+.713*(.5+.5*cos(1.376*i))
        m.profile(tint(LIME,.973-.117*sin(i)),x,z,[(-.27,.24,.53),(.243*h,.129,.697),
                  (.671*h,.102,.861),(.91*h,.049,.951),(h,.016,1.)],7,flutes=.213,caps=True)
    return m


def pendant():
    """Sinuous soda straws hanging from a mineral shelf."""
    m = Part()
    rng = Random(91771)
    for i in range(12):
        x = -1.41+.259*i
        z = .421*cos(1.931*i)
        top = .283+rng.uniform(.0,.139)
        length = rng.uniform(.427,1.454)
        r = rng.uniform(.064,.153)
        surface = BLUE if i%4==1 else LIME
        previous = []
        for j,(drop,scale) in enumerate([(.0,2.47),(.183,1.513),(.349,.921),
                                        (.461,.947),(.519,.573),(.86,.213),(1.,.051)]):
            # The upper edge continues into the undulating ceiling even
            # near the high side of a bend.
            h = 1.273 if not j else top-length*drop
            centre = x+.137*drop*drop, h, z-.147*sin(drop*2.561)
            ring = []
            for k in range(6):
                a = tau*k/6+.12*i
                ring.append(add(centre,(r*scale*sin(a),.021*sin(a+j),r*scale*cos(a))))
            if previous:
                for k in range(6):
                    lo,hi = .54+.07*j,.616+.072*j
                    m.face(tint(surface,.691+.147*cos(2.34*k)),[previous[k-1],previous[k],ring[k],ring[k-1]],
                           shade=(lo,lo,hi,hi),reverse=True)
            previous = ring
    return m


def mirrors():
    """Build the gold-veined lip from exactly the pool's footprint."""
    m, water = Part(), Part()
    contour = []
    for i in range(48):
        a = tau*i/48
        r = 1.331+.136*sin(5*a)+.09*cos(a*3.)+.043*sin(11*a)
        contour.append((r*sin(a),.853*r*cos(a)))
    previous = []
    for j,(height,scale,shade) in enumerate([(-.028,.946,.63),(.014,.969,.812),
                                           (.026,1.,1.),(.027,1.061,.91),(.008,1.141,.731),
                                           (-.031,1.23,.683)]):
        ring = []
        for i,(x,z) in enumerate(contour):
            edge = .023*sin(1.272*i)+.018*cos(i*2.814)
            y = height+max(.0,edge)*(.31 if j<2 else 1.)
            ring.append((x*scale,y,z*scale))
        if previous:
            for k in range(len(ring)):
                paint = tint(LIME if j in (2,3) else OCHRE,.94-.126*sin(k*1.243))
                m.face(paint,[previous[k-1],previous[k],ring[k],ring[k-1]],
                       shade=(old,old,shade,shade),reverse=True)
        old = shade
        previous = ring
    for i,(x,z) in enumerate(contour):
        a,b = contour[i-1]
        water.face(CURRENT,[(0,.0141,0),(a*.986,.0152,b*.986),(x*.986,.0152,z*.986)])
    return m,water


def apron(outlet):
    """A landing for the first and last soundings. Top Y is 0.314, just
    below it over the small overlap with the active centre stone."""
    m = Part()
    rng = Random(24791 if outlet else 64118)
    # Positive Z points away from the water. Rotate the exit by pi.
    neck = [(.432,.57),(.881,.766),(1.104,1.474),(1.64,2.051),
            (2.541,2.084),(3.61,2.12),(4.097,2.6),(5.441,2.181),(5.773,1.536)]
    last = []
    for j,(z,half) in enumerate(neck):
        y = (.274,.307,.314,.314,.314,.314,.311,.179,-.079)[j]
        top = []
        for i in range(11):
            t = .2*i-1.
            v = (.064*sin(2.71*i+.41*j)+.076*cos(i*2.11)) if j else .0
            outer = max(.0,abs(t)-.53)
            top.append((t*half+.061*sin(2.11*i),y-.179*outer*outer,z+v))
        row = [(top[0][0]-.14,-.162,z),(top[0][0]-.129,.164,z)]+top+[
            (top[-1][0]+.121,.176,z),(top[-1][0]+.193,-.183,z)]
        if last:
            for i in range(1,len(row)):
                paint = FELDSPAR if i in (2,12) else SHELL if i<3 or i>11 else ('78736a',0)
                k = .921+.096*cos(i*2.511+j*.311)
                m.face(tint(paint,k),[last[i-1],last[i],row[i],row[i-1]],reverse=True)
        else:
            for i in range(1,len(top)):
                a,b = top[i-1],top[i]
                m.face(SLATE,[a,b,(b[0],-.163,z),(a[0],-.163,z)])
        last = row
    for side in (-1,1):
        for j in range(9):
            z = 1.281+.466*j
            x = (1.574+.61*rng.random())*side
            stone(m,rng,(x,.071,z),(.523,.278+.287*rng.random(),.43),7)
        for j in range(4):
            p = (side*(2.706+.51*j),-.137,2.087+.71*cos(2.447*j))
            spur(m,rng,p,(.747,1.004),1.173+.572*cos(j*1.317+side),SHELL,count=7)
    if outlet:
        for side in (-1,1):
            x = .347*side
            m.profile(LIME,x,1.714,[(.286,.319,.64),(.511,.294,.821),(.887,.202,.936),
                      (1.091+.129*side,.133,1.04),(1.268+.237*side,.067,1.131)],9,
                      flutes=.061,caps=True)
            m.profile(OCHRE,x,1.714,[(.837,.221),(.871,.253),(.896,.246),(.913,.201)],9)
    return m


def sound():
    """Closed ends descend through the actual rock floor. Align the
    active chamber by scaling the 10 intervals to 9 or 11 in GDScript."""
    m = Part()
    previous = []
    for j in range(40):
        row = []
        for k in range(19):
            x = (k-9)*.61
            edge = .838+.191*cos(1.421*x)+.083*sin(4.62*x)
            depth = -17.22*((j-1)/37)
            if j<2:depth = edge+(1-j)*.396
            elif j>37:depth = -17.22-edge-(j-38)*.447
            y = -.037 if j in (0,39) else .245
            row.append((x,y,depth))
        if previous:
            for i in range(1,len(row)):
                m.face(CURRENT,[previous[i-1],previous[i],row[i],row[i-1]])
        previous = row
    return m


def rift_edge(x, end=False):
    if end:
        return -19.317-2.493*exp(-.156*x*x)+.271*cos(2.77*x)
    return -2.047+.245*sin(1.44*x)+.111*cos(3.74*x)


def rift_banks():
    """Keep the central take-off and the washed landing clear. On either
    side, expose a cross-section of the same mineral beds as the walls."""
    m = Part()
    rng = Random(73304)
    for end in (False, True):
        sign = -1 if end else 1
        for side in (-1, 1):
            for i in range(14):
                x = side*(1.273+.278*i)
                z = rift_edge(x,end)
                out = (i/14)**1.83
                width = .147+out*.397
                y = -.093+rng.uniform(.01,.151)*out
                h = rng.uniform(.109,.241)+out*.637
                stone(m,rng,(x,y,z+sign*(.079+.236*out)),(width,h,width*1.27),7)
                if i%3:
                    stone(m,rng,(x-.136*side,y+.044,z+sign*.413),
                          (.174,.119+out*.391,.221),5)
            if end:
                p = (side*3.864,-.138,rift_edge(side*3.864,True)-1.31)
                spur(m,rng,p,(1.134,1.216),2.526+.317*side,SHELL,count=8)
    return m


def approach():
    """Gold and stonework from the grove reappear as the chamber ends."""
    m = Part()
    rng = Random(59641)
    for side in (-1,1):
        for j in range(6):
            drift = side*(1.726+.312*j+.153*sin(j*.917))
            z = 1.069+.573*j
            y = .096-min(.091,.03*j)
            m.box(tint(FELDSPAR,.896+.221*rng.random()), (drift,y-.086,z),(.683,.177,.542),bevel=.09)
            if j<2:
                m.box(GOLD,(drift,y+.007,z),(.483,.019,.423),bevel=.076)
        x = 1.853*side
        m.profile(FELDSPAR,x,1.314,[(.01,.477),(.213,.481),(.257,.33),
                  (.426,.286),(.731,.253),(.906,.384)],9,flutes=.084,caps=True)
        m.profile(GOLD,x,1.314,[(.401,.321),(.457,.277),(.746,.279),
                  (.789,.31),(.828,.262)],11,flutes=.131)
        for j in range(8):
            a = tau*j/8
            foot = (x+.14*sin(a),.925,1.314+.14*cos(a))
            left = (x+.31*sin(a-.411),1.087,1.314+.31*cos(a-.411))
            right = (x+.31*sin(a+.411),1.087,1.314+.31*cos(a+.411))
            tip = (x+.527*sin(a),1.347,1.314+.527*cos(a))
            m.face(tint(GOLD,.674+.147*cos(j)),[foot,left,tip,right])
        m.profile(GOLD,x,1.314,[(.91,.11),(1.17,.193),(1.446,.029)],8,caps=True)
    # Edges of the last intact paving emerge through the cave floor.
    for k in range(8):
        z = .44+k*.511
        y = .031-.0037*k
        for j in range(-2,3):
            if k>4 and rng.random()<.34:continue
            with m.place((j*.571,y,z),yaw=.034*sin(j*2.213+k)):
                tinting = .816+rng.random()*.297
                m.box(tint(LIME,tinting),(0,-.071,0),(.558,.142,.498),bevel=.059)
                if j==0 or abs(j)==2:
                    m.box(tint(GOLD,tinting),(0,.0004,0),(.121,.008,.391),bevel=.028)
    # A thinning scatter of real petals lies between the two last pools.
    for i in range(82):
        z = rng.uniform(.397,9.817)
        x = rng.uniform(-2.86,2.86)
        if z>5.4 and abs(x)>1.314:continue
        y = .012 if z>4.6 else max(.013,.057-.011*z)
        with m.place((x,y,z),yaw=tau*rng.random()):
            m.face(tint(GOLD,.71+.34*rng.random()),
                   [(-.013,.003,.079),(.051,.009,.01),(.0,.004,-.067),(-.047,.0,.0)])
    return m


def parts():
    bank, pool = mirrors()
    return dict(Flowstone=curtain(), SodaStraws=pendant(), CopperRim=bank, MirrorWater=pool,
                EchoApron=apron(False), EchoOutlet=apron(True), SoundingWater=sound(),
                RiftBank=rift_banks(), GroveApproach=approach())
