"""Anasuya's loom and plant-dyed lengths of silk.

The back beam feeds alternate healds. The woven panel is wound under the
front roller, with the shuttle resting at its new edge. The rack carries
longer lengths outside where the breeze can move them.
"""
from math import cos, sin, pi, tau

from ashram import CHALK, CLAY, CORD, DARK, FIBRE, GOURD, WOOD, jar
from mesh import Part, cross, sub, unit
from palace import BRONZE
from woodland import ginger, fern

LAC = ('8b3024',0)
ROSEWOOD = ('572716',3)
TAMARIND = ('82432a',3)
SHELL = ('f7d8a4',0)
SUN = ('fbc858',6)
RUBIA = ('973224',6)
INDIGO = ('284c78',6)
HALDI = ('cd9332',6)
MADDER = ('8a3c36',6)
TEAL = ('257665',6)
COPPER = ('be7937',4)


def spindle(m,x,z,y,h,r=.093):
    # Turned support with two wooden collars and a tapering finial.
    m.profile(ROSEWOOD,x,z,[(y,r),(y+.143,r*1.06),(y+.197,.766*r),
              (h-.211,.633*r),(h-.167,1.13*r),(h-.043,1.098*r),
              (h-.023,1.324*r),(h+.033,1.295*r),(h+.074,.753*r),
              (h+.135,.931*r),(h+.173,.389*r)],10,caps=True)
    for level,s in [(y+.122,1.111),(h-.143,1.213),(h+.016,1.34)]:
        m.profile(COPPER,x,z,[(level-.009,r*s),(level+.016,r*s)],10)


def axle(m,y,z,r,span,cloth):
    m.branch(DARK,(-span,y,z),(span,y,z),r,sides=12,caps=True)
    m.branch(cloth,(-.531,y,z),(.531,y,z),r*1.189,sides=16,caps=True)
    for side in [-1,1]:
        for a,b in [(.432,.441),(.467,.502),(.518,.524)]:
            m.branch(SUN,(side*a,y,z),(side*b,y,z),r*1.21,sides=16)
        m.branch(BRONZE,((span-.044)*side,y,z),((span+.016)*side,y,z),
                 r*1.235,r*.93,12,caps=True)


def shuttle(m):
    # Open boat with a split pirn between the two rails.
    m.branch(CORD,(-.146,.0,.0),(.146,.0,.0),.012,sides=6)
    m.branch(MADDER,(-.093,.0,.0),(.093,.0,.0),.031,.022,11,caps=True)
    for i in range(7):
        x = -.08+.026*i
        m.branch(SUN,(x,.0,.0),(x+.006,.0,.0),.031-.001*i,sides=9)
    for side in [-1.,1.]:
        for x in [-1.,1.]:
            m.branch(TAMARIND,(x*.114,.0,side*.044),(x*.236,.045,.0),.026,.009,6,caps=True)
        m.branch(WOOD,(-.118,.0,side*.044),(.118,.0,side*.044),.023,sides=8)


def cloth_band(m,a,b,dye):
    for left,right,d in [(-.531,-.511,dye),(-.511,-.492,SUN),(-.492,-.472,RUBIA),
                         (-.472,-.438,SUN),(-.438,.438,dye),(.438,.472,SUN),
                         (.472,.492,RUBIA),(.492,.511,SUN),(.511,.531,dye)]:
        # The face rolls from horizontal to vertical along the breast beam.
        m.face(d,[(left,*a),(left,*b),(right,*b),(right,*a)])


