"""Permanent terrain on the southern march.

Kishkindha stands on granite shelves. Beyond the cattle stream those
shelves break into long pale seams and finally drop into the strait.
"""
from math import sin, cos, pi, tau
from random import Random

from coast import spur
from headland import frond
from mesh import Part, add, mul, tint
from pampa import DARK, MOSS, SLATE, WARM, vines
from palace import BRONZE, CREAM, FRIEZE, GOLD, JADE, ROSE, WOOD, flower, urn
from rivers import stone, tuft
from streambed import spray
from woodland import BARK, CANARY, FROND, fern, ginger, ledge, scrub

BLUFF = ('92715a',14)
SAND = ('b69871',14)
RUST = ('985137',14)
SEAM = ('665341',14)
LICHEN = ('748845',14)


def dais():
    """A four-step meeting place at the foot of the hill halls,
    facing the departing company across the fork in the road.
    """
    m = Part()
    m.profile(ROSE,.0,.0,[(-.28,3.917),(.19,3.883),(.62,3.71),(.797,3.767)],16,caps=True)
    m.profile(FRIEZE,.0,.0,[(.272,3.879),(.569,3.779)],16,repeat=24)
    m.profile(CREAM,.0,.0,[(.681,3.827),(.814,3.817)],16,caps=True)
    for j in range(4):
        y = .209*j
        z = 4.936-.443*j
        m.box(ROSE,(.0,y-.031,z),(6.229-.256*j,.439,.513),bevel=.048)
        m.box(CREAM,(.0,y+.162,z),(6.271-.256*j,.092,.523),bevel=.043)
    for side in (-1,1):
        x = 3.942*side
        m.box(ROSE,(x,.259,2.938),(1.719,.861,1.833),bevel=.289)
        m.box(FRIEZE,(x,.573,2.938),(1.811,.264,1.927),repeat=4)
        m.box(CREAM,(x,.773,2.938),(1.841,.164,1.967),bevel=.122)
        m.profile(WOOD,x,2.938,[(.819,.392),(4.061,.217)],12,caps=True)
        for h,r in [(.861,.473),(1.217,.441),(2.931,.373),(3.741,.349)]:
            m.profile(BRONZE,x,2.938,[(h,r),(h+.193,r-.046)],12,caps=True)
            m.profile(GOLD,x,2.938,[(h+.071,r+.019),(h+.139,r+.013)],12)
        urn(m,x,3.917,2.938,.916)
        flower(m,(x,2.347,3.237),.384,9)
        last = []
        for j in range(11):
            u = j/10
            p = (side*(3.931+5.416*u),3.761-3.417*u*(1.-u)+.371*u,2.944+.416*u)
            depth = .581+.271*sin(3*pi*u)
            q = add(p,(.032,-depth,.0))
            if last:
                a,b = last
                m.branch(GOLD,a,p,.039,sides=5)
                for back in (False,True):
                    m.face(JADE,[a,b,q,p],reverse=(side>0)==back,
                           uv=[(u-.1,.0),(u-.1,1.),(u,1.),(u,.0)])
                m.branch(CREAM,b,q,.021,sides=4)
            last = p,q
        x,y,z = last[0]
        m.branch(WOOD,(x,-.42,z),(x,y+.19,z),.276,.197,8,caps=True)
        urn(m,x,y+.097,z,.517)
    return m


def heights():
    """A level 6.144 m crown with a projecting ridge on the seaward
    shoulder. Repeated at the two upper halls and on the high bank.
    """
    m = Part()
    rng = Random(725369)
    rings = [
        (-.643,4.521,.48,SLATE),(.711,4.281,.819,WARM),(1.541,4.263,.861,BLUFF),
        (2.357,4.113,.944,WARM),(2.599,3.58,.833,MOSS),(2.897,3.47,.731,SEAM),
        (3.33,3.653,.727,SLATE),(3.617,3.661,.814,BLUFF),(4.358,3.608,.863,SLATE),
        (5.177,3.591,.867,BLUFF),(5.331,3.361,.774,SEAM),(5.569,3.417,.826,WARM),
        (5.891,3.42,.884,SLATE),(6.144,3.134,.936,MOSS)]
    samples = [tau*(j+rng.uniform(-.2,.2))/21 for j in range(21)]
    row = []
    for h,r,light,col in rings:
        prev,row = row,[]
        for a in samples:
            free = min(1.,(6.144-h)*.851)
            seam = .318*sin(3.041*a)+.122*sin(7.121*a-h*.192)+.081*cos(11.57*a)
            radius = r+free*(seam+.154*cos(9.214*a+h*1.717))
            x = radius*sin(a)+.13*h-.799
            z = radius*cos(a)+free*.441*sin(h*.75)
            y = h+free*(.217*sin(a+1.233)+.168*cos(a*2.719+h*.319)+.078*sin(7*a+h))
            row.append((x,y,z))
        if prev:
            for j in range(len(row)):
                dye = tint(col,.945+.094*sin(2.347*j+.267*h))
                m.face(dye,(prev[j-1],prev[j],row[j],row[j-1]),shade=(old,old,light,light))
        old = light
    for j in range(len(row)):
        m.face(MOSS,((0.,6.144,0.),row[j-1],row[j]),shade=(.56,.789,.852))
    for j in range(12):
        a = 2.384*j
        r = 3.538+.38*sin(1.373*j)
        hip = .851+.263*cos(3.346*j)
        with m.place((r*sin(a),-.361,r*cos(a)),yaw=a):
            top = ledge(m,rng,(.0,.0,.0),(hip,2.927+1.781*sin(a),1.143),WARM if j%3 else SLATE,7)
            ledge(m,rng,(.24,.0,.871),(.731,1.409+.531*cos(j),.831),SLATE,6,True)
            if j%3==2:
                tuft(m,rng,add(top,(.0,-.072,.0)),.894,7)
            elif j%3:
                fern(m,(.31,.504,1.612),.991,a,True)
            else:
                vines(m,rng,(.08,6.46,3.121-r),1.84,pi)
    return m


