"""The pilgrims' orchard and irrigation garden outside Bharadvaja's cottage."""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, sub, tint, unit
from orchard import BARK, mango
from rivers import CANE, FIBRE, OAK, ROPE, WOOD, binding, creel, line, thatch, tuft
from village import earthenware, INDIGO, LIME, CLAY, IRON

EARTH = ('94623f', 0)
GRANITE = ('896d5a', 0)
DAMP = ('4b423c', 0)
LEAF = ('50803c', 8)
SAND = ('c6a25d', 0)
MARIGOLD = ('f09425', 0)
PETAL = ('fff1ce', 0)
GREEN = ('508940', 0)
WIRE = ('6a4428', 4)
BRASS = ('c08337', 4)


def leaf(m, p, angle, size, paint=LEAF):
    """A hanging leaf with a firm midrib and two cupped halves."""
    with m.place(p, yaw=angle, scale=size):
        for hand in (-1., 1.):
            side = (.068*hand, -.064, .167)
            root, mid, tip = (0,0,0), (0, -.029, .169), (.019, -.144, .344)
            for back in (False, True):
                m.face(paint, (root, side, mid), shade=(.538,.877,1.), reverse=back)
                m.face(paint, (mid, side, tip), shade=(1.,.877,1.098), reverse=back)


def flowering_rope(m, a, b, sag, count):
    start = a
    for j in range(1,count+1):
        t = j/count
        end = add(add(a, mul(sub(b,a), t)), (0., -4*t*(1.-t)*sag, .037*sin(8.*t)))
        m.branch(PETAL if j%5 else MARIGOLD, start, end, .039, .046, 5)
        if j%2:
            leaf(m, end, .561*sin(j*.779), .683+.214*cos(1.871*j))
        if j%5==0:
            root = add(end,(.0,-.119,.033))
            m.branch(MARIGOLD, end, root, .037, .064, 6, caps=True)
            m.branch(IRON, root, add(root, (.0,-.066,.066)), .062, .014, 6, caps=True)
        start = end


def sprig():
    """Compensate for the different trunk orientations. All three picking
    targets are 1.031 m to the +Z side of their trunk at a height of 1.39 m."""
    m = Part()
    a, b, c = (.0,1.529,.0), (-.087,1.741,.388), (.046,1.812,.731)
    d = (.0,1.697,1.031)
    for root, tip, r, s in [(a,b,.128,.079),(b,c,.081,.043),(c,d,.044,.022)]:
        m.branch(BARK, root, tip, r, s, 8)
    for k in range(6):
        root = c if k<3 else b
        tip = add(root, (.266*cos(k*2.37), .121*sin(k*8.726), .128+.079*cos(k*2.319)))
        m.branch(BARK, root, tip, .037, .011, 6)
        for j in (-1, 1):
            blade(m, tip, .974*j+.216*k, .858+.271*cos(6.911*k+2.613*j))
    for j in (-1,1):
        blade(m,d,1.642*j,.981)
    return m


def blade(m, root, heading, size):
    with m.place(root, heading, size):
        row = []
        for j in range(8):
            t = j/7
            p = (.042*sin(t*1.916), .064*sin(3.111*t)-.203*t*t, .377*t)
            radius = .007+.066*sin(3.139*t)
            ridge = .021*sin(3.14*t)
            section = [add(p, (-radius,-ridge,.0)), p, add(p, (radius,-ridge,-.012))]
            if row:
                for i in (0,1):
                    colour = ('6e993d',0) if i==0 else GREEN
                    for back in (False,True):
                        m.face(colour, (row[i], section[i], section[i+1], row[i+1]),
                               shade=(.833,.894,1.,.926),reverse=back)
                m.branch(('abc759',0),row[1],p,.003,.002,4)
            row = section


