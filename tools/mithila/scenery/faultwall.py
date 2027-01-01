"""The wet, cleft scarp at the back of Kabandha's clearing.

Long joint faces form one closed ridge. Water drains through the lowest
break, dropping to a shallow ford just below the two sal trees. Keep
the two brothers and the swept reach of both arms south of the shelf.
"""
from math import cos, exp, pi, sin, tau
from random import Random

from forestpass import joint, sprout
from mesh import Part, add, tint
from palace_garden import smooth, limb, spray
from pampa import basin, sheet
from rivers import stone, tuft, rush
from wildfig import shoot, curtain
from woodland import fern, ginger

DRY = ('95755d',14)
MICA = ('97664e',14)
LATERITE = ('894f3d',14)
SLATE = ('544342',14)
SILT = ('776f55',14)
GREEN = ('6a7033',14)
OXIDE = ('764539',14)
DEEP = ('32292a',14)
TWIG = ('6e4936',2)
WOODY = ('896346',2)
CHAR = ('503022',2)


def smoothstep(low,high,t):
    t = min(1.,max(.0,(t-low)/(high-low)))
    return t*t*(3.-2.*t)


def rim(x):
    """Pin the top lip over the water's source. Break the two slopes
    into irregular steps, lower at the east edge to frame the sky."""
    notch = smoothstep(.714,3.93,abs(x+12.))
    shoulder = 1.71*sin(.443*x)+.863*sin(x*1.683)+.441*sin(x*3.443)
    head = 9.424+shoulder-2.34*exp(-((x-5.71)*.219)**2)
    crown = (4.31+(head-4.31)*notch)*(.32+.68*smoothstep(.0,4.9,21.7-abs(x)))
    lip = 15.31+notch*(1.442*sin(x*.391)-.883*cos(x*.764)+.219*sin(x*2.571))
    return lip,crown


def strata():
    m = Part()
    rng = Random(6302)
    # Profiles across the exposed wall and down the broken back.
    # Project each slice at a slightly different angle before joining.
    faces = [(-.055,1.136,SILT,.46),(.229,.273,OXIDE,.63),
             (.48,-.063,MICA,.844),(.487,-.342,SLATE,.451),
             (.509,-.196,LATERITE,.72),(.637,-.301,OXIDE,.781),
             (.693,-.633,SLATE,.582),(.723,-.427,DRY,.863),
             (.917,-.14,DRY,.931),(.962,.134,SLATE,.873),
             (1.,.04,GREEN,.967),(.994,-1.71,GREEN,.946),
             (.81,-3.711,SILT,.81),(.391,-4.871,OXIDE,.681),
             (-.05,-5.477,SLATE,.441)]
    width = len(faces)
    prev = None
    for i in range(77):
        x = -21.69+43.38*i/76.
        if 0<i<76:x+=rng.uniform(-.161,.159)
        z,crown = rim(x)
        k = smoothstep(.733,2.14,abs(x+12.))
        rift = rng.choice([.0,.0,.0,-.153,-.647]) if 0<i<76 else .0
        fault = .711*sin(.59*x)+.497*cos(1.147*x)
        row = []
        for j,(v,d,_,_) in enumerate(faces):
            lx = .499*fault*v+rng.uniform(-.071,.063)
            down = .694*sin(pi*v)*(.183*sin(.573*x)+.046*cos(.63*x))
            depth = d+.297*fault+.26*sin(v*14.161+x*.46)
            if v<.0:depth = d
            row.append((x+k*lx,crown*(v+k*down)+k*rng.uniform(-.046,.046),
                        z+(1.-k)*d+k*(depth+rift+rng.uniform(-.193,.167))))
        if prev:
            for j in range(1,width):
                light = faces[j-1][3],faces[j][3]
                hue = tint(faces[j-1][2],(.92+.096*sin(.71*x+j*.614))*(1.+.293*rift))
                m.face(hue,[prev[j-1],row[j-1],row[j],prev[j]],
                       shade=(light[0],light[0],light[1],light[1]))
        if i in (0,76):
            p = (x,crown*.391,z-2.62)
            for j in range(width):
                m.face(SLATE,[row[j-1],row[j],p],reverse=i==76)
        prev = row
    return m


