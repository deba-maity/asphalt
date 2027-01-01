"""The west approach, Hanuman's five refuges and the council on the rushes.

Keep distances in metres. Throwables have their origin in the centre,
like the joint that carries them. The cup stand and reed mat start on
the plain and retire with the conversation.
"""
from math import cos, pi, sin, tau
from random import Random

from contact import trunk
from fortress import (BRONZE, CLAY, CORD, GOLD, HEM, HIDE, IRON, LACQUER,
                      PLATE, WOOD, boss, cloth, rectangle)
from mesh import Part, add, tint
from suvela import chipped, slabs

TIMBER = ('7b482b',3)
GRANITE = ('8a7966',14)
CINDER = ('564842',14)
RUST = ('ae5a38',14)
MORTAR = ('625659',0)
STRAW = ('c99452',3)
RUSH = ('d8a35c',12)
TEAL = ('27474a',12)
TERRA = ('bf4227',12)
IVORY = ('f3ca81',12)


def stand():
    """Bronze pins, crossed teak legs and a shallow lip for the water."""
    m=Part()
    for j in range(3):
        a=tau*j/3
        with m.place(yaw=a):
            foot=(.0,-.017,.224)
            head=(.0,.741,-.119)
            m.branch(TIMBER,foot,head,.037,.024,9)
            m.branch(CORD,(.0,.321,.073),(.0,.347,.058),.044,.047,7)
            m.profile(PLATE,.0,.209,[(-.012,.054),(.047,.047),(.08,.043)],10,caps=True)
            # Curved braces open out from the central pin.
            arc=[(.0,.407,.048),(.0,.579,.079),(.0,.651,.115),(.0,.727,.183)]
            for p,q in zip(arc,arc[1:]):m.branch(BRONZE,p,q,.025,.024,7)
            boss(m,GOLD,(.0,.684,.152),(.026,.026,.019),8)
    m.profile(PLATE,.0,.0,[(.344,.088),(.389,.091),(.423,.079),(.473,.083)],12,caps=True)
    m.profile(GOLD,.0,.0,[(.394,.092),(.405,.091)],14)
    m.profile(PLATE,.0,.0,[(.703,.093),(.744,.204),(.757,.214)],24,caps=True)
    m.profile(WOOD,.0,.0,[(.751,.224),(.768,.229),(.803,.221),(.815,.214)],24,caps=True)
    m.profile(GOLD,.0,.0,[(.784,.226),(.798,.225)],24)
    for k in range(12):
        with m.place(yaw=k*tau/12):
            boss(m,BRONZE,(.0,.767,.228),(.011,.01,.007),6)
    return m


def rushes():
    """Low woven runner with a bound selvage and a loose knotted fringe."""
    m=Part()
    rng=Random(4173)
    for j in range(16):
        x=(j-7.5)*.235
        dye=[TERRA,TEAL,IVORY,TEAL][j%4] if j<4 or j>11 else RUSH
        if j in (7,8):dye=IVORY
        with m.place((x,.0,.0)):
            def sheet(u,v):
                return .235*(u-.5),.008+.0021*sin(10.*pi*u)+.0013*sin(42.*v),3.42*(v-.5)
            cloth(m,tint(dye,.96+.077*sin(j*1.427)),4,9,sheet)
    for s in (-1.,1.):
        z=1.701*s
        m.branch(CORD,(-1.87,.009,z),(1.87,.009,z),.013,.014,6,caps=True)
        for j in range(72):
            x=(j-35.5)*.051
            p=(x,.008,z)
            q=(x+rng.uniform(-.012,.018),.009,z+s*rng.uniform(.044,.151))
            m.branch(HIDE,p,q,.006,.011,4)
        for j in range(3):
            x=s*(1.427+.176*j)
            m.branch(TIMBER,(x,.013,-1.709),(x,.013,1.709),.008,.007,5)
        for j in range(5):
            # Dyer's stepped border and pairs of warp threads.
            z=s*(1.292+.043*j)
            m.branch(CORD if j==2 else TIMBER,(-1.87,.011,z),(1.87,.011,z),.007,.009,4)
    return m