def ripe(m, scale, angle, paint):
    """The final handful uses smoother shoulders and a curved pointed
    cheek. Give the shader a continuous coordinate from stem to tip."""
    with m.place(scale=scale, yaw=angle):
        segments = 13
        row = []
        for j in range(12):
            a = .026+3.095*j/11
            t = .5-.5*cos(a)
            x = .063*t*t-.031*t
            radius = .083*sin(a)*(1.131-.371*t)
            y = -.204*t+.021*sin(a)
            section, normals = [], []
            for k in range(segments):
                b = tau*k/segments
                off = .801+.061*sin(2.*b)
                p = (x+radius*sin(b),y+radius*.217*sin(b),off*radius*cos(b))
                section.append(p)
                normals.append(unit((sin(a)*sin(b),cos(a)-.117*sin(a),sin(a)*cos(b)/off)))
            if row:
                for k in range(segments):
                    h = (k+1)%segments
                    u, v = k/segments, (k+1)/segments
                    m.face(paint, (row[k],section[k],section[h],row[h]),
                           uv=((u,prev),(u,t),(v,t),(v,prev)),
                           normals=(last[k],normals[k],normals[h],last[h]))
            row, last, prev = section, normals, t
        for k in range(segments):
            m.face(paint, ((.032,-.205,0.),row[k],row[k-1]), reverse=True)


def cluster():
    """Harvestable fruit. Keep all four stems on the disappearing prop
    and the structural bough on its own persistent mesh."""
    m = Part()
    top = (0.,.307,0.)
    for j, p in enumerate([(-.09,.147,.031),(.076,.087,.061),(.084,.225,-.084),(-.041,.138,-.129)]):
        with m.place(p):
            ripe(m,1.219-.058*j,j*2.59,("fca139" if j<3 else "d9ab43",13))
        m.branch(('6f7a30',0),top,p,.013,.008,6)
    blade(m, top, -2.529,.813)
    return m


def well():
    """Stone-lined opening and counterweighted well sweep. The pivot is
    above the fork, the rope and the bucket are concentric with the shaft."""
    m = Part()
    rng = Random(763)
    paint = [DAMP, GRANITE, ('af805c',0), ('856856',0)]
    for band in range(5):
        n = 19 if band<4 else 22
        y = -.083+band*.178
        for j in range(n):
            angle = (j+.5*(band%2))*tau/n
            if band >= 3 and sin(angle)<-.949 and abs(cos(angle))<.279:
                continue
            with m.place((0.,y,0.), angle):
                size = 1.019+rng.uniform(-.018,.019)
                lip = .197 if band==4 else .158
                m.box(tint(paint[rng.randrange(1,4)],rng.uniform(.841,1.126)),
                      (0,.087,size), (.39 if band<4 else .337,.182,2.*lip), bevel=.034)
    m.profile(DAMP,0,0,[(.713,.863),(.217,.841),(.088,.819)],36,caps=False)
    m.profile(('304a4d',0),0,0,[(.069,.889),(.112,.865)],39,caps=True)
    m.box(DAMP,(-1.067,.499,.0),(.429,.111,.381))
    m.branch(WIRE,(-.849,.673,.0),(-1.274,.641,.0),.109,.082,9,caps=True)
    # Fork, pivot and smooth hand-worn shaft.
    for z in (-.219,.219):
        m.branch(OAK,(1.493,-.194,z*1.38),(1.47,2.829,z),.133,.081,9,caps=True)
        for y in (.27,2.326):
            binding(m,1.47,z,y,.126,2)
        m.branch(WOOD,(1.463,1.444,z),(2.131,.0,z+.076),.071,.106,7,caps=True)
    m.branch(WIRE,(1.47,2.511,-.419),(1.47,2.511,.416),.093,.091,8,caps=True)
    m.branch(OAK,(-.03,3.068,.0),(3.709,1.671,.0),.068,.124,10,caps=True)
    m.branch(ROPE,(3.428,1.783,.0),(3.428,1.272,.0),.047,.047,7)
    m.profile(GRANITE,3.428,.0,[(.743,.194),(.779,.301),(1.271,.317),(1.371,.193)],8,caps=True)
    for j in range(3):
        m.profile(ROPE,3.428,.0,[(.834+j*.136,.321),(.874+j*.136,.321)],9)
    m.branch(ROPE,(-.03,3.087,.0),(.0,1.213,.0),.023,.019,6)
    # The pail is open at its mouth. Alternating wood slats wrap
    # two iron hoops and its brass carrying bail hangs from the rope.
    for j in range(14):
        with m.place(yaw=tau*j/14):
            m.box(OAK if j%3 else WOOD,(0.,.669,.28),(.127,.561,.049),bevel=.009)
    for y in (.428,.812,.926):
        m.profile(WIRE,0.,0.,[(y,.313),(y+.047,.313)],14)
    m.profile(WOOD,0.,0.,[(.379,.273),(.41,.27)],14,caps=True)
    for x in (-.302,.302):
        m.branch(BRASS,(x,.879,.0),(.0,1.226,.0),.028,.029,7)
    for x in (-1.232,1.209):
        m.branch(OAK,(x,-.1,-.632),(x,1.247,-.632),.093,.064,7,caps=True)
        binding(m,x,-.632,1.086,.076,2)
    flowering_rope(m,(-1.232,1.067,-.632),(1.209,1.067,-.632),.331,29)
    earthenware(m,(-1.253,.0,.713),1.12)
    earthenware(m,(-1.409,.0,.371),.791,True)
    earthenware(m,(1.176,.0,.893),1.323,True)
    return m


