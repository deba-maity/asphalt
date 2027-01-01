"""The old sal beside the path and its washed-out companion by the river.

The live landing flexes the lower limb about the high fork. The knot at
the end has its own pivot at the existing landing mark. Its top surface
supports the talons rather than the origin of the breast.
"""
from math import sin, cos, tau
from random import Random

from mesh import Part, add, mul, tint
from palace_garden import BARK, BUTTRESS, limb, smooth
from rivers import stone, tuft
from streambed import spray
from woodland import fern, ginger, ledge
import watchwater
import watchpath

SAL = ('8c6544', 2)
GRAIN = ('b48a52', 2)
RING = ('855936', 2)
SPLIT = ('664733', 2)
LICHEN = ('919748', 0)
VEIN = ('997651', 2)
LEAF = ('829745', 0)
BLOOM = ('feeec6', 0)


def knot():
    """A broad pad of moss and twigs. Both feet settle on the rounded lip."""
    m = Part()
    count = 28
    center = (0.,-.7854,.081)
    old = None
    rings = []
    for r in (.17,.341,.447,.518,.562,.617,.74,.826,.931,1.,1.05,1.094):
        rings.append((r,center[1]-.021*r*r-.081*r**8))
    rings.extend([(1.12,-1.018),(1.014,-1.071),(.93,-1.113),(.713,-1.205),
                  (.407,-1.248),(.076,-1.272)])
    for j,(r,y) in enumerate(rings):
        new = []
        for k in range(count):
            a = k*tau/count
            age = max(0.,(j-7)/10.)
            spread = 1.+age*(.116*sin(5*a)+.071*sin(13*a))
            x = .321*sin(a)*r*spread
            z = .234*cos(a)*r*spread
            h = y-.003*x+.029*age*sin(7*a)
            new.append((x,h,center[2]+z))
        for k in range(count):
            i = (k+1)%count
            if not old:
                m.face(GRAIN,[center,new[k],new[i]])
                continue
            if j<7:
                dye = [LICHEN,LICHEN,RING,LICHEN][j%4]
            else:
                dye = LICHEN if j<11 and sin(k*3.27)>.04 else RING if j<14 else SPLIT
            m.face(tint(dye,.939+.119*cos(2.411*k)),[old[k],new[k],new[i],old[i]])
        old = new
    # Soft sides of the pad compress against the deadwood on landing.
    rng = Random(1744)
    for i in range(35):
        a = i*tau/35
        k = rng.uniform(.81,1.14)
        base = (.326*sin(a),-.952,.081+.24*cos(a))
        at = (.391*sin(a+.161),-1.044-.054*cos(i),.081+.29*cos(a+.161))
        tip = (.343*sin(a+.364),-1.166+.037*sin(i),.081+.272*cos(a+.364))
        dye = tint(LICHEN if i%3 else GRAIN,k)
        m.branch(dye,base,at,.013,.021,4)
        m.branch(dye,at,tip,.021,.006,4)
        if i%2:continue
        with m.place(at,yaw=a):
            for j in [-1,1]:
                m.face(tint(LEAF,k),[(.0,.0,.0),(.0,-.066,.044),(.0,-.163,.041),(.044*j,-.061,.021)],
                       reverse=j<0)
    return m