def crossbar():
    """A shallow, open-fronted lean-to with slatted back and two side screens."""
    m=Part()
    for s in (-1.,1.):
        x=2.118*s
        for depth,h in ((-1.116,2.284),(1.171,2.876)):
            m.branch(TIMBER,(x,-.083,depth),(x,h+.186,depth),.101,.072,9,caps=True)
            m.profile(PLATE,x,depth,[(-.033,.134),(.19,.128),(.263,.105)],8)
            m.profile(PLATE,x,depth,[(h+.091,.118),(h+.171,.09),(h+.233,.094)],9,caps=True)
            m.profile(GOLD,x,depth,[(h+.212,.1),(h+.297,.061),(h+.394,.011)],8)
            for k in range(4):
                y=h-.217+.034*k
                m.profile(CORD,x,depth,[(y,.108),(y+.031,.109)],8)
            m.branch(WOOD,(x,h-.839,depth),(x-s*.619,h-.06,depth),.039,.052,6)
        m.branch(TIMBER,(x,2.271,-1.216),(x,2.921,1.287),.087,.071,9,caps=True)
        m.branch(WOOD,(x,1.711,-1.116),(x,2.701,.127),.046,.052,7)
        for j in range(4):
            x1=s*(2.161+.027*sin(j*2.181))
            z1=-1.047+.451*j
            m.branch(TIMBER,(x1,.061,z1),(x1,1.632,z1),.037,.034,6)
        for j in range(11):
            y=.076+j*.133
            def edge(u,v):
                return s*(2.135+.046*cos(12.6*u+j*pi)), y+.152*v-.032*u, -1.184+1.838*u
            cloth(m,HIDE if j%4 else TIMBER,9,1,edge,shade=(.69,.84,1.,.79))
        # Two independent linens weighted at their low points.
        def blind(u,v):
            return s*(2.087-.871*u*(1.-.442*sin(4.*v))),2.733-v*(2.593+.086*cos(7.*u)),1.133+.094*sin(15.*u+.721*v)+.063*v
        cloth(m,HEM,13,8,blind)
        for j in range(2):
            y=1.514+.061*j
            m.branch(GOLD,(s*1.561,y,1.343),(s*2.169,y+.124,1.224),.018,.017,6)
    for z,y in ((-1.116,2.281),(1.171,2.859)):
        m.branch(WOOD,(-2.293,y,z),(2.293,y,z),.087,.086,10,caps=True)
    for j in range(16):
        x=(j-7.5)*.269
        m.branch(TIMBER,(x,-.086,-1.102),(x,1.299+.088*sin(j*2.41),-1.102),.077,.069,7,caps=True)
    for i in range(8):
        y=.146*i+.079
        def screen(u,v):
            return 4.31*(u-.5), y+.137*v, -1.097+.093*cos(pi*(u*16.+i))
        cloth(m,HIDE,25,1,screen,shade=(.601,.816,.971,.821))
    for i in range(3):
        def roof(u,v):
            return (i-1+u-.5)*1.486, 2.361+.681*v-.151*sin(pi*v)+.041*cos(15.611*u), -1.296+2.713*v
        cloth(m,TEAL if i==1 else RUSH,11,8,roof)
    for i in range(14):
        x=(i-7.)*.316
        def hem(u,v):
            return x+.316*u,2.994-.219*v+.073*v*cos(tau*u),1.414+.023*sin(pi*u)+.071*v
        cloth(m,HEM if i%2 else RUSH,4,2,hem)
    # A raised sleeping platform, bolster and storage box under the broad roof.
    m.box(TIMBER,(-.631,.211,-.136),(2.49,.192,1.137),bevel=.076)
    for s in (-1.,1.):
        for t in (-1.,1.):
            m.profile(WOOD,-.631+1.057*s,-.136+.443*t,[(-.031,.11),(.194,.095)],8)
    m.box(TEAL,(-.631,.348,-.136),(2.418,.111,1.091),bevel=.049)
    m.branch(HEM,(-1.591,.53,-.612),(-1.591,.53,.348),.154,.151,12,caps=True)
    for z in (-.481,.253):
        m.branch(BRONZE,(-1.591,.53,z-.032),(-1.591,.53,z+.032),.159,.159,12)
    m.box(WOOD,(1.318,.291,-.386),(1.021,.591,.867),bevel=.036)
    m.box(PLATE,(1.318,.58,-.386),(1.11,.097,.897),bevel=.026)
    for x in (1.038,1.597):m.box(BRONZE,(x,.292,.043),(.071,.57,.036))
    return m