def rill():
    """Split bamboo takes water from the lip of the well along a slight
    fall to the herb beds. Keep the planting path between the two ends."""
    m = Part()
    def point(x, angle, r=.237):
        return x, .617+.033*x-r*cos(angle), r*sin(angle)
    for j in range(9):
        a = -.95+j*.218
        b = a+.218
        left, right = -2.848, 2.917
        for back in (True,False):
            m.face(tint(CANE,.837+.061*sin(j*2.36)),
                   [point(left,a),point(left,b),point(right,b),point(right,a)],reverse=back)
    for j in range(13):
        x = -2.568+.438*j
        for k in range(5):
            a = -.979+k*.397
            m.branch(FIBRE if j%4 else WOOD,point(x,a,.244),point(x,a+.397,.244),.014,sides=5)
    for x in (-2.436,-.577,1.837):
        for z in (-.173,.173):
            m.branch(OAK,(x,-.049,z),(x,.621+x*.033,z),.046,.034,7,caps=True)
            binding(m,x,z,.391+x*.033,.046,2)
        y = .345+x*.033
        m.branch(WOOD,(x,y,-.267),(x,y,.276),.036,sides=7)
    for j in range(6):
        a,b = j*.952-2.821,(j+1)*.952-2.821
        m.face(('628981',15),[(a,.437+.033*a,-.137),(a,.437+.033*a,.137),
                                (b,.437+.033*b,.137),(b,.437+.033*b,-.137)])
    # A stone catchpit with a tiled notch toward the lower beds.
    m.box(DAMP,(-2.999,.053,0.),(.842,.247,.827),bevel=.084)
    for s in (-1,1):
        m.box(GRANITE,(-2.999,.181,.368*s),(.847,.211,.119),bevel=.027)
        m.box(EARTH,(-2.999+.362*s,.181,.0),(.12,.211,.636),bevel=.027)
    m.box(('547876',15),(-2.999,.196,.0),(.618,.084,.618))
    m.branch(('628981',15),point(-2.801,.0,.181),(-2.872,.217,.0),.046,.049,6)
    return m


