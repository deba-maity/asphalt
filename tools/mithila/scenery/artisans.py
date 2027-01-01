"""Lanka's craft quarter seen from the old well and from the procession.

The front face of every shop is +Z. The clues are actual hanging gilt
drops on the dyer's blue awning and copper studs on the smith's valance.
"""
from math import cos, pi, sin, tau
from random import Random

import frontages
from citadel import slit
from contact import contact
from fortress import (BASALT, COAL, CORD, IRON, PATINA, PLATE, RED, SLATE,
                      arch_band, boss, cloth, curl, rectangle)
from mesh import Part, add, tint
from palace import BRONZE, DARK, FRIEZE, GOLD, SHADE, WOOD, bracket, flower, urn

BRICK = ('995444', 0)
MORTAR = ('d7ab82', 0)
PLASTER = ('c99e86', 0)
ROOF = ('913537', 5)
TILE = ('465667', 5)
PANEL = ('854529', 3)
CHAR = ('352124', 3)
CLOTH = ('0e676c', 12)
COPPER = ('aa4827', 12)
VIOLET = ('362667', 12)
RUST = ('b9542a', 4)
CLAY = ('974735', 14)
WATER = ('276977', 15)
LATTICE = ('b2815a', 2)
SIGN = ('ffbf52', 13)
HEARTH = ('ffba77', 9)


def hip(m, width, depth, y, rise, paint):
    """Sheltering clay roof with a stepped terracotta ridge and turned hips."""
    ridge=width-depth*.67
    for side in (0,pi):
        with m.place((0,y,0),side):
            def point(u,v):
                return ((2*u-1)*(width*(1-v)+ridge*v),
                        rise*(.689*v+.311*v*v)+.203*(2*u-1)**4*(1-v),depth*(1-v))
            cloth(m,paint,8,3,point)
            for j in range(8):
                a=point(j/8,0)
                b=point((j+1)/8,0)
                m.face(tint(paint,.59),[a,b,add(b,(0,-.137,0)),add(a,(0,-.137,0))])
            for j in range(3):
                u,v=j/3,(j+1)/3
                a,b=point(1,u),point(1,v)
                c,d=(a[0],a[1],-a[2]),(b[0],b[1],-b[2])
                m.face(paint,[a,c,b] if j==2 else [a,c,d,b])
                m.branch(BRONZE,a,b,.084,.068,5)
                m.branch(BRONZE,c,d,.084,.068,5)
            urn(m,ridge,rise,0,.547,True)
    m.branch(tint(paint,1.16),(-ridge-.19,y+rise,0),(ridge+.19,y+rise,0),.147,sides=8,caps=True)


def door(m, timber):
    """Door leaves are recessed behind the lintel and dressed stone jambs."""
    m.box(SHADE,(0,1.266,.036),(1.928,2.641,.091))
    for side in (-1,1):
        m.box(timber,(side*.393,1.181,.104),(.767,2.377,.087))
        for h in (.379,1.553,2.011):
            m.box(BRONZE,(side*.404,h,.158),(.766,.077,.031))
        m.box(MORTAR,(side*.871,1.13,.122),(.181,2.433,.251))
        for h in (.137,2.179):
            m.box(BASALT,(side*.86,h,.114),(.289,.249,.317))
        m.branch(BRONZE,(side*.139,1.286,.152),(side*.139,1.286,.234),.104,.058,7,caps=True)
    m.box(FRIEZE,(0,2.428,.173),(2.217,.231,.311),repeat=3)
    arch_band(m,0,2.534,.158,.891,.369,.079,BRONZE,count=8)
    flower(m,(0,2.711,.146),.136,6,True)


def shutter(m,x,y,z,lit):
    with m.place((x,y,z)):
        slit(m,0,.0,.727,1.447,lit)
        if not lit:
            m.face(LATTICE,[(-.352,.073,.059),(.352,.073,.059),(.352,.872,.059),(-.352,.872,.059)],
                   [(0,1),(1,1),(1,0),(0,0)])
        for side in (-1,1):
            with m.place((.476*side,0,.108),-side*.38):
                m.box(WOOD,(.123*side,.462,0),(.281,1.059,.062))
                for height in (.181,.821):
                    m.box(BRONZE,(.113*side,height,.044),(.273,.061,.038))


