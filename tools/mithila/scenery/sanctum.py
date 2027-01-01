"""The forest teachers' dwellings at Siddhashrama and Gautama's clearing.

Both keep the original stepped circular footprint. The entry of the
reunion hut is on the south side, with the screen set back far enough
for an actual shadow behind the reed curtain.
"""
from math import cos, sin, pi, tau
from random import Random

from mesh import Part, tint
from ashram import jar, petal, CLAY, CHALK, BRICK, LATERITE, CORD, FERN
from rivers import binding, creel, CANE, WOOD, OAK
from forestpass import blade, sprout

RUSH = ("ceb379", 3)
RAFFIA = ("926439", 3)
DYE = ("843832", 6)
TERRACOTTA = ("ba6338", 0)
REED = ("d49651", 3)
ROPE = ("edc17e", 0)
JADE = ("376967", 0)
PLASTER = ("e0ba85", 0)


def inner_wall(m):
    # The east window lights the back of the vestibule. Strands of cane,
    # a shelf and the vessels in front create parallax through the door.
    m.box(("966346", 0),(0,1.176,.751),(2.711,2.115,.236),upper=1.41,lower=.64)
    m.box(("ffce81", 9),(.193,1.328,.891),(1.081,.687,.047))
    for n in range(11):
        x = .193+(n-5)*.101
        m.box(CANE,(x,1.328,.943),(.031,.702,.044))
    for y in (.961,1.176,1.541,1.677):
        m.box(OAK,(.193,y,.974),(1.177,.051,.067))
    for s in (-1,1):
        x = .193+s*.555
        m.box(WOOD,(x,1.328,.977),(.052,.766,.096))
        m.box(OAK,(s*.984,.431,1.198),(.093,.399,.281))
    m.box(REED,(0,.621,1.228),(2.162,.131,.396),bevel=.057)
    jar(m,(-.657,.692,1.267),.864,PLASTER)
    jar(m,(-.356,.692,1.187),.617,LATERITE)
    jar(m,(.729,.69,1.23),1.067,CORD)
    for j in range(9):
        m.box(tint(REED,.941-.123*(j%2)),(0,.277,1.063+j*.089),(1.916,.054,.091))
    for s in (-1,1):
        m.box(LATERITE,(s*.741,.307,1.438),(.034,.01,.786))
        m.box(RUSH,(s*.812,.306,1.438),(.046,.014,.786))


def shell(m, pale):
    # A timber frame with sun-dried plaster between the uprights.
    color = PLASTER if pale else CLAY
    paint = LATERITE if pale else JADE
    for j in range(3,27):
        a = (j+.5)*tau/30
        with m.place(yaw=a):
            mat = tint(color,.962+.043*sin(1.477*j))
            m.box(mat, (0,1.213,1.966), (.434,2.206,.219), lower=.57, upper=.821)
            m.box(paint,(0,.564,2.084),(.441,.329,.041))
            for y in (.435,.701):
                m.box(CHALK,(0,y,2.112),(.444,.024,.023))
            for side in (-1,1):
                with m.place((side*.102,.485,2.127)):
                    for sign in (-1,1):
                        petal(m,(0,0,0),sign*.66,.129,.023,CHALK)
                    petal(m,(0,0,0),0,.163,.026,CHALK)
            x = -.211
            if j%2==0 or j==3:
                m.branch(WOOD,(x,.074,2.098),(x,2.421,2.073),.056,.052,8)
                for y in (.163,1.928):
                    binding(m,x,2.096,y,.064,2)
            for y in (1.951,2.053):
                m.box(OAK,(0,y,2.103),(.481,.063,.076))
    # Shade the interior of the arch, leaving the entrance itself open.
    inner_wall(m)
    m.profile(BRICK,0,0,[(-.071,2.318),(.138,2.274),(.254,2.102)],32,caps=True)
    for i in range(2):
        m.box(tint(CLAY,.761+.123*i),(0,.057+.11*i,2.113-.322*i),
              (2.28-.247*i,.143,1.017), bevel=.193)
    for s in (-1,1):
        x=s*1.171
        m.box(OAK,(x,1.228,1.81),(.249,2.278,.202),bevel=.037)
        m.box(paint,(x,1.221,1.928),(.148,2.144,.061))
        for y in (.316,.409,1.817,1.93):
            m.box(CORD,(x,y,1.932),(.249,.041,.102))
        # Pleats gather to the jambs at waist height.
        for j in range(7):
            def fold(n,k):
                t=n/7
                width=(.531,.279,.426,.814)[k]
                z=1.866+.067*cos(pi*n)-.387*(k==1)
                return s*(1.106-width*t), (.267,.976,1.714,2.182)[k], z
            for k in range(3):
                points=[fold(j,k),fold(j+1,k),fold(j+1,k+1),fold(j,k+1)]
                mat = DYE if j!=6 else ROPE
                m.face(mat,points,reverse=s>0,shade=(.527,.81,.917,.614))
        m.branch(CANE,(s*.727,1.018,1.501),(s*1.132,.975,1.589),.022,sides=6)
    m.box(WOOD,(0,2.109,1.841),(2.684,.183,.257))
    m.box(CORD,(0,2.143,1.989),(2.554,.042,.059))
    for j in range(17):
        x=(j-8)*.149
        y=2.057-.128*(1-(j-8)**2/64)
        m.branch(CANE,(x,2.057,1.974),(x,y,2.046),.014,.008,5)
        blade(m,(x,y,2.044),(.073,-.307+.083*cos(3.13*j),.103),
              (.056,.013,.0),.023,FERN)