def nursery():
    m = Part()
    rng = Random(31376)
    for j in range(3):
        x = (j-1)*2.029
        m.box(EARTH,(x,.041,.0),(1.496,.238,2.41),upper=.739,bevel=.053)
        for s in (-1,1):
            z = s*1.261
            m.box(GRANITE,(x,.096,z),(1.736,.264,.146),bevel=.037)
            for k in (-1,0,1):
                m.box(tint(GRANITE,rng.uniform(.83,1.13)),
                      (x+.813*s,.118,k*.804),(.174,.225,.812),bevel=.042)
        for i in range(6):
            for k in range(4):
                p = (x+(k-1.5)*.337+rng.uniform(-.046,.05), .158,
                     (i-2.5)*.379+rng.uniform(-.06,.08))
                y = rng.uniform(.181,.425)
                tip = add(p,(.013,y,.031))
                m.branch(GREEN,p,tip,.014,.009,4)
                for t in range(5):
                    a = tau*t/5+t+j*.913
                    col = [LEAF,('91ad48',8),('568b48',8)][j]
                    leaf(m, add(p,(0,y*(t+2)/6,.0)),a,.72-.067*t,col)
                if (j+2*k-i)%3==0:
                    m.profile(PETAL if k%2 else MARIGOLD,
                              tip[0],tip[2],[(tip[1]-.016,.015),(tip[1]+.036,.044),(tip[1]+.051,.021)],6,caps=True)
    return m


def threshold():
    """Wedding flowers are long past. A new garland and an openwork
    arch of tied saplings mark the way to the teacher's front steps."""
    m = Part()
    for s in (-1,1):
        x = 2.117*s
        for z in (-.33,.33):
            m.branch(OAK,(x,-.146,z),(x,2.909,z),.109,.071,8,caps=True)
            binding(m,x,z,2.589,.094)
            binding(m,x,z,.487,.119,2)
            m.branch(WOOD,(x,1.877,z),(.661*x,2.684,z),.071,.056,6)
            m.box(IRON,(x,.136,z),(.324,.272,.336),bevel=.053)
        m.branch(FIBRE,(x,2.801,-.585),(x,2.801,.613),.063,sides=6)
        for j in range(7):
            y = 2.218+.06*j
            leaf(m,(x,y,.367),s*.47+j*.186,.87+.26*cos(2.139*j))
        with m.place((x,2.963,.032)):
            m.profile(CLAY,0.,0.,[(-.389,.094),(-.143,.198),(-.06,.164),(-.024,.11)],10)
            for j in range(8):
                leaf(m,(.0,.0,.0),j*tau/8,.853,tint(LEAF,.693+.344*cos(j*.726)**2))
            m.profile(LIME,0.,0.,[(-.111,.071),(.0,.126),(.157,.098),(.273,.026)],9,caps=True)
    for z in (-.331,.331):
        m.branch(OAK,(-2.536,2.673,z),(2.533,2.673,z),.068,.061,8,caps=True)
        flowering_rope(m,(-2.118,2.686,z),(2.118,2.686,z),.303 if z>0 else .192,37)
    for j in range(28):
        x = j*.158-2.127
        m.branch(CANE,(x,2.761,-.661),(x,2.767,.665),.056,.048,5,caps=True)
    return m


def reed_wall(m, width, height):
    """Basket-weave wattle partition. Alternate the face, not its colour,
    so gaps in the weave still show at an oblique angle."""
    for i in range(12):
        x = width*(i/11-.5)
        m.branch(WOOD,(x,.0,.0),(x,height,.0),.043,.027,6,caps=True)
    for j in range(15):
        y = .093+.891*height*j/14
        for i in range(11):
            a = width*(i/11-.5)
            b = a+width/11
            z = .058 if (i+j)%2 else -.058
            c = tint(CANE,.911+.091*cos(j*2.617))
            for flip in (True,False):
                m.face(c,[(a,y,z),(b,y,-z),(b,y+.097,-z),(a,y+.097,z)],reverse=flip)