def loom():
    m = Part()
    for side in [-1.,1.]:
        x = .666*side
        m.box(ROSEWOOD,(x,.093,-.012),(.163,.277,1.633),bevel=.041)
        spindle(m,x,-.673,.133,1.038,.079)
        spindle(m,x,.611,.133,.847,.084)
        spindle(m,x,-.166,.133,1.63,.077)
        m.branch(WOOD,(x,.653,.67),(x,.839,-.734),.064,sides=7)
        m.branch(TAMARIND,(x-.034*side,.837,-.667),(x-.034*side,1.441,-.167),.044,sides=7)
        # Treadles linked to the two heddle frames by looped string.
        p = (x*.41,.277,-.047+.113*side)
        m.branch(TAMARIND,(x*.337,.148,-.341),(x*.47,.219,.718),.037,.067,7,caps=True)
        m.branch(CORD,(x*.37,.152,-.146),p,.008,sides=5)
        m.branch(CORD,p,(p[0],.486,p[2]),.009,sides=6)
    axle(m,.84,-.686,.071,.828,SHELL)
    axle(m,.551,.632,.079,.828,MADDER)
    m.branch(DARK,(-.838,1.548,-.166),(.838,1.548,-.166),.059,sides=8,caps=True)
    m.branch(FIBRE,(-.687,.692,.559),(.687,.692,.559),.047,sides=9)
    for side in [-1.,1.]:
        z = -.047+.113*side
        for h in (.487,1.046):
            m.box(WOOD,(0,h,z),(1.238,.038,.036))
        for x in (-.596,.596):
            m.branch(TAMARIND,(x,.478,z),(x,1.063,z),.017,sides=5)
            m.branch(CORD,(x,1.044,z),(x,1.576,-.168),.011,sides=5)
    # Warp in alternating sheds, visible over the top of the frame.
    for j in range(54):
        x = (j-26.5)*.01933
        z = -.047+.113*(-1 if j%2 else 1)
        p = (x,.856 if j%2 else .709,z)
        for a,b in [((x,.916,-.687),p),(p,(x,.769,.236))]:
            m.branch(SHELL if j%7 else HALDI,a,b,.0037,sides=3)
        m.branch(CORD,(x,.487,z),(x,1.031,z),.0031,sides=3)
    rows = [(.769,.228),(.743,.568),(.714,.643),(.632,.707),(.553,.723)]
    for j in range(len(rows)-1):
        cloth_band(m,rows[j],rows[j+1],MADDER if j!=2 else RUBIA)
    with m.place((-.17,.789,.391),.297):
        shuttle(m)
    # The work seat is on the right of the path under the eaves.
    for x in [-.394,.394]:
        for z in [.873,1.147]:
            m.branch(ROSEWOOD,(x,-.027,z),(x*.94,.411,z),.054,.034,8)
    for k in range(5):
        m.box(TAMARIND,(0,.403,.858+.079*k),(.912,.076,.083),bevel=.016)
    for i in range(9):
        m.box(CORD if i%2 else HALDI,(.069*(i-4),.437,1.016),(.047,.02,.413),bevel=.014)
    return m


def drying_rack():
    m = Part()
    for x in (-2.691,2.691):
        m.profile(CLAY,x,0,[(-.121,.273),(.186,.241),(.253,.227),(.337,.19)],9,caps=True)
        m.profile(CHALK,x,0,[(.131,.258),(.167,.25)],9)
        spindle(m,x,.0,.213,2.357,.108)
        m.branch(FIBRE,(x,1.717,.0),(x*.876,2.234,.0),.036,.03,8)
        for side in [-1.,1.]:
            m.branch(DARK,(x,.732,.0),(x,.028,.47*side),.04,.067,7,caps=True)
        for k in range(5):
            y = .711+k*.021
            m.profile(CORD,x,0,[(y,.091),(y+.018,.094)],10)
    m.branch(WOOD,(-3.01,2.233,0),(3.01,2.233,0),.047,sides=12,caps=True)
    for x in [-2.871,-2.649,2.64,2.87]:
        m.branch(COPPER,(x-.031,2.233,0),(x+.031,2.233,0),.061,sides=12,caps=True)
    for x in [-1.237,-.021,1.196]:
        m.branch(CORD,(x-.059,2.233,.0),(x+.059,2.233,.0),.053,sides=9,caps=True)
    return m


