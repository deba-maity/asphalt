"""Ground-level gates to Kishkindha, used by both brothers and Tara.

The first and second duels, the warning and the return after the rains
share this open passage. They see different sides of the same reliefs.
Posts stand outside a clear opening and project no spikes into the lane.
"""
from math import sin, cos, tau, pi
from mesh import Part, add, mul, tint
from palace import (BRONZE, CREAM, FRIEZE, GOLD, ROSE, SHADE, WOOD,
                    arch, bracket, flower, urn)
from contact import contact, trunk
from regalia import drop

TEAL = ('267064',5)
JADE = ('125148',5)
COPPER = ('cb7143',5)
PINK = ('c88768',0)
RUST = ('a4462d',0)
LACQUER = ('892e24',5)
OCHRE = ('c87b47',0)


def glass(m, at, rise, width, ink):
    """A lozenge of polished stone in a drawn brass collar."""
    with m.place(at):
        last = []
        for radius,z,paint in [(1.046,-.034,BRONZE),(1.,.014,GOLD),(.819,.019,GOLD),
                               (.786,.034,ink),(.513,.066,ink)]:
            row = [(radius*width*sin(tau*i/8),radius*rise*cos(tau*i/8),z) for i in range(8)]
            if last:
                for k in range(8):
                    m.face(paint,(last[k-1],row[k-1],row[k],last[k]),shade=(.76,1.,.91,.812))
            last = row
        for k in range(8):
            m.face(ink,[(0,0,.071),last[k],last[k-1]])


def post():
    m = Part()
    m.box(PINK,(0,.064,0),(1.224,.354,1.224),bevel=.155)
    m.box(FRIEZE,(0,.319,0),(1.161,.187,1.161),repeat=2,bevel=.141)
    m.profile(ROSE,0,0,[(.368,.604),(.423,.647),(.548,.536),(.607,.526),(.661,.592)],12)
    m.profile(GOLD,0,0,[(.444,.636),(.493,.618),(.522,.571)],12)
    # Fluting breaks the highlight even in the front-on portrait.
    m.profile(LACQUER,0,0,[(.607,.492),(.833,.479),(1.402,.396),
              (2.613,.365),(3.061,.377),(3.371,.437)],32,flutes=.076)
    m.profile(BRONZE,0,0,[(.609,.596),(.663,.619),(.769,.573),(.863,.482)],16,caps=True)
    m.profile(BRONZE,0,0,[(3.143,.408),(3.411,.547),(3.537,.619),(3.782,.571)],16,caps=True)
    for y,r in [(.687,.625),(.991,.482),(1.067,.472),(1.747,.412),
                (2.697,.413),(2.761,.424),(3.167,.449),(3.523,.621)]:
        m.profile(GOLD,0,0,[(y-.029,r-.041),(y,r),(y+.047,r*.992),(y+.062,r-.017)],16)
    for i in range(12):
        with m.place(yaw=tau*i/12):
            m.branch(GOLD,(0,1.109,.458),(0,1.241,.429),.016,.024,4)
            glass(m,(0,1.319,.431),.142,.062,TEAL if i%2==0 else COPPER)
            m.branch(BRONZE,(0,1.459,.396),(0,1.752,.394),.021,.011,4)
            m.branch(GOLD,(0,2.828,.397),(0,3.081,.411),.023,.047,5)
            for sign in (-1,1):
                m.branch(GOLD,(0,2.823,.381),(.089*sign,2.979,.373),.013,.014,4)
                m.branch(GOLD,(.089*sign,2.979,.373),(0,3.129,.41),.016,.018,4)
    m.box(FRIEZE,(0,3.796,0),(1.163,.239,1.163),repeat=2,bevel=.086)
    m.box(OCHRE,(0,3.991,0),(1.273,.184,1.276),bevel=.073)
    return m