def hall():
    """An open school pavilion with a woven west wall, oblique braces
    and a painted earthen platform raised above a rainy-season floor."""
    m = Part()
    for height,depth,col in [(.017,.273,EARTH),(.208,.164,IRON),(.319,.071,LIME),(.379,.097,CLAY)]:
        m.box(col,(.0,height,.0),(4.982,depth,3.387),bevel=.071)
    for side in (-1,1):
        m.branch(OAK,(-2.61,2.793,1.51*side),(2.61,2.793,1.51*side),.113,sides=9,caps=True)
        m.branch(OAK,(2.267*side,2.744,-1.938),(2.267*side,2.744,1.943),.104,sides=9,caps=True)
        for x in (-2.257,-.737,.737,2.257):
            if side>0 and abs(x)<1.21:
                continue
            z = 1.51*side
            m.branch(OAK,(x,.353,z),(x,2.854,z),.133,.083,8,caps=True)
            binding(m,x,z,.66,.138,2)
            binding(m,x,z,2.547,.1)
            if abs(x)>1.:
                m.branch(OAK,(x,1.873,z),(.699*x,2.795,z),.067,.053,7)
                m.branch(OAK,(x,1.911,z),(x,2.785,z*.516),.063,.047,7)
    with m.place((.0,.447,-1.515)):
        reed_wall(m,4.441,2.087)
    with m.place((-2.229,.422,.0),tau*.25):
        reed_wall(m,3.,2.087)
    for j in range(2):
        m.box(IRON,(0.,.098+.199*j,2.128-.277*j),(1.764,.208,.371),bevel=.028)
        m.box(SAND,(.0,.198+.199*j,2.149-.277*j),(1.763,.036,.396),bevel=.027)
    for j in range(9):
        x = (j-4)*.596
        m.branch(CANE,(x,2.837,-1.832),(x,2.838,1.89),.059,sides=7,caps=True)
    with m.place((.0,2.917,.0)):
        thatch(m,2.989,2.209,1.447,7181)
    flowering_rope(m,(-2.237,2.672,1.597),(2.237,2.672,1.597),.33,44)
    return m


def reading():
    """Palm-leaf texts, a low desk, water and the teacher's lamp."""
    m = Part()
    m.box(('b47738',3),(.0,.015,.0),(2.867,.047,1.845),bevel=.034)
    for s in (-1,1):
        for j in range(4):
            m.box(IRON if j%2 else SAND,(1.227*s+j*.043*s,.041,.0),(.044,.01,1.831))
            m.box(IRON if j%2 else SAND,(.0,.041,(.687+.056*j)*s),(2.411,.01,.041))
        for z in (-.273,.273):
            m.branch(WOOD,(s*.607,.041,z),(s*.589,.367,z),.071,.056,8)
    m.box(WOOD,(.0,.391,.0),(1.419,.093,.66),bevel=.064)
    m.box(CANE,(.0,.443,.0),(1.367,.023,.613),bevel=.057)
    for k in range(11):
        with m.place((-.117,.466+.031*k,-.076),yaw=.097*sin(4.*k)):
            m.box(tint(LIME,.936+.081*cos(k*1.82)),(.0,.0,.0),(.837,.034,.17),bevel=.013)
    for x in (-.412,.149):
        m.box(WIRE,(x,.621,-.076),(.038,.371,.193))
    m.branch(FIBRE,(-.29,.476,.16),(.484,.478,.101),.021,.016,7,caps=True)
    for k in range(2):
        x = -.873-.328*k
        m.profile(BRASS,x,.457,[(.032,.123),(.084,.086),(.234,.061),(.283,.147)],10,caps=True)
        m.profile(IRON,x,.457,[(.279,.107),(.306,.093)],10,caps=True)
        m.profile(('ffbc4c',9),x,.457,[(.292,.011),(.369,.027),(.454,.002)],6)
    earthenware(m,(1.093,.035,.113),1.176,True)
    earthenware(m,(.768,.035,.389),.587)
    return m