def ledges():
    m = strata()
    rng = Random(972)
    # Pieces split off the brow at different angles. Gaps between the
    # fallen blocks expose dark recesses, with smaller scree at the toe.
    for i in range(36):
        x = -20.434+i*1.171+rng.uniform(-.338,.394)
        if abs(x+12.)<1.68:continue
        z,h = rim(x)
        a = rng.uniform(-1.12,1.417)
        wide = rng.uniform(.683,2.078)
        rise = h*rng.uniform(.341,.987)
        joint(m,rng,(x,-.21,z+.154),wide,rise,.873*wide,a,
              rng.choice([SLATE,DRY,OXIDE,LATERITE]),True)
        for j in range(3):
            dx = x+rng.uniform(-.648,.813)
            dz = z+wide+.193+rng.uniform(-.192,.88)
            r = rng.uniform(.247,1.119)
            if abs(dx+12.)<2.09:continue
            joint(m,rng,(dx,-.154,dz),r,r*rng.uniform(.866,2.158),r*.731,
                  a+1.57,OXIDE if j%2 else SILT,i%2==0,j>0)
            if j==1:sprout(m,rng,(dx+r,.0,dz+.212),r*.76)
            if j==2:fern(m,(dx-r*.841,.0,dz),min(.836,r),a,True)
        if i%2==0:
            joint(m,rng,(x,h-.834,z-.421),1.16,1.381,.849,a,SILT,True)
            fern(m,(x,h+.051,z-.884),1.133,a,True)
    return m


def rift_tree():
    """Strangler roots run between fallen slabs. A long, torn canopy
    leans over the arena, leaving a break above the rising spirit."""
    m,leaves = Part(),Part()
    rng = Random(791)
    trunk = [(.067,-.48,.0,.891),(.036,.996,.0,.534),(-.143,2.37,.062,.487),
             (.228,3.972,.049,.464),(.165,5.22,.153,.347),(.573,6.152,.181,.29),
             (.391,7.709,.764,.243),(.239,8.399,1.581,.117),(.219,9.5,1.714,.049)]
    limb(m,smooth(trunk,4),WOODY,16,ridges=.172,phase=.531)
    for j in range(8):
        a = .147+j*tau/8+.129*sin(j*3.798)
        d = rng.uniform(1.447,2.687)
        u,v = sin(a)*d,cos(a)*d
        height = 1.583+.847*cos(2.91*j)
        curl = .791+.369*sin(5.117*j)
        path = [(-.023,height,.062,.199),(.281*u,.464*height,.291*v,.24*curl),
                (.544*u+.137,.24*curl,.451*v,.191*curl),
                (.834*u,.081,.769*v,.114*curl),(u,-.139,v,.023)]
        limb(m,smooth(path,3),WOODY,8,ridges=.211,flatten=True,phase=a)
        if j%2==1:
            branch = [(*path[2][:3],.064),(.602*u-.331,.094,.672*v+.188,.044),
                      (.67*u-.661,-.046,.814*v+.237,.012)]
            limb(m,smooth(branch,2),TWIG,5,flatten=True)
        for k in range(3):
            p = (.62*u+.21*sin(2.39*k),.061,.632*v+.217*cos(2.39*k))
            spray(leaves,p,k*2.39+a,.071+.139*sin(1.718*k),.561,.381,2,.681)
    for i,link in enumerate(trunk[3:-1]):
        a = 2.31*i+.637
        shoot(m,leaves,rng,(*link[:3],.51*link[3]),rng.uniform(2.454,4.693),a,
              rng.uniform(2.469,3.419))
    torn = [trunk[4],(1.241,5.664,.883,.273),(1.656,5.761,1.749,.222),
            (2.539,5.348,2.484,.138),(3.461,5.443,2.693,.087)]
    limb(m,smooth(torn,4),TWIG,11,ridges=.141)
    for i,p in enumerate(torn[2:]):
        curtain(m,leaves,rng,p,1.49+.511*i)
        shoot(m,leaves,rng,(*p[:3],p[3]*.614),2.031,1.976+i*.418,1.119)
    for j in range(6):
        angle = j*.811
        p = add(torn[-1][:3],(.043*sin(angle),.064*cos(angle),.036*sin(angle)))
        m.branch(('c18e5c',2),p,add(p,(rng.uniform(.146,.374),.059,.083)),.043,.004,5)
    return m,leaves