def sal():
    m,leaves = Part(),Part()
    rng = Random(1971)
    trunk = [(.019,-.294,-.031,1.019),(.039,.239,-.037,.69),(.031,.833,.018,.528),
             (.046,1.83,-.011,.468),(.223,2.523,-.169,.467),(.522,3.107,-.359,.419),
             (.697,3.847,-.507,.347),(.817,5.18,-.63,.312),(.724,6.58,-1.026,.25),
             (.43,8.307,-1.627,.158),(.637,9.129,-1.271,.023)]
    limb(m,smooth(trunk,3),SAL,31,ridges=.157,phase=4.852)
    # Raised cambium seams follow the trunk into its first forks. The
    # figure in front of the tree hides neither the root swell nor the scar.
    for j in range(17):
        a = j*tau/17
        seams = []
        for x,y,z,r in trunk[:7+j%3]:
            angle = a+.131*sin(2.233*y+j*.513)
            width = .041+.021*cos(j*1.861+y*.943)
            depth = r*(.981+.063*sin(j*2.67+y*1.133))
            seams.append((x+depth*sin(angle),y,z+depth*cos(angle),width))
        seams[-1] = (*seams[-1][:3],.007)
        limb(m,smooth(seams,3),tint(VEIN,.787+.192*cos(j)),5,ridges=.078)
    for j in range(12):
        a = j*tau/12
        reach = 2.122+.568*cos(2.463*j)
        def point(r,y,phi,width):
            return (sin(a+phi)*r+.03,y,cos(a+phi)*r,width)
        stem = [point(.312,rng.uniform(1.53,2.391),.0,.141),point(.493,.899,.029,.164),
                point(.683,.444,.074,.171),point(.863,.237,.104,.181),
                point(.641*reach,.095,-.026,.142),point(.89*reach,.03,-.07,.084),
                point(reach,-.136,.052,.026)]
        limb(m,smooth(stem,2),tint(BUTTRESS,rng.uniform(.94,1.31)),9,
             ridges=.171,phase=a,flatten=True)
    # The crown opens to the southwest for a clear landing corridor.
    tips = []
    for j,(start,offset,turn) in enumerate([
            (5,(2.001,2.637,1.197),-.647),(5,(-.578,2.941,-2.062),-.954),
            (6,(3.501,1.381,-2.163),.311),(7,(-2.813,1.91,-1.847),.61),
            (7,(1.974,2.381,2.815),.761),(8,(3.019,1.201,-.326),-.42),
            (8,(-1.712,2.053,.473),.34),(9,(-2.051,1.061,-1.697),-.19),
            (9,(1.188,.938,.491),-.73)]):
        x,y,z = trunk[start][:3]
        dx,dy,dz = offset
        girth = .181 if start<7 else .119
        def bend(t,swirl,r):
            return (x+dx*t+swirl*turn,y+dy*(t+.183*sin(t*4.91)),
                    z+dz*t+swirl*turn*.631,girth*r)
        path = [bend(.0,.0,1.21),bend(.187,.07,.891),bend(.417,.291,.611),
                bend(.641,.618,.491),bend(.927,.239,.201),bend(1.,.0,.071)]
        limb(m,smooth(path,2),tint(SAL,.961+.117*sin(j)),8)
        tips.append(path[-1][:3])
        for i in (2,3,4):
            u = .813*(-1)**i
            p = path[i][:3]
            q = add(p,(.561*dx+dz*.267*u,rng.uniform(.811,1.513),.339*dz-.391*dx*u))
            branch = [(*p,.429*girth),(*add(mul(add(p,q),.5),(.14,.193,-.09)),.217*girth),(*q,.013)]
            limb(m,branch,BARK,6)
            tips.append(q)
    tips.append(trunk[-1][:3])
    for j,base in enumerate(tips):
        for i in range(8):
            a = tau*i/8+1.69*j
            pitch = rng.uniform(-.971,1.461)
            length = rng.uniform(1.141,2.303)
            width = rng.uniform(.666,1.376)
            if base[0]<.31 and cos(a)>.0:
                pitch = max(pitch,6.367-base[1])
            atlas = [0,1,3,2,1,0,5 if j%5 else 6,1][i]
            spray(leaves,base,a,length,width,pitch,atlas,rng.uniform(.5,.93))
    return m,leaves


def lower_branch():
    """Local origin is the swinging fork, with the seat 2.02 m away."""
    m = Part()
    fork = [(.226,.029,-.097,.219),(-.146,-.789,.081,.246),
            (-.544,-1.323,.344,.216),(-1.091,-1.49,.697,.204),
            (-1.718,-1.491,1.112,.189),(-2.177,-1.404,1.397,.116),
            (-2.511,-1.26,1.452,.079),(-2.768,-1.134,1.368,.022)]
    limb(m,smooth(fork,4),tint(SAL,1.311),17,ridges=.139,phase=3.51)
    forks = [[(-.711,-1.409,.432,.118),(-.964,-1.317,.946,.083),
              (-1.068,-.85,1.449,.034),(-.973,-.813,1.616,.008)],
             [(-2.36,-1.317,1.46,.084),(-2.58,-1.503,1.634,.052),
              (-2.788,-1.524,1.782,.024),(-2.921,-1.481,1.911,.007)],
             [(-1.838,-1.373,1.091,.119),(-2.11,-1.443,.997,.087),
              (-2.484,-1.479,.951,.056),(-2.679,-1.388,.77,.016)]]
    for j,path in enumerate(forks+[fork]):
        if j<3:limb(m,smooth(path,3),VEIN,8)
        for i in range(8):
            a = tau*i/8
            step = .184+.063*sin(j+i*3.51)
            p = path[-1][:3]
            with m.place(p,yaw=a):
                for flip in [-1,1]:
                    m.face(tint(LEAF,.841+.188*sin(i*2.731+j)),
                           [(0.,0.,0.),(.0,.026,.11),(.0,.033*cos(i),step),(.043*flip,.011,.129)],
                           reverse=flip>0)
                if i%3==0:
                    m.face(BLOOM,[(0.,0.,0.),(-.023,.037,.049),(.0,.071,.071),(.019,.034,.057)])
    return m