def house(high):
    """Two successive generations of houses built onto one street wall."""
    m=Part()
    wall=PLASTER if high else BRICK
    panel=SHADE if high else PANEL
    tile=TILE if high else ROOF
    y=6.163 if high else 5.589
    m.box(wall,(0,y*.5-.074,0),(6.049,y+.148,4.749),bevel=.119,lower=.479)
    m.box(BASALT,(0,.368,0),(6.156,.833,4.826),bevel=.115)
    m.box(MORTAR,(0,.799,0),(6.162,.136,4.921))
    m.box(BRONZE,(0,y-.091,0),(6.199,.189,4.91))
    m.box(FRIEZE,(0,3.063,0),(6.29,.286,5.012),repeat=9)
    m.box(SHADE,(0,3.287,0),(6.293,.177,5.191))
    with m.place((.491 if high else -.491,0,2.461)):
        door(m,PANEL if high else WOOD)
    for x in (-2.144,2.144):
        with m.place((x,1.078,2.384)):
            slit(m,0,0,.739,1.412,high and x>0)
    for j in range(3):
        x=(j-1)*1.754
        shutter(m,x,3.834,2.387,high if j else not high)
    for s in (-1,1):
        with m.place((s*3.029,0,0),s*pi/2):
            for u in (-.981,.982):
                slit(m,u,3.735,.629,1.402,high and u>.5)
    if high:
        # Half-open balcony above the lane. Cast moulding, projecting
        # brackets and the railing have different depths in profile.
        m.box(SLATE,(0,3.317,2.773),(4.784,.231,1.023))
        m.box(PANEL,(0,4.129,3.151),(4.886,.109,.149))
        for i in range(13):
            x=(i-6)*.378
            m.branch(panel,(x,3.421,3.141),(x,4.092,3.141),.064,.041,5)
        for x in (-2.266,-1.224,1.224,2.266):
            bracket(m,x,2.681,2.382,.519,.858,PANEL)
        for s in (-1,1):
            x=s*2.271
            m.branch(PANEL,(x,4.061,3.141),(x,y+.127,3.141),.082,.071,6)
            m.branch(GOLD,(x,4.061,3.141),(x,4.238,3.141),.11,.102,6)
            m.box(PANEL,(x,4.135,2.795),(.137,.098,.826))
    else:
        for i in range(5):
            x=(i-2)*1.193
            bracket(m,x,4.989,2.384,.48,.501,PLATE)
    hip(m,3.161,3.297 if high else 2.871,y+.009,1.671 if high else 1.302,tile)
    return m


def row_shade():
    m=Part()
    rectangle(m,0,0,0,3.028,2.448,.502,.557)
    rectangle(m,0,2.458,0,3.044,2.391,.246,1.211)
    return m


def houses():
    return {"WardPalm":frontages.courtyard_palm(), "WardHouse":house(False), "WardBalcony":house(True), "WardHouseShade":row_shade(),
            "WardPorch":frontages.porch(), "WardHerbs":frontages.herb_jars(), "WardCanopy":frontages.rail()}


def shop():
    m=Part()
    with m.place((0,0,-3.343)):
        m.box(MORTAR,(0,2.492,0),(5.877,5.101,3.946),lower=.532,bevel=.118)
        m.box(BASALT,(0,.426,0),(5.952,.925,4.061))
        m.box(RED,(0,3.117,0),(5.987,.847,4.081))
        m.box(FRIEZE,(0,3.611,0),(6.017,.283,4.099),repeat=9)
        m.box(BRONZE,(0,4.991,0),(6.084,.225,4.162))
        hip(m,3.113,2.331,5.087,1.713,ROOF)
        for j in range(5):
            x=(j-2)*1.078
            with m.place((x,3.913,1.991)):
                slit(m,0,0,.571,.921,j%2==1)
        with m.place((0,0,2.091)):
            door(m,WOOD)
        for s in (-1,1):
            shutter(m,1.891*s,1.215,1.982,s>0)
            for x in (1.21,2.619):
                m.box(BRICK,(s*x,1.591,1.983),(.174,3.282,.239))
                m.box(PLATE,(s*x,2.838,2.049),(.259,.201,.212))
            m.box(FRIEZE,(s*1.903,1.049,2.042),(1.171,.171,.261),repeat=3)
    for s in (-1,1):
        x=s*2.161
        m.branch(PANEL,(x,-.071,.973),(x,3.126,.973),.113,.091,8)
        m.profile(SLATE,x,.973,[(-.047,.221),(.228,.168),(.317,.167),(.471,.112)],8)
        for h in (.389,2.159,2.929):
            m.profile(BRONZE,x,.973,[(h,.128),(h+.087,.124)],9)
        m.branch(PANEL,(x,2.484,.973),(x,3.262,.113),.072,.051,7)
        m.branch(WOOD,(x,3.352,-1.353),(x,2.956,1.206),.102,.084,7)
    m.branch(BRONZE,(-2.541,3.061,1.163),(2.541,3.061,1.163),.076,.082,8,caps=True)
    return m