def store():
    """A one-sided drying shed with small woven granaries."""
    m = Part()
    for x in (-1.744,.0,1.744):
        for z in (-1.107,1.107):
            m.branch(OAK,(x,-.074,z),(x,2.479,z),.13,.083,9,caps=True)
            binding(m,x,z,2.21,.092)
            binding(m,x,z,.247,.133,2)
        m.branch(WOOD,(x,2.36,-1.127),(x,2.371,1.178),.079,sides=7,caps=True)
    for s in (-1,1):
        m.branch(OAK,(-1.898,2.279,s*1.106),(1.897,2.268,s*1.106),.087,sides=7,caps=True)
        m.branch(CANE,(1.74*s,1.66,1.101),(1.177*s,2.31,1.111),.051,sides=6)
        m.box(EARTH,(.823*s,.142,.0),(1.631,.359,2.096),bevel=.114)
        for k in range(4):
            m.box(tint(OAK,.991+.125*cos(2.193*k)),(.825*s,.362,.521*k-.782),
                  (1.703,.096,.511),bevel=.013)
    with m.place((.0,2.494,.0)):
        thatch(m,2.136,1.471,1.028,8346)
    with m.place((.0,.42,-1.071)):
        reed_wall(m,3.446,1.78)
    for j in range(3):
        x = (j-1)*1.017
        y = 1.585+.121*cos(2.399*j)
        m.profile(CANE,x,-.154,[(.373,.273),(.481,.422),(1.086,.446),(y,.374)],17,caps=True)
        m.profile(OAK,x,-.154,[(y-.093,.446),(y+.083,.243),(y+.193,.086)],17,caps=True)
        for y0 in (.614,.844,1.213):
            m.profile(ROPE,x,-.154,[(y0-.028,.452),(y0+.033,.452)],17)
        for k in range(14):
            with m.place((x,.0,-.154),yaw=tau*k/14):
                m.branch(ROPE,(.0,.523,.432),(.0,y-.074,.4),.016,.011,5)
    creel(m, (.573,.414,.622),.879)
    earthenware(m,(-1.183,.412,.597),1.381)
    earthenware(m,(-.393,.412,.684),.836,True)
    return m


def gurukula():
    return {
        "TeacherHall": hall(),
        "TeacherDesk": reading(),
        "AshramThreshold": threshold(),
        "FoodStore": store(),
        "WellSweep": well(),
        "BambooRill": rill(),
        "RemedyBeds": nursery(),
    }


def trays():
    """A shallow openwork basket with a few fruit left for the company."""
    m = Part()
    shape = [(.0,.246),(.049,.321),(.156,.453),(.254,.474)]
    m.profile(CANE,.0,.0,shape,22)
    m.profile(WOOD,.0,.0,[(.254,.474),(.22,.437),(.141,.427)],22,caps=True)
    for k in range(25):
        with m.place(yaw=k*tau/25):
            for low, high in zip(shape,shape[1:]):
                m.branch(ROPE,(.0,low[0],low[1]),(.0,high[0],high[1]),.012,sides=4)
            if k%3==0: leaf(m,(.0,.151,.176),.168*sin(k*3.219),1.133)
    binding(m,.0,.0,.222,.481,2)
    binding(m,.0,.0,.114,.445,2)
    for ring, count, radius, height in [(0,10,.327,.314),(1,6,.174,.379),(2,3,.087,.482)]:
        for j in range(count):
            a = tau*j/count+1.728*ring
            p = (radius*sin(a),height+.029*cos(a*4.),radius*cos(a))
            with m.place(p):
                mango(m,1.093-.163*sin(j*1.91),(j+ring)%4!=1,a*3.812)
    earthenware(m,(.529,0.,.351),.767,True)
    earthenware(m,(.747,.0,-.181),1.148)
    return m