def stranglers():
    m,leaf = Part(),Part()
    rng = Random(532)
    for x in [-19.12,-16.81,-14.4,-9.74,-8.43,-5.97,-1.71,.696,1.643,5.125,
              6.31,9.642,10.11,13.21,13.623,17.271]:
        z,h = rim(x)
        for i in range(2):
            a = i*2.+x
            dx = .81*cos(a)
            path = [(x,h-.351,z-1.78,.097),(x+.037,h+.041,z-.811,.12),
                    (x+.111,h+.11,z+.12,.127),(x+dx*.3,h-.117,z+.757,.096),
                    (x+dx*.64,h*.67,z+.786,.063),(x+dx,h*.494,z+.983,.034)]
            limb(m,smooth(path,3),TWIG,6,ridges=.183)
            if i:curtain(m,leaf,rng,path[3],h*rng.uniform(.181,.69))
            for k in range(5):
                spray(leaf,path[2][:3],k*2.316+a,-.46,1.341,.994,1,.873)
    return m,leaf


def bed(z):
    """A deep plunge pool, a shallow pass across the walking route,
    and a final curve where the spring vanishes between sandstone ribs."""
    p = z-16.43
    sway = sin(.713*p)
    x = -12.091+.764*sway-.516*cos(.398*p)+.214*sin(1.153*p)
    width = 1.111+.217*cos(.797*p)+.741*exp(-((z-18.52)*.567)**2)
    width *= 1.-.274*exp(-((z-26.121)*.619)**2)
    width *= 1.-.84*smoothstep(29.271,32.174,z)
    return x,width


def crossing(x,z):
    return smoothstep(1.619,3.016,abs(z-29.222-.296296*x))


def gully():
    m,wet,water = Part(),Part(),Part()
    rng = Random(6133)
    left,right,previous = [],[],[]
    shore = [(-.177,-.051,SLATE),(-.061,.027,OXIDE),(.042,.04,SILT),(.159,.071,SILT),
             (.319,.127,GREEN),(.531,.156,GREEN),(.844,.093,SILT),(1.201,-.05,SILT)]
    for i in range(97):
        z = 16.27+i/6.
        x,w = bed(z)
        if i in (0,96):w=.233
        banks = []
        edges = []
        for side,old in [(-1.,left),(1.,right)]:
            row = []
            edge = x+side*(w+.063*sin(5.341*z+side)+.042*sin(13.817*z))
            scale = .811+.141*sin(3.16*z+side)
            raised = crossing(edge,z)
            edges.append(edge)
            for j,(d,h,_) in enumerate(shore):
                offset = scale*d if d<0 else d*(.731+.56*raised)*(.844+.234*cos(3.49*z+j))
                height = (h*(.214+.786*raised)+.009) if j>1 and h>0 else h
                row.append((edge+side*offset,height,z))
            if old:
                for j in range(1,len(row)):
                    hue = tint(shore[j-1][2],rng.uniform(.798,1.096))
                    m.face(hue,[old[j-1],row[j-1],row[j],old[j]],reverse=side<0)
            banks.append(row)
            if raised>.6 and i%3==1:
                at = (edge+rng.uniform(.03,.63)*side,.039,z)
                size = rng.uniform(.269,.631)
                if i%5==0:rush(m,at,size,z,True)
                else:tuft(m,rng,at,size,7)
            if i%2 and raised>.81:
                r = rng.uniform(.08,.341)
                stone(m,rng,(edge+side*rng.uniform(-.21,.44),.033,z),(r,.834*r,r*.819),6)
        left,right = banks
        row = []
        for j in range(7):
            u = j/6.
            lx = edges[0]*(1.-u)+edges[1]*u
            h = .024+.002*sin(3.74*z+u*4.374)
            row.append((lx,h,z))
            if previous and j>0:
                v = (j-1)/6.
                wet.face(SILT,[previous[j-1],row[j-1],row[j],previous[j]],
                         uv=[(z-1./6.,v),(z,v),(z,u),(z-1./6.,u)])
        previous = row
    for j in range(33):
        # Soft gravel in the ford. Keep stones below ankle height.
        z = rng.uniform(24.216,27.484)
        x = -11.93+rng.uniform(-1.571,1.571)
        r = rng.uniform(.08,.241)
        stone(m,rng,(x,.0,z),(r,rng.uniform(.036,.072),.81*r),6)
    # Water and splash end inside the banks, with the lip of each
    # channel supported by the uppermost course of the stepped scarp.
    sheet(water,(-12.276,4.341,15.19),(-12.412,-.104,17.91),.69,1.184,.491)
    sheet(water,(-11.648,4.332,15.223),(-11.717,-.059,17.437),.277,.334,.947,12,4)
    basin(water,(-12.036,4.339,14.662),(.731,.617),'pool')
    for x,z,w,h in [(-13.089,15.099,.491,.911),(-11.136,15.333,.546,1.047),
                    (-11.974,13.717,.816,.654),(-13.14,17.03,.594,1.621)]:
        y = 3.853 if z<16. else -.141
        joint(m,rng,(x,y,z),w,h,w*1.211,.533,SILT,True,True)
        ginger(m,(x,y+.69*h,z),w*.968,1.169,False)
    basin(water,(-12.124,.051,17.779),(1.441,.761),'pool')
    basin(water,(-12.213,.013,18.191),(1.406,.814),'mist')
    x,_ = bed(32.211)
    for dx,dz,w,h in [(-1.473,.31,1.071,1.877),(-.421,.0,.88,.684),(.114,.692,1.128,1.892),
                      (1.066,.091,.824,1.117),(.183,-.037,.59,.46)]:
        joint(m,rng,(x+dx,-.083,32.211+dz),w,h,w*1.16,w*.83,OXIDE,True)
    return m,wet,water