def river_stump():
    """A large fallen trunk washed up under the existing second mark."""
    m = Part()
    m.origin = (0.,1.34,0.)
    bole = [(.97,-1.726,-.843,.439),(.893,-1.298,-.677,.342),
            (.653,-1.292,-.32,.271),(.243,-1.327,-.062,.231),
            (-.107,-1.301,.166,.191),(-.407,-1.248,.312,.146),
            (-.611,-1.246,.417,.117),(-.79,-1.133,.617,.056)]
    limb(m,smooth(bole,3),tint(SAL,1.289),21,ridges=.163,phase=.229)
    for j in range(10):
        a = j*tau/10
        grain = []
        for i,(x,y,z,r) in enumerate(bole):
            k = a+.169*sin(2.71*i+j)
            grain.append((x+.427*r*cos(k),y+r*.953*sin(k),z+.855*r*cos(k),
                          min(.019+.012*sin(a),r*.374)))
        limb(m,smooth(grain,3),tint(VEIN,.811+.331*cos(j*1.173)),5)
        p = grain[-1]
        limb(m,[grain[-2],p,(p[0]-.101+.079*sin(j*3.41),p[1]+.091+.058*sin(j),
                               p[2]+.057*cos(j),.005)],GRAIN,5)
    for j,(x,z) in enumerate([(1.673,.273),(1.91,-.336),(1.194,-2.067),(.051,-1.612),(-.492,-.467)]):
        root = [(.75,-1.36,-.457,.169),(.763,-1.235,-.496,.152),
                ((x+.63)*.5,-1.327+.042*cos(j),(z-.46)*.5,.126),(x,-1.38,z,.071)]
        limb(m,smooth(root,2),tint(VEIN,1.28),8,flatten=True)
    return m


def ridge():
    """The root collar grows into a slumped bank on the south side."""
    m = Part()
    rng = Random(37944)
    for cx,cz,h,w,d in [(2.819,-.13,1.847,1.217,.904),
                        (3.146,1.089,1.024,1.146,.893),
                        (4.019,-.366,1.321,1.081,1.156),
                        (2.171,.596,.741,.871,.716)]:
        ledge(m,rng,(cx,-.133,cz),(w,h,d),('75654f',14),9)
    for j in range(21):
        a = .138+j*2.411
        r = rng.uniform(.814,1.684)
        p = (r*cos(a),-.021,r*sin(a))
        size = rng.uniform(.097,.397)
        stone(m,rng,p,(size,.614*size,.814*size),6)
        if j%6==1:
            fern(m,p,.736,a,True)
    for j in range(21):
        a = j*2.413
        r = rng.uniform(1.084,1.877)
        tuft(m,rng,(r*sin(a),-.017,r*cos(a)),rng.uniform(.132,.341),9)
        if j%4==0:
            ginger(m,(r*sin(a),-.033,r*cos(a)),rng.uniform(.479,.881),a,j%8==0)
    return m


def gravel():
    """Dry sand and damp pebbles around the stranded log and first reeds."""
    m = Part()
    rng = Random(61949)
    for i in range(43):
        u = i/42.
        x = 1.892-5.461*u
        z = -.176-.97*sin(u*2.768)-2.519*u
        edge = .544*sin(2.093*i)
        scale = rng.uniform(.17,.761)*(1.-u*.273)
        stone(m,rng,(x,-.049,z+edge),(scale,scale*.451,scale*.698),7)
        if i%3==0:
            tuft(m,rng,(x+.089,-.04,z+.449),rng.uniform(.284,.516),11)
    for i in range(28):
        x = rng.uniform(-.21,1.29)
        z = .13+.366*cos(3.841*i)
        h = rng.uniform(.03,.147)
        stone(m,rng,(x,.0,z),(h,.379*h,h*.716),5)
        if i%4==2:
            tuft(m,rng,(x+.063,-.026,z+.181),rng.uniform(.107,.199),8)
    for i in range(5):
        a = i*2.411
        ginger(m,(1.559+.631*cos(a),-.027,.063+.78*sin(a)),.463,a,False)
    return m


def parts():
    trunk,foliage = sal()
    return {'SentrySal':trunk,'SentryLeaves':foliage,'PerchKnot':knot(),
            'SentryBough':lower_branch(),'WashedStump':river_stump(),
            'SentryRidge':ridge(),'StrandGravel':gravel(),
            **watchwater.parts(),**watchpath.parts()}
