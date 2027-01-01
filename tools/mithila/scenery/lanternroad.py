"""Carry the wounded across the broken gate road to Sushena.

The paired handles retain the stretcher's existing hand coordinates.
Everything between them lies below the reclining pose. The covered
surgery and medicine stand are behind the last playable foot position.
"""
from math import cos, pi, sin, tau
from random import Random

from coast import cluster
from contact import contact, trunk
from fortress import (CANVAS, CORD, HEM, HIDE, IRON, LIGHT,
                      PLATE, cloth, hem, rectangle, sconce)
from mesh import Part, add, tint
from palace import BRONZE, GOLD, WOOD, urn

LINEN=('ceb78d',11)
TEAL=('27645e',12)
REED=('98704a',3)
JADE=('527248',8)
SAGE=('9db456',8)
AZURE=('356064',5)
POT=('ae6537',14)
BALM=('e0aa5e',14)


def carries():
    """Two continuous bamboo stretchers with bound canvas slats."""
    m=Part()
    for s in (-1,1):
        x=s*.378
        m.branch(REED,(x,0,-1.626),(x,0,1.626),.046,.046,10,caps=True)
        for j in range(6):
            z=-.966+.391*j
            m.branch(HIDE,(x,0,z),(x,0,z+.046),.049,.05,8)
            m.branch(TEAL,(x,0,z+.046),(x,0,z+.06),.055,.054,8)
        for k in (-1,1):
            for j in range(11):
                z=k*(1.238+.024*j)
                m.branch(CORD,(x,0,z),(x,0,z+.021*k),.049,.048,8)
            for z in (1.224,1.524):
                m.branch(PLATE,(x,.0,z*k),(x,.0,(z+.014)*k),.054,.052,8)
            m.branch(GOLD,(x,.0,1.606*k),(x,.0,1.626*k),.051,.043,8,caps=True)
    for j in range(10):
        z=j*.197-.987
        m.branch(REED,(-.391,-.018,z),(.391,-.018,z),.024,.024,7,caps=True)
        for s in (-1,1):
            m.branch(CORD,(s*.378,.0,z-.013),(s*.378,.0,z+.021),.051,.052,8)
        def web(u,v):
            x=(u-.5)*.751
            return x,.017-.022*sin(u*pi)+.004*sin(v*pi),z+.188*v
        cloth(m,tint(LINEN,.911+.122*cos(j*2.117)),6,2,web)
    for s in (-1,1):
        def trim(u,v):
            return s*(.288+.051*u),.016+.006*u,-.991+1.963*v
        cloth(m,TEAL,1,10,trim)
    return m


def litter_shade():
    m=Part()
    rectangle(m,.0,.0,.0,.349,.963,.417,.311)
    for s in (-1,1):
        rectangle(m,.378*s,.0,.0,.028,1.571,.273,.094)
    return m


def beacon():
    """The top of the brass oil cup is the route cue at 0.92 m."""
    m=Part()
    m.profile(BRONZE,0,0,[(-.047,.137),(.047,.149),(.083,.097),(.139,.069)],10)
    m.branch(REED,(0,.071,0),(0,.761,0),.052,.046,8)
    m.profile(PLATE,0,0,[(.574,.061),(.642,.069),(.683,.091),(.733,.066)],10)
    for j in range(3):
        y=.171+.089*j
        m.profile(CORD,0,0,[(y,.057),(y+.046,.061)],8)
    sconce(m,0,.821,0,.376)
    m.profile(LIGHT,0,0,[(.81,.109),(.938,.079),(1.044,.017)],8)
    return m


def glow():
    m=Part()
    contact(m,(.0,.0,.0),(.481,.471),.692,solid=.23)
    return m