def crossing_shade():
    m=Part()
    rectangle(m,.0,.0,.0,2.261,1.271,.497,.613)
    rectangle(m,.0,2.411,.0,2.116,1.127,.361,.463)
    for s in (-1,1):
        for d in (-1,1):trunk(m,(s*2.118,.0,d*1.13),(s*2.118,2.611,d*1.13),.13,.381)
    return m


def parts():
    return {"WestStand":stand(),"WestRushes":rushes(),"WestCot":crossbar(),"WestCotShade":crossing_shade()}


def boulder(seed):
    """A closed volume carried overhead. Never expose the hollow base
    used for buried rocks when the path turns up or the stone tumbles."""
    rng=Random(43021+seed*17)
    m=Part()
    n=13
    plan=[]
    for i in range(n):
        a=tau*(i+rng.uniform(-.19,.21))/n
        plan.append((.516*sin(a),.479*cos(a),rng.uniform(.83,1.03),rng.uniform(-.033,.041)))
    prev=[]
    faces=[CINDER,GRANITE,RUST]
    dye=[GRANITE,RUST,CINDER][seed]
    for j,(h,s,light) in enumerate([
            (-.467,.49,.713),(-.351,.851,.714),(-.114,.982,.78),(.023,.937,.716),
            (.112,.968,.881),(.31,.803,.9),(.454,.57,1.)]):
        row=[]
        for i,(x,z,r,scar) in enumerate(plan):
            k=r*s+rng.uniform(-.06,.04)
            row.append((x*k+h*.117,h+scar+.044*z,z*k-.123*h))
        if prev:
            for i in range(n):
                a,b,c,d=prev[i-1],prev[i],row[i],row[i-1]
                dye_here=tint(dye,.954+rng.uniform(-.044,.091))
                if j==3 and i in (1,2,3,4,5,6):dye_here=faces[seed]
                m.face(dye_here,[a,b,c],shade=(last,last,light))
                m.face(dye_here,[a,c,d],shade=(last,light,light))
        else:
            for i in range(n):m.face(dye,[(-.109,-.496,.0),row[i],row[i-1]])
        prev,last=row,light
    for i in range(n):m.face(dye,[(.081,.49,.019),row[i-1],row[i]])
    return m