def projecting_eaves(m, width, depth, base, rise, paint):
    """A low hipped roof with a swept eave, rows of clay tiles and
    metal-clad hip rafters. The ridge runs across the whole gateway."""
    def corner(i,t):
        x = width*.5-depth*.379*t
        z = depth*.5*(1.-.908*t)
        y = base+rise*(.54*t+.46*t*t)
        return (x if i in [0,3] else -x,y,z if i<2 else -z)
    for i in range(4):
        at = corner(i,0.)
        end = corner((i+1)%4,0.)
        m.branch(BRONZE,at,end,.077,.077,8)
        m.branch(GOLD,add(at,(0,.068,0)),add(end,(0,.068,0)),.033,.037,6)
        for j in range(8):
            a,b = j/8,(j+1)/8
            p,q = corner(i,a),corner((i+1)%4,a)
            r,s = corner(i,b),corner((i+1)%4,b)
            m.face(tint(paint,.931+.143*sin(1.789*j)),[q,p,r,s],shade=(.719,.746,1.083,1.041))
            m.branch(GOLD,p,r,.064,.053,6)
            if j:
                m.branch(tint(BRONZE,.846),p,q,.026,.024,5)
        if i in (0,2):
            for j in range(1,19):
                t = j/19
                a = add(mul(at,t),mul(end,1.-t))
                b = add(mul(corner(i,.507),t),mul(corner((i+1)%4,.507),1.-t))
                c = add(mul(corner(i,1.),t),mul(corner((i+1)%4,1.),1.-t))
                for p,q in [(a,b),(b,c)]:m.branch(BRONZE,p,q,.029,.026,4)
    m.face(BRONZE,[corner(i,1.) for i in range(4)],reverse=True)
    m.box(WOOD,(0,base-.092,0),(width-.127,.19,depth-.128),bevel=.078)
    run = width-.748*depth
    m.box(GOLD,(0,base+rise,0),(run+.091,.148,.45),bevel=.073)
    for direction in (-1,0,1):urn(m,direction*run*.477,base+rise+.023,0,.631 if direction else .913)


def screen():
    """An open post-and-screen wall to either side of the central arch."""
    m = Part()
    m.box(ROSE,(0,.285,0),(5.381,.794,1.028),bevel=.163)
    m.box(PINK,(0,.126,0),(5.641,.32,1.217),bevel=.103)
    m.box(BRONZE,(0,.314,0),(5.597,.076,1.18),bevel=.057)
    m.box(FRIEZE,(0,.693,0),(5.467,.274,1.11),repeat=7,bevel=.083)
    m.box(PINK,(0,.887,0),(5.565,.141,1.22),bevel=.057)
    for i in range(5):
        x = (i-2)*1.273
        m.profile(ROSE,x,0,[(.841,.32),(1.044,.356),(1.266,.227),
                          (2.738,.187),(3.092,.284),(3.281,.36)],8,flutes=.089)
        for y,r in [(1.227,.28),(2.71,.206)]:
            m.profile(GOLD,x,0,[(y,r),(y+.071,r*1.083)],8)
        if i==4:continue
        with m.place((x+.6365,.0,.0)):
            arch(m,1.234,2.397,.73,.323,ROSE,3)
            for j in range(4):
                h = .987+.36*j
                for k in range(3):
                    u = -.28+.28*k
                    for sign in (-1,1):
                        m.branch(WOOD,(u-sign*.14,h,.0),(u+sign*.14,h+.36,.0),.031,.027,4)
                    if j%2==1:m.branch(GOLD,(u,h+.18,-.071),(u,h+.18,.056),.061,.061,6,caps=True)
            for sign in (-1,1):
                with m.place((.0,2.967,.174*sign),yaw=pi if sign==-1 else 0.):
                    flower(m,(0,.139,.0),.164,7)
    m.box(ROSE,(0,3.303,0),(5.837,.266,.934),bevel=.06)
    for x in (-2.,0.,2.):
        m.branch(WOOD,(x,2.976,.0),(x,3.533,.891),.093,.13,6)
    projecting_eaves(m,5.931,2.281,3.574,.991,TEAL)
    for side in (-1,1):
        # Knotted forest leaves at the entrances. These have a different
        # silhouette from Ayodhya's solid gold ribbons.
        with m.place((0.,.0,.0),pi if side<0 else .0):
            for n in range(2):
                last = None
                for i in range(29):
                    t = i/28
                    x = -2.546+(n+t)*2.546
                    h = 3.353-.51*sin(pi*t)**.87
                    p = (x,h,.582+.043*sin(n*2.12+t*3.17))
                    if last:
                        m.branch(('88432f',3),last,p,.019,.018,4)
                    last = p
                    lean = .067*sin(1.261*i)
                    mid = add(p,(lean*.41,-.113,.039))
                    end = add(p,(lean,-.231+.051*cos(i*2.017),.016))
                    paint = ('627537',8) if i%3 else ('a0a346',8)
                    for direction in (-1,1):
                        edge = add(mid,(.057*direction,.006,-.029))
                        m.face(paint,(p,mid,edge),reverse=direction<0)
                        m.face(paint,(mid,end,edge),reverse=direction<0)
                    if not i%2:
                        m.branch(('eea036',0) if i%6 else ('df582a',0),
                                 offset(p,-.037),offset(p,.064),.064,.049,5,caps=True)
    return m