def awning(m, copper):
    cloth_tint=COPPER if copper else CLOTH
    def sheet(u,v):
        lift=-.121*sin(pi*v)+.043*sin(11*pi*u)*sin(pi*v)
        return (4.951*(u-.5),3.573-.431*v+lift,-1.351+2.647*v)
    cloth(m,cloth_tint,20,7,sheet)
    for edge in (0,.043,.917,.972):
        def braid(u,v):
            return add(sheet(edge+u*.028,v),(0,.018,0))
        cloth(m,GOLD if edge in (0,.972) else BRONZE,1,7,braid)
    def valance(u,v):
        curl=.041*sin(16*pi*u)*v
        return ((u-.5)*4.951,3.159-v*(.638+.087*abs(sin(tau*4*u))),1.296+.061*v+curl)
    cloth(m,cloth_tint,32,2,valance)
    for v in (.09,.831):
        def fringe(u,h):
            return add(valance(u,v+h*.057),(0,0,.014))
        cloth(m,PLATE if v<.5 else GOLD,32,1,fringe)
    if copper:
        for j in range(8):
            x=(j-3.5)*.462
            boss(m,PLATE,(x,2.845,1.366),(.162,.162,.044),10)
            boss(m,SIGN,(x,2.845,1.394),(.122,.122,.089),10)
    else:
        for x in (-.51,0,.51):
            m.branch(GOLD,(x,3.151,1.438),(x,3.042,1.438),.019,.022,6)
            m.profile(SIGN,x,1.438,[(2.599,.033),(2.665,.114),(2.777,.146),
                                     (2.912,.083),(3.061,.013)],10)


def forge():
    """The copper worker's court with bowls, anvil and petalled salver."""
    m=Part()
    awning(m,True)
    for j in range(3):
        x,z=1.251+j*.414,-.282-j*.271
        s=.916-j*.124
        with m.place((x,0,z),scale=s):
            m.profile(CLAY,0,0,[(-.041,.237),(.161,.378),(.413,.361),(.596,.176),(.683,.216)],12)
            m.profile(BRONZE,0,0,[(.621,.219),(.686,.238),(.734,.181)],12)
            m.profile(DARK,0,0,[(.68,.157),(.689,.168)],12,caps=True)
    with m.place((-1.394,0,-.267),yaw=.223):
        m.profile(SHADE,0,0,[(-.066,.401),(.223,.383),(.489,.28),(.615,.309)],8)
        m.box(IRON,(0,.671,0),(.72,.229,.441),bevel=.073)
        m.branch(IRON,(-.331,.713,0),(-.641,.715,0),.116,.03,8)
        m.branch(PANEL,(.274,.806,-.051),(.339,.796,.433),.037,sides=6,caps=True)
        m.branch(SLATE,(.143,.837,-.106),(.413,.839,-.106),.077,sides=7,caps=True)
    with m.place((1.847,1.216,-.936),yaw=-.172):
        m.branch(BRONZE,(0,0,-.101),(0,0,0),.529,.571,24,caps=True)
        m.branch(RUST,(0,0,.0),(0,0,.027),.552,.534,24,caps=True)
        flower(m,(0,0,.04),.338,8,True)
        for j in range(12):
            a=tau*j/12
            boss(m,GOLD,(.419*cos(a),.419*sin(a),.021),(.052,.05,.059),6)
    return m


def dyer():
    """Three different baths, a horizontal drying line and a hanging sari."""
    m=Part()
    awning(m,False)
    for k in range(3):
        x,z=-1.162-k*.547,-.05-k*.389
        with m.place((x,0,z),scale=.87-.117*k):
            m.profile(CLAY,0,0,[(-.062,.359),(.137,.448),(.501,.46),(.639,.378),
                                 (.667,.399),(.728,.407),(.731,.334),(.652,.319)],14)
            m.profile([VIOLET,COPPER,CLOTH][k],0,0,[(.633,.292),(.641,.331)],12,caps=True)
            m.profile(PLATE,0,0,[(.19,.462),(.243,.462)],14)
    a,b=(.974,2.333,-.954),(2.139,2.333,.967)
    m.branch(CORD,a,b,.023,sides=5)
    m.branch(PANEL,(a[0],2.314,-1.312),a,.043,sides=6)
    for i,tint_top in enumerate((VIOLET,COPPER,CLOTH)):
        def fold(u,v):
            t=.041+i*.287+.336*u
            return (a[0]+(b[0]-a[0])*t+.068*sin(6*pi*u+v),
                    a[1]-v*(1.317+.226*sin(i*1.414)+.051*sin(2*pi*u)),
                    a[2]+(b[2]-a[2])*t)
        cloth(m,tint_top,12,3,fold)
        def trim(u,v):
            return add(fold(u,.838+.118*v),(-.018,0,.01))
        cloth(m,BRONZE,12,1,trim)
    return m