def eave(m, pale):
    rng = Random(81 if pale else 90)
    # Overlapping radial bundles have an uneven lip and matted undersides.
    # Ring UVs run along the fibres rather than projecting across the lid.
    count = 43
    for k in range(5):
        start = 2.298+k*.246
        width = 2.904-k*.48
        phase = .61*k
        def sample(i):
            a=(i+phase)*tau/count
            dz=.039*sin(i*4.015+k)-.037*cos(i*7.718)
            p=width+.053*cos(i*2.87+k)+dz*.53
            h=start+dz
            t=width-.789
            return ((p*sin(a),h,p*cos(a)), (t*sin(a),start+.434,t*cos(a)),
                    ((p-.069)*sin(a),h-.169,(p-.069)*cos(a)))
        for j in range(count):
            f, u, a = sample(j)
            g, v, b = sample((j+1)%count)
            col = tint(RUSH if pale else REED,.903+.126*cos(j*1.641+k)+.064*cos(j*2.872))
            m.face(col,[f,g,v,u],((0,1),(.233,1),(.233,0),(0,0)),shade=(.95,.868,.617,.57))
            m.face(RAFFIA,[a,b,g,f],shade=(.523,.439,.864,.967))
            m.face(tint(RAFFIA,.55),[a,b,v,u],reverse=True)
            for i in range(3 if k==0 else 1):
                mix=(i+.219)/3 if k==0 else .482
                x,y,z=[f[v]+mix*(g[v]-f[v]) for v in range(3)]
                amount=.224/width
                m.branch(col,(x,y-rng.uniform(.059,.213),z),
                         (x*(1.-amount),y+.107,z*(1.-amount)),.013,.031,4)
    m.profile(RAFFIA,0,0,[(3.512,.573),(3.824,.136),(3.991,.071)],18,caps=True)
    binding(m,0,0,3.721,.261,2)
    m.profile(OAK,0,0,[(2.193,2.16),(2.462,2.221)],32,caps=True)
    for j in range(18):
        with m.place(yaw=tau*j/18):
            m.branch(OAK,(0,2.214,2.014),(0,2.123,2.774),.064,.054,7,caps=True)


def hut():
    m=Part()
    shell(m,True)
    eave(m,True)
    rng=Random(94)
    for s in (-1,1):
        x=s*1.713
        z=1.996
        m.profile(BRICK,x,z,[(-.041,.216),(.183,.217),(.271,.133)],9,caps=True)
        m.branch(OAK,(x,.168,z),(x,2.251,z),.113,.084,9)
        for y in (.298,1.866,2.063):
            binding(m,x,z,y,.123)
        m.branch(WOOD,(x,1.713,z),(s*1.21,2.169,z),.053,.064,7)
        jar(m,(s*1.264,.0,2.301),1.37 if s<0 else .981,TERRACOTTA)
        sprout(m,rng,(s*2.123,-.08,1.424),1.3)
        sprout(m,rng,(s*2.256,-.073,.679),1.23)
    creel(m,(-1.773,0,2.462),.623)
    return m

def shade():
    """A shaded area outside the retreat where travellers take their water."""
    m=Part()
    for s in (-1,1):
        x=s*1.559
        for z in (2.73,4.101):
            m.branch(WOOD,(x,-.044,z),(x,2.519-.147*(z-2.73),z),.077,.062,9,caps=True)
            for y in (.154,1.74,2.178):
                binding(m,x,z,y,.087)
            m.branch(OAK,(x,1.81,z),(x*.72,2.079,z),.049,.041)
        m.branch(OAK,(x,2.34,2.042),(x,2.048,4.331),.074,.063)
        m.box(CLAY,(x*.95,.137,3.29),(.495,.313,2.183),bevel=.108)
        m.box(LATERITE,(x*.95,.234,3.29),(.514,.069,2.199),bevel=.106)
        m.box(ROPE,(x*.95,.279,3.29),(.504,.024,2.193),bevel=.108)
    m.branch(CANE,(-1.773,2.088,4.129),(1.773,2.088,4.129),.061,sides=8,caps=True)
    for i in range(24):
        x0=(i-12)*.157
        x1=x0+.163
        tone=tint(RUSH,.837+.159*sin(i*3.71))
        for k in range(4):
            z=3.928-.594*k
            y=2.146+.072*k
            a=(x0,y+.128,z-.711)
            b=(x1,y+.11,z-.711)
            c=(x1,y-.023,z+.269)
            d=(x0,y+.018,z+.228)
            m.face(tone,[d,c,b,a],shade=(.833,.914,.54,.527))
            m.face(tint(RAFFIA,.76),[d,c,b,a],reverse=True)
        m.branch(REED,(x0,2.161,4.173),(x1,1.959+.053*sin(i*1.87),4.27),.041,.077,4)
    for i in range(4):
        s = -1 if i<2 else 1
        jar(m,(s*1.401,.294,2.827+.427*(i%2)),.947,PLASTER if i%2 else BRICK)
    return m


def sanctuary():
    return {"LeafHouse":hut()}


def hermitage():
    return {"ShelterPorch":shade()}