def length(m,x,width,fall,phase,component):
    """A narrow piece of silk doubled over the sal crossbar at the top.
    The UVs run continuously onto the short return flap on the back.
    """
    ring = [(.0,-.06,.349),(.009,-.059,.222),(.031,-.058,.056)]
    ring.extend((.033+.013*i,-.057*cos(i*pi/6),-.057*sin(i*pi/6)) for i in range(7))
    ring.extend((.111+.889*k/16,.057,k*fall/16) for k in range(1,17))
    def point(t,u):
        v,z0,h = t
        d = h/fall
        g = max(.0,d)**.81
        across = (u-.5)*width
        wave = sin(16.141*u+phase+d*.981)
        curl = sin(37.643*u+phase+2.77*d)
        z = z0+(.01+.111*g)*wave+(.003+.035*g)*curl
        delta = .018*d*sin(u*15.97+phase)+.027*g*wave
        q = across*(1.-.058*g)+.071*g*sin(phase+d*2.816)
        return x+q,2.233-h+delta,z
    n = 29
    rows = []
    for j,t in enumerate(ring):
        v,_,h = t
        row = []
        for i in range(n+1):
            u = i/n
            p = point(t,u)
            du = sub(point(t,u+.001),point(t,u-.001))
            dv = sub(point(ring[min(len(ring)-1,j+1)],u),point(ring[max(j-1,0)],u))
            normal = unit(cross(dv,du))
            row.append((p,(u,v),normal))
        if rows:
            for i in range(n):
                pts,uv,ns=zip(rows[-1][i],row[i],row[i+1],rows[-1][i+1])
                m.face(component,pts,uv,ns)
        rows.append(row)


def fabrics():
    m = Part()
    for i,(cx,w,h,dye) in enumerate([
            (-1.781,.907,1.741,MADDER),(-.647,1.026,1.426,INDIGO),
            (.576,.938,1.863,TEAL),(1.743,.901,1.561,HALDI)]):
        length(m,cx,w,h,i*2.73,dye)
    return m


def dye():
    """Slip-painted jars, baths of indigo and madder and sticks for stirring."""
    m = Part()
    for i,(x,z,h,r) in enumerate([(-.418,.084,.599,.314),(.417,-.163,.714,.389)]):
        with m.place((x,0,z)):
            m.profile(CLAY,.0,.0,[(-.03,.176),(.067,r*.731),(.31,r),(.473,r*.951),
                      (h-.07,r*.774),(h-.044,r*.93),(h,r*.93),(h,r*.808),
                      (h-.064,r*.686),(.294,r*.763),(.077,r*.441)],14)
            m.profile(CHALK,0,0,[(h-.026,r*.937),(h-.009,r*.936)],14)
            for k in range(2):
                m.profile(LAC if k else SHELL,0,0,[(.326+k*.049,r*1.013),(.359+k*.049,r*1.016)],14)
            m.profile(INDIGO if i else RUBIA,0,0,[(h-.116,r*.739),(h-.097,r*.739)],14,caps=True)
            m.branch(ROSEWOOD,(0,.18,.022),(.301,.979,.153),.024,.033,8,caps=True)
            m.branch(CORD,(.271,.894,.138),(.295,.964,.151),.039,sides=7)
    jar(m,(-.123,.0,-.363),.916,GOURD)
    jar(m,(.164,.0,.258),1.026,CLAY)
    for k in range(7):
        x = .957*cos(tau*k/7)
        z = .664*sin(tau*k/7)
        if k in (4,6):
            fern(m,(x,-.014,z),.851,k,True)
        else:
            ginger(m,(x,-.019,z),.842,k*1.09,k%2==1)
    return m


def parts():
    return {'PitLoom':loom(),'DryingRack':drying_rack(),'PatolaSilk':fabrics(),'DyeBath':dye()}