def landmark(choice):
    """Five different cover shapes, each shallow enough to leave its
    approach, pickup mark and exit completely clear."""
    rng=Random(13271+214*choice)
    m=Part()
    if choice==0:
        slabs(m,rng,(-.139,-.019,.0),.683,.941,.323,.12,GRANITE)
        slabs(m,rng,(.513,-.016,.057),.338,.569,.311,-.03,CINDER)
    elif choice==1:
        # A dry, partly buried culvert. Model the throat, arch stones
        # and splintered threshold from both sides of the low wall.
        for x in (-.617,.617):
            m.box(MORTAR,(x,.219,.0),(.583,.461,.673),bevel=.041)
            m.box(RUST,(x,.492,.0),(.592,.111,.691),bevel=.041)
        m.box(MORTAR,(.0,.69,.0),(1.824,.341,.619),bevel=.051)
        segments=13
        for j in range(segments):
            p,q=pi*(j+.007)/segments,pi*(j+.993)/segments
            def rib(a,r,z):
                return r*cos(a),.176+.939*r*sin(a),z
            a,b,c,d=[rib(t,r,.341) for t,r in [(p,.311),(p,.494),(q,.494),(q,.311)]]
            delta=(.0,.0,-.691)
            e,f,g,h=[add(t,delta) for t in (a,b,c,d)]
            pigment=tint(CLAY,.821+.21*cos(j*2.103))
            m.face(pigment,[a,b,c,d])
            m.face(pigment,[e,h,g,f])
            m.face(CINDER,[a,d,h,e])
            m.face(pigment,[b,f,g,c])
            if j>1 and j<11:
                # Spandrel behind the key stones. The throat stays open.
                u,v=rib(p,.351,.294),rib(q,.351,.294)
                pts=[u,(u[0],.72,u[2]),(v[0],.72,v[2]),v]
                m.face(MORTAR,pts)
                m.face(MORTAR,[add(t,(.0,.0,-.588)) for t in pts],reverse=True)
        for j in range(5):
            m.box(CLAY,((j-2)*.371,.798,.001),(.369,.167+.044*cos(j*2.321),.71),bevel=.021)
    elif choice==2:
        for j in range(4):
            for k in range(2 if j==3 else 4):
                x=(k-1.5)*.421+.041*sin(j*3.137+k)
                stone=tint(RUST if j%2 else GRANITE,.937+rng.uniform(-.096,.1))
                with m.place((x,.067+.219*j,.0),.059*cos(j*1.193+k)):
                    m.box(stone,(.0,.0,.0),(.433,.233,.597),bevel=.031)
        for x in (-.821,.827):
            m.branch(TIMBER,(x,-.057,.279),(x,.571,.28),.076,.066,8,caps=True)
    elif choice==3:
        for i in range(7):
            x=(i-3)*.219
            tip=.871-.074*i+.173*sin(4.392*i)
            m.box(TIMBER,(x,.43*tip,-.016),(.218,tip,.141),bevel=.016)
            a=(x-.08,.92*tip,.0)
            for j in range(3):
                p=add(a,(.069*j,.0,.0))
                q=add(p,(-.017,rng.uniform(.059,.148),-.011))
                m.branch(HIDE,p,q,.041,.006,4)
        for y in (.117,.407):
            m.branch(IRON,(-.891,y+.148,.113),(.891,y,.111),.076,.071,7,caps=True)
            for j in range(5):
                boss(m,BRONZE,(-.721+j*.357,y+.125-.031*j,.166),(.043,.049,.026),7)
        for s in (-1,1):
            x=.857*s
            m.branch(WOOD,(x,-.081,.0),(x,.934-.137*s,.0),.089,.091,9,caps=True)
            m.profile(BRONZE,x,.0,[(.723-.134*s,.101),(.817-.134*s,.108)],10)
    else:
        for x in (-.418,.426):
            m.branch(TIMBER,(x,-.041,.0),(x,.648,.0),.093,.087,7,caps=True)
            for j in range(4):
                y=.381+.053*j
                m.profile(CORD,x,.0,[(y,.112),(y+.042,.118)],9)
            m.profile(GOLD,x,.0,[(.591,.113),(.663,.111),(.733,.069)],8,caps=True)
        for j in range(3):
            m.branch(HIDE,(-.581,.149+j*.169,.131),(.573,.173+j*.169,.137),.091,.084,7,caps=True)
    for j in range(9):
        x=rng.uniform(-.871,.872)
        if choice==1 and abs(x)<.321:continue
        r=rng.uniform(.054,.147)
        chipped(m,rng,(x,.01,.256),r,r*.874,r*.716,CLAY if j%2 else GRANITE)
    return m


def spoil():
    """Rubble from the fallen exterior works, outside the rescue lane."""
    m=Part()
    rng=Random(681)
    for x,z,w,h,d in [(-.383,-.109,.743,.738,.557),(.484,.069,.614,.48,.534),(.971,.387,.411,.309,.349)]:
        slabs(m,rng,(x,-.086,z),w,h,d,.341*x,GRANITE if x<.0 else CINDER)
    for j in range(17):
        x=-1.211+j*.159
        r=rng.uniform(.071,.253)
        chipped(m,rng,(x,-.013,rng.uniform(.314,.685)),r,r*.942,r*.731,CLAY if j%3 else GRANITE)
    return m


def stones():
    return {"WestStone":boulder(0),"WestOcher":boulder(1),"WestChip":boulder(2),
            "WestSpoil":spoil(), "WestBoulder":landmark(0), "WestCulvert":landmark(1),
            "WestWall":landmark(2),"WestGate":landmark(3),"WestCauseway":landmark(4)}