def blooms():
    """Clustered yellow and white blossoms above an untidy grass margin."""
    m = Part()
    rng = Random(77127)
    for j in range(12):
        p = ((j-5.5)*.209,-.019,.317*sin(j*2.31)+rng.uniform(-.173,.167))
        tuft(m,rng,p,rng.uniform(.251,.421),7)
        if j%5==0:continue
        with m.place(p,2.581*j,rng.uniform(.71,1.209)):
            tip = (.279,.441+.126*sin(j*2.979),.089)
            m.branch(GREEN,(0.,.0,.0),tip,.017,.009,5)
            for k in range(4):
                leaf(m,mul(tip,.271+.187*k),k*2.634,.691+.099*cos(j))
            with m.place(tip):
                for k in range(8):
                    with m.place(yaw=tau*k/8):
                        a,b,c = (.0,.0,.0),(-.041,.047,.076),(.039,.047,.076)
                        d = (.0,.087+.023*sin(j*2.461+k*1.374),.119)
                        petal = PETAL if j%3==0 else MARIGOLD
                        m.face(petal,(a,b,d,c),shade=(.521,.774,1.,.862))
                        m.face(petal,(a,c,d,b),shade=(.516,.78,.889,.648))
                m.profile(('ffb739',0),.0,.0,[(.0,.017),(.064,.041),(.076,.019)],6,caps=True)
    return m


def bowl():
    """Two elevated offering dishes with lit clay lamps on their rims."""
    m = Part()
    for x,z,size in [(.0,.0,1.),(.53,.441,.621)]:
        with m.place((x,.0,z),scale=size):
            m.profile(CLAY,.0,.0,[(-.11,.343),(.139,.398),(.187,.411),(.221,.318),
                                   (.321,.216),(.761,.193),(.873,.261)],12,flutes=.029,caps=True)
            for y,r in [(.223,.328),(.346,.222),(.719,.214),(.836,.273)]:
                m.profile(LIME,.0,.0,[(y-.019,r),(y+.009,r+.013)],12,caps=True)
            m.profile(INDIGO,.0,.0,[(.846,.223),(.994,.488),(1.016,.484),(.986,.391),(.924,.118)],16)
            for i in range(14):
                with m.place(yaw=tau*i/14):
                    m.profile(MARIGOLD if i%2 else PETAL,.0,.276,
                              [(.939,.026),(1.038,.077),(1.076,.031)],6,caps=True)
            for i in range(4):
                with m.place(yaw=tau*i/4):
                    m.profile(BRASS,.0,.416,[(1.012,.056),(1.087,.109)],8,caps=True)
                    m.profile(('fdac46',9),.0,.434,[(1.089,.028),(1.131,.044),(1.217,.004)],6)
    return m


def awning():
    """A shaded pilgrims' resting place faces back toward the road."""
    m = Part()
    for x in (-1.913,1.913):
        for z in (-.847,.847):
            y = 2.513+.182*z
            m.branch(OAK,(x,-.128,z),(x,y,z),.077,.064,8,caps=True)
            binding(m,x,z,.146,.086,2)
            binding(m,x,z,y-.146,.079)
        m.branch(CANE,(x,2.321,-1.127),(x,2.671,1.121),.079,sides=7)
    for side in (-1,1):
        z = side*.847
        y = 2.49+.183*z
        m.branch(OAK,(-2.168,y,z),(2.168,y,z),.073,sides=6)
        line(m,(-1.913,y-.121,z),(1.913,y-.121,z),.267,.02)
        m.box(WOOD,(1.269*side,.439,.0),(.617,.169,1.476),bevel=.046)
        for a in (-.482,.482):
            m.branch(WOOD,(1.269*side,-.071,a),(1.269*side,.369,a),.146,.123,7)
    def point(j,k):
        x,z = (j-8)*.276,(k-3)*.411
        sag = -.236*sin(tau*j/32)-.126*cos(.81*k)
        return x,2.639+.16*z+sag+.033*sin(j*2.713+k*.387),z
    for j in range(16):
        for k in range(6):
            shade = ('bf6034',6) if j%5 and k not in (0,5) else ('d4a151',6)
            face = [point(j,k),point(j,k+1),point(j+1,k+1),point(j+1,k)]
            for back in (False,True):
                m.face(shade,face,reverse=back)
    return m


def parts():
    return {"GatherFruit":cluster(),"GatherSprig":sprig(),"RoadTrays":trays(),
            "RoadBlooms":blooms(),"TempleBowl":bowl(),"PilgrimShade":awning()}