def offset(p,z):
    return p[0],p[1],p[2]+z


def lintel():
    m = Part()
    # The doubled colonnade leaves a real space under the timber ceiling.
    for x in (-2.49,2.49):
        m.box(WOOD,(x,3.993,-1.427),(.521,.249,3.18))
        for z in (.0,-2.854):
            with m.place((x,.0,z),pi if z<0 else 0.):
                bracket(m,.0,2.842,.124,1.176,.927,BRONZE)
                m.branch(WOOD,(0,3.356,.233),(0,4.334,.918),.127,.148,7)
                flower(m,(0.,3.86,1.012),.291,8)
    for z in (0.,-2.854):
        with m.place((0.,.0,z),pi if z<0 else 0.):
            arch(m,4.893,2.879,1.161,.432,OCHRE,7)
            m.box(FRIEZE,(0,4.177,.0),(6.119,.317,.931),repeat=8,bevel=.047)
            m.box(GOLD,(0,4.331,.0),(6.171,.086,.984))
            n = 26
            previous = None
            for j in range(n+1):
                t = j/n
                u = (2.*t-1.)*2.331
                h = 4.047-.716*abs(cos(t*pi))**2
                point = (u,h,.462)
                if previous is not None:
                    m.branch(BRONZE,previous,point,.032,.038,5)
                previous = point
                if j%4==1 and abs(u)>1.17:
                    drop(m,u,h,.462,.117,.098)
            # The central lotus sits inside a curl of hammered copper.
            flower(m,(0.,4.175,.519),.413,11)
            for side in (-1,1):
                for j in range(2):
                    u = (1.434+.632*j)*side
                    glass(m,(u,4.2,.465),.139,.121,JADE)
    for j in range(9):
        u = .71*(j-4)
        m.box(WOOD,(u,4.112,-1.427),(.197,.25,4.01),bevel=.032)
    m.box(SHADE,(0,4.348,-1.427),(6.656,.351,4.351),bevel=.166)
    m.box(FRIEZE,(0,4.54,-1.427),(6.797,.226,4.444),repeat=11,bevel=.091)
    with m.place((.0,.0,-1.427)):
        projecting_eaves(m,7.35,5.204,4.77,1.738,COPPER)
    return m