def hurdle():
    """The torn mantle hangs over the crosspiece, below the shoulders
    of the carriers. Its broken tips point away from the turning lane."""
    m=Part()
    for j in range(6):
        x=(j-2.5)*.47
        h=.671+.238*cos(1.571*j)+.416
        p=(x,-.219,.171)
        q=(x+.129,h,-.12)
        m.branch(WOOD,p,q,.111,.061,8,caps=True)
        m.branch(REED,q,add(q,(.07,.163,.029)),.051,.011,5)
        m.branch(CORD,(x+.077,.57,.077),(x+.097,.711,.076),.106,.097,7)
    m.branch(REED,(-1.37,.61,.239),(1.417,.817,.119),.131,.124,8,caps=True)
    m.branch(IRON,(-1.37,.61,.239),(-1.221,.626,.227),.137,.141,8)
    for j in range(4):
        def wrap(u,v):
            x=-.718+.48*j+.477*u
            return (x,.797+.076*x-v*(.581-.081*j+.073*cos(3.14*u)),
                    .14+.211*sin(1.137*pi*v)+.048*sin(4.32*pi*u))
        cloth(m,HEM,5,5,wrap)
    return m


def shelter():
    m=Part()
    for side in (-1,1):
        x=side*3.17
        for far in (-1,1):
            z=far*1.553
            m.branch(WOOD,(x,-.063,z),(x,2.791,z),.106,.083,9,caps=True)
            m.profile(BRONZE,x,z,[(-.021,.136),(.147,.129),(.216,.099)],8)
            for y in (.483,1.614,2.561):
                m.profile(CORD,x,z,[(y,.108),(y+.057,.113),(y+.124,.099)],7)
            urn(m,x,2.703,z,.521,True)
            m.branch(WOOD,(x,2.63,z),(.0,3.672,z),.071,.081,7)
            m.branch(REED,(x,2.02,z),(x-side*.752,2.91,z),.051,.061,6)
            m.branch(REED,(x,2.112,z),(x,2.716,z-far*.816),.054,.063,6)
        m.branch(WOOD,(x,2.643,-1.793),(x,2.688,1.837),.077,.084,7)
        def roof(u,v):
            sag=sin(v*pi)**2
            return ((.015-3.478*u)*side,3.714-u*.997-.164*sag+.021*sin(v*16.*pi),-1.872+3.752*v)
        cloth(m,LINEN,5,16,roof)
        for line in (0,.839,.957):
            cloth(m,TEAL,2,16,lambda u,v:add(roof(line+.039*u,v),(.0,.012,.0)))
        def veil(u,v):
            wave=.096*cos(21*u+3*v)+.044*sin(39.*u)
            return (side*(3.136+wave-.182*v),2.641-2.591*v,-1.49+1.697*u)
        cloth(m,TEAL,14,5,veil)
        with m.place(yaw=side*pi/2):
            hem(m,3.761,2.693,3.446,11)
        with m.place((side*2.613,.0,1.521)):
            for j in range(3):
                a=tau*j/3
                m.branch(PLATE,(.0,2.811,.0),(.194*sin(a),1.993,.194*cos(a)),.016,.011,5)
            sconce(m,0,1.951,0,.513)
            urn(m,0,1.551,0,.327,True)
    m.branch(WOOD,(0,3.627,-2.172),(0,3.627,2.128),.108,.081,9,caps=True)
    for s in (-1,1):
        m.branch(REED,(0,2.721,1.551*s),(0,3.691,1.551*s),.119,.084,8)
        m.branch(REED,(-3.232,2.714,1.551*s),(3.232,2.714,1.551*s),.091,.107,8)
    hem(m,6.414,2.723,1.624,19)
    for s in (-1,1):
        def screen(u,v):
            return (s*(.07+3.117*u+.139*v),2.704-2.69*v,-1.491+.073*sin(18*pi*u+v))
        cloth(m,CANVAS,21,6,screen)
        for start in (.673,.831):
            cloth(m,TEAL,21,1,lambda u,v:add(screen(u,start+.041*v),(.0,.0,.016)))
    return m