def firewood():
    """Two courses of charred sal supporting four rings of embers."""
    m = Part()
    rng = Random(4233)
    for j in range(12):
        x = -1.43+.26*j
        p = (x,.087,-rng.uniform(.638,.727))
        q = (x+rng.uniform(-.031,.034),.087,rng.uniform(.65,.884))
        heat = ('b1462a',3) if j%2 else ('833824',3)
        m.branch(CHAR,p,q,.119,.107,10,caps=True)
        m.branch(TWIG,add(q,(.0,.0,-.027)),add(q,(.0,.0,.011)),.094,.081,9,caps=True)
        m.branch(heat,q,add(q,(.0,.0,.014)),.057,.061,9,caps=True)
    for j in range(6):
        z = -.545+.218*j
        a = (-rng.uniform(1.57,1.796),.268,z)
        b = (rng.uniform(1.591,1.736),.268,z+rng.uniform(-.057,.053))
        m.branch(TWIG if j%3 else CHAR,a,b,.119,.127,12,caps=True)
        for point,d in [(a,-1.),(b,1.)]:
            m.branch(('c68d49',3),add(point,(-d*.022,.0,.0)),add(point,(d*.014,.0,.0)),
                     .088,.087,10,caps=True)
            m.branch(('793c2c',3),point,add(point,(d*.018,.0,.0)),.067,.054,8,caps=True)
    m.box(('533126',3),(.0,.291,.0),(3.082,.127,.874),bevel=.034)
    return m


def washout():
    """A broken patch of laterite rubble, grass tufts and red ginger."""
    m = Part()
    rng = Random(315)
    spine = []
    for j in range(25):
        p = (j%24)*tau/24.
        edge = 1.+.117*sin(3.*p)+.068*cos(7.*p)
        height = .146+.065*sin(p)+.043*cos(5.*p)
        vals = [(.0,.161),(.471,height),(.754,height*.644),(.853,.061),(1.,-.12)]
        next_row = [(2.159*edge*r*cos(p),y,1.347*edge*r*sin(p)) for r,y in vals]
        if spine:
            m.face(GREEN,[spine[0],next_row[1],spine[1]])
            for k in range(1,4):
                hue = [GREEN,GREEN,SILT,SLATE][k]
                m.face(tint(hue,.884+.081*sin(1.171*j)),
                       [spine[k],next_row[k],next_row[k+1],spine[k+1]],
                       shade=(.978,.921,.747,.843))
        spine = next_row
    for x,z,r,h,yaw in [(-.341,-.24,.759,1.194,.46),(.432,.116,.513,.719,-.411),
                         (.151,.514,.248,.357,.712),(-.877,.519,.447,.471,1.134),
                         (1.111,-.147,.361,.472,1.289),(-1.276,-.317,.341,.49,.971)]:
        joint(m,rng,(x,.034,z),r,h,.711*r,yaw,SILT,h>.611,h<.641)
    for j in range(27):
        a = j*2.411
        p = (1.337*sin(a),.047,.881*cos(a))
        if j%3:
            tuft(m,rng,p,rng.uniform(.163,.52),5)
        else:
            stone(m,rng,p,(.111,.083,.071),5)
    ginger(m,(-.66,.073,.824),.781,.841,True)
    fern(m,(.93,.081,.412),.834,.644,True)
    return m


def parts():
    wood,leaf = rift_tree()
    roots,fronds = stranglers()
    bank,brook,fall = gully()
    return {'RainGorge':ledges(),'RavineRib':wood,'RavineRibLeaves':leaf,
            'SerpentRoots':roots,'SerpentLeaves':fronds,'FaultBanks':bank,
            'FaultBrook':brook,'FaultSpray':fall,'CinderPyre':firewood(),
            'RustSlope':washout()}