def shoulder():
    """Finer split boulders under the leaf line."""
    m = Part()
    rng = Random(586137)
    for i,(x,z,w,h,d) in enumerate([(.0,.0,1.79,1.69,1.21),(-1.791,.624,.97,1.18,1.14),
                                   (1.59,-.173,.91,1.441,1.211),(.81,.817,.869,.913,1.064),
                                   (-.697,1.125,1.129,.671,.706)]):
        ledge(m,rng,(x,-.157,z),(w,h,d),SLATE if i%2 else BLUFF,7,lean=.21)
    for i in range(11):
        a = i*tau/11
        p = (2.754*sin(a),-.047,1.844*cos(a))
        s = rng.uniform(.49,.97)
        ledge(m,rng,p,(s*.691,s*.643,s*.541),MOSS if i%3==1 else WARM,6,True)
        if i%4==0:
            fern(m,add(p,(.0,.281,.337)),.782,a,True)
        else:
            tuft(m,rng,add(p,(.0,.016,.381)),.759,8)
    ginger(m,(.087,.719,1.317),1.014,-.217,True)
    return m


def tree():
    """A sal with a leaning leader and one split branch. The two materials
    use the same wind and cutout convention as the glade's other sals.
    """
    trunk,crown = Part(),Part()
    rng = Random(53713)
    lower = (.0,-.107,.0)
    for i in range(5):
        t = (i+1)/5
        p = (.23*sin(3.173*t)-1.088*t**2,6.227*t+1.168,.689*t**3+.243*t)
        trunk.branch(BARK,add(lower,(.0,-.088,.0)),p,.371-.054*i,.317-.054*i,9,caps=True)
        lower = p
    for i in range(7):
        a = 2.43*i
        r = rng.uniform(.926,1.317)
        with trunk.place(yaw=a):
            trunk.branch(BARK,(.014,.893,.132),(.074,.117,.519),.168,.184,6)
            elbow = (.181,.087,r*.807)
            trunk.branch(BARK,(.074,.117,.519),elbow,.175,.103,5)
            trunk.branch(BARK,elbow,(.196,-.161,r),.105,.053,5)
            tuft(trunk,rng,(.171,-.037,.713),.351,7)
    # Two bent limbs under each crown, with a fan of sprays at the end.
    for i in range(8):
        t = .429+.068*i
        root = (.23*sin(3.173*t)-1.088*t*t,6.227*t+1.168,.689*t**3+.243*t)
        yaw = 2.43*i
        reach = 2.584-.211*i
        way = (reach*sin(yaw),.0,reach*cos(yaw))
        half = add(root,add(mul(way,.431),(.0,.787,.0)))
        tip = add(root,add(way,(.0,1.121+.291*sin(1.613*i),.0)))
        trunk.branch(BARK,root,half,.187-.012*i,.129-.009*i,6,caps=True)
        trunk.branch(BARK,add(half,mul(way,-.043)),tip,.134-.009*i,.047,5,caps=True)
        for j in range(3):
            a = yaw+1.312*j-.932
            socket = add(tip,(.782*sin(a),.284*cos(j*3.253)+.21,.782*cos(a)))
            trunk.branch(BARK,tip,socket,.057,.018,4)
            for k in range(9):
                ang = a+2.406*k
                rise = rng.uniform(-.62,.896)
                span = rng.uniform(.941,1.643)
                spray(crown,socket,ang,span,.72*span,rise,(k+i+j)%4,
                      .546+.123*rise+.066*i)
    tuft(trunk,rng,(.62,-.013,.317),.417,6)
    return trunk,crown