def table(m):
    for s in (-1,1):
        for t in (-1,1):
            x,z=.983*s,.467*t
            m.branch(WOOD,(x,-.061,z),(x,.842,z),.077,.073,7)
            m.profile(GOLD,x,z,[(.053,.083),(.067,.087),(.092,.081)],7)
        m.branch(REED,(-1.096,.436,s*.462),(1.071,.421,s*.462),.061,.053,6)
    m.box(WOOD,(0,.847,0),(2.341,.164,1.143),bevel=.081)
    def cloth_edge(u,v):
        x=(u-.5)*1.27
        return (x,.941-.817*max(.0,v-.5),-.489+min(1.,2.*v)*1.101+.013*cos(u*19.))
    cloth(m,LINEN,9,8,cloth_edge)


def medicine():
    m=Part()
    rng=Random(4361)
    table(m)
    for i in range(4):
        x=.811-.573*i
        with m.place((x,.942,-.217),scale=.781+.514*cos(i*2.117)**2):
            m.profile(POT,.0,.0,[(.0,.081),(.049,.16),(.261,.159),(.329,.094),(.37,.121)],9)
            m.profile(GOLD,.0,.0,[(.341,.114),(.383,.119),(.413,.099)],9)
            for k in range(3):
                p=(.0,.26,.0)
                q=(.144*sin(k*2.34),rng.uniform(.441,.671),.147*cos(k*2.341))
                m.branch(REED,p,q,.021,.013,4)
                cluster(m,q,k*2.176,.277,JADE if i%2 else SAGE)
    for i in range(3):
        x=-.659+.634*i
        m.profile(PLATE,x,.23,[(.927,.131),(.976,.173),(1.091,.216)],11)
        m.profile(BALM,x,.23,[(1.034,.163),(1.063,.179)],11,caps=True)
    for i in range(4):
        m.branch(LINEN,(.09,.141+.226*(i//2),-.198+.263*(i%2)),
                 (.61,.144+.219*(i//2),-.197+.283*(i%2)),.141,.139,8,caps=True)
    return m


def dressings():
    m=Part()
    table(m)
    for n in range(3):
        with m.place((-.431-.522*(n%2),.947,-.243+.591*(n//2)),scale=.831 if n else 1.173):
            m.profile(AZURE,.0,.0,[(.0,.109),(.081,.216),(.342,.231),(.526,.108),
                                   (.693,.093),(.751,.129)],11)
            for h,r in ((.177,.232),(.36,.236),(.658,.107)):
                m.profile(GOLD,.0,.0,[(h,r),(h+.047,r)],11)
            m.profile(PLATE,.0,.0,[(.725,.146),(.781,.157),(.827,.059),(.894,.041)],9,caps=True)
    for j in range(4):
        p=(.23,.979+j*.098,-.223)
        m.box(tint(LINEN,.873+.057*j),p,(.709-j*.046,.103,.481),bevel=.047)
    for k in range(5):
        p=(.039+.238*k,1.048,.311)
        m.branch(REED,p,add(p,(0,0,-.31)),.104,.093,9,caps=True)
        m.branch(CORD,add(p,(0,0,-.089)),add(p,(0,0,-.153)),.108,.106,9)
    return m


def shelter_shade():
    m=Part()
    rectangle(m,0,.0,.0,2.995,1.484,.583,.656)
    rectangle(m,0,2.713,.0,2.96,1.427,.534,.817)
    for side in (-1,1):
        for far in (-1,1):
            p=(3.17*side,.0,1.553*far)
            trunk(m,p,add(p,(0,2.712,0)),.16,.717)
    return m


def parts():
    return {"Litter":carries(),"LitterLamp":beacon(),"LitterShade":glow(),"LitterHurdle":hurdle(),
            "LitterBaseShade":litter_shade(),"HealersTent":shelter(),"HealersStand":medicine(),
            "HealersChest":dressings(),"HealersShade":shelter_shade()}