def stair():
    """Axial granite stair behind the gate, out of both fighting circles."""
    m = Part()
    # Flush sandstone threshold. Brass fasteners pick out both edges.
    m.box(ROSE,(0.,-.091,-1.091),(5.918,.181,4.979),bevel=.144)
    for j in range(6):
        for k in range(7):
            x,z = (k-3)*.821,.974-.791*j
            paint = tint(PINK if k in [0,6] else OCHRE,.986+.089*cos(2.319*j+3.08*k))
            m.box(paint,(x,-.074,z),(.812,.153,.781))
        for side in (-1,1):
            m.profile(BRONZE,side*1.963,z,[(-.041,.084),(.003,.078)],8,caps=True)
    for side in (-1,1):
        m.box(JADE,(1.851*side,-.016,-.982),(.111,.038,4.734))
        m.box(GOLD,(1.763*side,-.023,-.982),(.029,.053,4.734))
    for i in range(11):
        y,z = .16*(i+1), -3.412-.327*i
        m.box(tint(PINK,.93+.093*sin(1.53*i)),(0.,y*.5-.037,z),
              (4.738,y+.074,.366),bevel=.036)
        m.box(OCHRE,(0.,y-.044,z+.171),(4.711,.069,.078))
        for side in (-1,1):
            x = side*2.513
            m.box(ROSE,(x,.5*y+.081,z),(.39,y+.216,.356),bevel=.022)
            if i%3==1:
                m.profile(FRIEZE,x,z,[(y+.174,.127),(y+.421,.171)],8)
                urn(m,x,y+.417,z,.546,True)
    m.box(ROSE,(0,.797,-8.331),(6.841,1.921,3.437),bevel=.283)
    m.box(CREAM,(0,1.774,-8.331),(6.919,.116,3.521),bevel=.161)
    # Twin timber doors at the head of the flight. The red half-posts
    # continue the colour of the front arcade into the shaded opening.
    with m.place((0.,1.826,-7.934)):
        m.box(SHADE,(0.,1.487,-.178),(3.294,2.997,.476),bevel=.091)
        for side in (-1,1):
            m.box(LACQUER,(side*1.429,1.473,.183),(.262,2.931,.348),bevel=.047)
            for j in range(5):
                x = side*(.135+.251*j)
                m.box(tint(WOOD,1.317+.133*cos(j*2.414)),(x,1.341,.091),(.244,2.691,.137))
                for y in (.341,.99,1.931,2.443):
                    m.branch(BRONZE,(x,y,.187),(x,y,.229),.057,.042,6,caps=True)
            for y in (.341,.99,1.931,2.443):
                m.box(COPPER,(side*.641,y,.164),(1.297,.083,.047))
            flower(m,(side*.633,1.477,.183),.321,9)
        m.box(FRIEZE,(.0,2.736,.264),(3.354,.269,.511),repeat=6)
        m.box(GOLD,(.0,2.926,.293),(3.577,.114,.579))
    for side in (-1,1):
        x = 3.621*side
        m.profile(ROSE,x,-4.947,[(-.149,1.023),(.521,1.176),(1.641,.79),(2.004,.66)],8,caps=True)
        m.profile(FRIEZE,x,-4.947,[(1.621,.938),(1.988,.973)],8)
        m.profile(GOLD,x,-4.947,[(1.968,1.),(2.041,.941)],8)
        m.profile(JADE,x,-4.947,[(2.,.761),(2.149,.727),(2.41,.511)],8)
        urn(m,x,2.411,-4.947,.997)
    return m


def skirt():
    m = Part()
    contact(m,(.0,.0,-1.527),(7.66,4.346),.348,count=26,solid=.37)
    contact(m,(.0,3.726,-1.527),(6.843,4.347),.265,count=21,solid=.46)
    contact(m,(.0,.0,-6.237),(6.242,4.031),.367,count=18,solid=.36)
    for sign in (-1,1):
        for z in (.0,-2.854):
            p = (2.49*sign,0.,z)
            contact(m,p,(1.714,1.583),.914,solid=.367)
            trunk(m,p,add(p,(.0,4.134,.0)),.639,.648)
        for j in range(3):
            contact(m,(sign*(3.447+1.885*j),.0,-.37-.329*j),(2.024,1.943),.653)
    return m


def parts():
    return dict(KishkindhaPier=post(), KishkindhaWall=screen(),
                KishkindhaVault=lintel(), KishkindhaStair=stair(), KishkindhaShade=skirt())