def palm():
    m = Part()
    rng = Random(8127)
    last = (.0,-.241,.0)
    for i in range(12):
        t = (i+1)/12
        point = (1.586*t-.612*t*t,4.727*t,.16*sin(4*t))
        r = .187-.005*i
        m.branch(BARK,add(last,(.0,-.04,.0)),point,r,r-.021,7)
        m.branch(SAND,last,add(last,(.017,.035,.0)),r+.008,r+.003,7)
        last = point
    for j in range(11):
        frond(m,rng,last,j*2.389,2.142+.367*sin(j*3.629),
              .931*cos(j*2.717)+.553,FROND if j%3 else CANARY)
    return m


def tooth():
    """A split skerry, anchored below the trough of the waves."""
    m = Part()
    rng = Random(9583)
    for i,(x,z,w,h) in enumerate([(.0,.0,.619,1.719),(.47,.08,.461,1.264),
                                  (-.6,.29,.486,.74),(-.418,-.389,.437,1.154)]):
        spur(m,rng,(x,-.417,z),(w,w*.921),h,BLUFF if i%2 else SLATE,top=SAND)
    for j in range(7):
        p = (1.172*sin(2.384*j),-.172,.814*cos(2.384*j))
        ledge(m,rng,p,(.371,.372+.134*cos(j),.314),SLATE,6,True)
    return m


def drop():
    """Fold the last visible dry stones across the level edge of the map
    at z=-18.64. The lower two tiers continue below the deepest wave.
    """
    m = Part()
    rng = Random(6489)
    profile = [
        (-17.372,-.121,.0,.617,SLATE),(-18.188,.131,.08,.911,MOSS),
        (-19.714,.056,.571,1.032,LICHEN),(-20.147,-.331,.743,.941,SAND),
        (-20.219,-1.179,.851,.747,BLUFF),(-20.079,-1.498,.817,.596,SEAM),
        (-20.363,-1.894,.892,.792,RUST),(-20.541,-3.11,.947,.818,WARM),
        (-20.376,-3.517,.947,.611,SEAM),(-20.893,-3.719,.973,.804,SLATE),
        (-21.316,-4.581,1.,.691,BLUFF),(-21.721,-6.69,1.,.409,DARK)]
    row = []
    for i in range(147):
        prev,row = row,[]
        x = -80.3+160.6*i/146
        ridge = 1.21*sin(.287*x)+.82*cos(.641*x)+.317*cos(1.637*x)
        w = min(1.,max(.0,(abs(x-8.)-5.)*.093))
        for j,(z,y,k,light,col) in enumerate(profile):
            a = x+.21*sin(i*3.467+j*.553)
            b = y+(.086+.37*k)*sin(.461*x+1.817)+.041*cos(2.138*i+j*2.17)+w*(.617+.491*cos(.814*x))
            c = z+ridge*k+.163*cos(i*4.714+j*.831)
            if not j:b = -.198
            elif j in (1,2):b=max(b,.089+.039*cos(2.46*i))
            row.append((a,b,c))
        for j in range(1,len(row)) if prev else ():
            left, right = profile[j-1][3], profile[j][3]
            dye = tint(profile[j][4],.948+.091*cos(2.111*i))
            m.face(dye,[prev[j-1],row[j-1],row[j],prev[j]],shade=(left,left,right,right))
    for j in range(49):
        x = -78.7+3.31*j
        if abs(x-8.)<4.46:continue
        z = -19.481+.74*cos(.641*x)+1.1*sin(.287*x)
        h = .541+1.83*min(1.,abs(x-8.)*.031)*(.94+.291*cos(j*2.417))
        ledge(m,rng,(x,-1.63,z-.986),(2.132,1.514+h,1.917),WARM if j%4 else SLATE,7,True)
        if abs(x-8.)>9.41 and j%3==1:
            scrub(m,rng,(x+.107,h-.211,z-.761),1.211,True)
    # Spiky sea grass breaks up the view across the lip of the foreground.
    for j in range(41):
        x = -15.3+1.099*j
        z = -18.161+.173*cos(.781*x)
        h = .131+.116*sin(.461*x+1.817)+min(1.,max(.0,(abs(x-8.)-5.)*.093))*(.617+.491*cos(.814*x))
        s = rng.uniform(.123,.411)
        tuft(m,rng,(x,h-.142,z),s,9)
        if j%4==3:stone(m,rng,(x+.117,h-.144,z+.21),(.421,.221,.369),7)
    return m


def parts():
    sal,leaves = tree()
    return {"MarchShelf": heights(),"MarchSpur": shoulder(),"MarchSal": sal,
            "MarchSalLeaves": leaves,"CapePalm": palm(),"SeaTooth": tooth(),
            "MahendraDrop": drop(),"MarchDais": dais()}