def well():
    m=Part()
    m.profile(BASALT,0,0,[(-.064,.939),(.092,.906),(.167,.847),(.672,.841),(.734,.882),
                            (.798,.917),(.854,.879),(.868,.727),(.797,.703),(.283,.706)],20)
    m.profile(BRONZE,0,0,[(.706,.891),(.737,.918),(.776,.918)],20)
    m.profile(MORTAR,0,0,[(.774,.934),(.851,.927),(.881,.881),(.884,.749),(.858,.696)],24)
    m.profile(WATER,0,0,[(.673,.716),(.698,.721)],24,caps=True)
    for k in range(14):
        with m.place(yaw=tau*k/14):
            m.box(SLATE,(0,.437,.827),(.298,.443,.055))
            boss(m,PLATE,(0,.442,.848),(.067,.061,.046),7)
    # A short winding of the drawing rope lies on the nearest lip.
    for j in range(18):
        a,b=j*tau/18,(j+1)*tau/18
        p=(.224*cos(a),.906+.024*sin(a),.737+.102*sin(a))
        q=(.224*cos(b),.906+.024*sin(b),.737+.102*sin(b))
        m.branch(CORD,p,q,.019,sides=5)
    curl(m,CORD,[(.081,.697,.539),(.091,.911,.731),(.027,.92,.936),(.091,.521,.979),
                 (.114,.101,1.084),(.266,.021,1.228)],.019,.021,5)
    return m


def fallen_beam():
    m=Part()
    start,end=-3.914,3.914
    m.branch(PANEL,(start,0,0),(end,0,0),.293,.296,12,caps=True)
    for j in range(5):
        x=1.472*j-3.055
        m.branch(BRONZE,(x,0,0),(x+.139,0,0),.319,.323,12)
        for i in range(8):
            a=tau*i/8
            m.branch(PLATE,(x+.07,.298*cos(a),.298*sin(a)),(x+.07,.348*cos(a),.348*sin(a)),
                     .037,.026,6,caps=True)
    for x in (start,end-.099):
        m.branch(CHAR,(x,0,0),(x+.099,0,0),.303,.305,12)
    return m


def broken_step():
    rng=Random(3811)
    m=Part()
    for j in range(4):
        with m.place((1.861-.472*j,.076,-.11*j),yaw=.094*j):
            m.box(BASALT if j!=2 else PLASTER,(0,.427-j*.119,0),(.468,.886-j*.227,1.984),bevel=.08)
    for j in range(19):
        x=rng.uniform(-1.864,.272)
        height=max(.09,min(.581,.558+x*.291))
        with m.place((x,0,rng.uniform(-.865,.869)),yaw=rng.uniform(-1.41,1.41)):
            stone=rng.choice([BRICK,SLATE,CHAR,BASALT])
            h=.422*rng.random()+.125
            m.box(stone,(0,height*h-.052,0),(h,(.5+1.126*height)*h,.863*h),bevel=.077)
    m.branch(CHAR,(-.627,.181,.16),(.918,.791,-.233),.139,.097,7,caps=True)
    m.branch(BRONZE,(-.262,.304,.067),(-.149,.354,.026),.145,.143,7)
    for i in range(5):
        with m.place((-1.649+.261*i,0,-.688),yaw=-.341):
            m.box(RED,(0,.069+.056*i,0),(.284,.229+.11*i,.391),bevel=.061)
    return m


def stall_shade():
    m=Part()
    rectangle(m,0,0,-3.343,2.88,2.09,.564,.651)
    rectangle(m,0,0,-.399,2.22,.933,.372,.561)
    rectangle(m,0,2.876,.192,2.39,1.251,.346,.712)
    for s in (-1,1):
        contact(m,(s*2.161,0,.973),(.423,.389),.574)
    return m


def workshop_shade():
    m=Part()
    contact(m,(0,0,0),(1.556,1.51),.533,count=15,solid=.574)
    contact(m,(0,.703,0),(1.131,1.212),.378,count=13,solid=.601)
    return m


def beam_shade():
    m=Part()
    rectangle(m,.0,.0,.0,3.88,.227,.478,.229)
    return m


def shops():
    return {"WardShop":shop(), "WardDye":dyer(), "WardCopper":forge(), "WardWell":well(),
            "WardBeam":fallen_beam(), "WardRubble":broken_step(), "WardShopShade":stall_shade(),
            "WardWellShade":workshop_shade(), "WardBeamShade":beam_shade()}
