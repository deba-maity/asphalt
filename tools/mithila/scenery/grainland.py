"""The grain house, hand-banked drill rows and cut cane bordering the trial."""
from math import cos, sin, tau, pi
from random import Random

from ashram import BRICK, LATERITE, CLAY, CHALK, CORD, DARK, FIBRE, WOOD, jar
from mesh import Part, tint
from millet import REED, RED, tie
from rivers import tuft
from timbercamp import sheaf, STRAW
from woodland import ginger

BARK = ('674731', 3)
GRAIN = ('c28d43', 3)
GOLD = ('e0b05c', 3)
LOAM = ('956744', 14)
RICH = ('604226', 14)
PALE = ('c89359', 14)


def bin_floor(m):
    # Heavy stone caps project beyond each support to keep out rodents.
    for x in (-.711,.711):
        for z in (-.711,.711):
            m.profile(BRICK,x,z,[(-.11,.223),(.136,.248),(.166,.171)],10,caps=True)
            m.branch(DARK,(x,.148,z),(x,.807,z),.127,.114,10)
            m.profile(CLAY,x,z,[(.716,.127),(.729,.242),(.768,.254),(.797,.244),
                      (.806,.073)],12,caps=True)
        m.branch(BARK,(x,.873,-1.223),(x,.873,1.238),.072,.086,8,caps=True)
    for j in range(17):
        z = (j-8)*.147
        m.branch(WOOD if j%3 else FIBRE,(-1.208,.986,z),(1.197,.986,z),.077,.076,8,caps=True)
    for x in [-1.119,-.916,.916,1.119]:
        m.branch(CORD,(x,1.067,-1.229),(x,1.067,1.224),.016,.012,5)
    for k in (-1.,1.):
        p = (.262*k,-.021,1.626)
        q = (.262*k,1.137,1.21)
        m.branch(BARK,p,q,.039,.047,7,caps=True)
    for i in range(4):
        h = .172+.25*i
        z = 1.624-h*.348
        m.branch(WOOD,(-.311,h,z),(.311,h,z),.039,.044,7,caps=True)


def granary():
    """Sun-baked clay seal over woven cane, wind lacing on the thatch."""
    m = Part()
    rng = Random(22649)
    bin_floor(m)
    m.profile(BARK,.0,.0,[(1.057,.791),(1.311,.934),(2.387,.946),(2.446,.892)],24,caps=True)
    for j in range(16):
        y = 1.124+j*.078
        r = min(.961,.857+.049*j)
        paint = GRAIN if j%3 else REED
        m.profile(paint,.0,.0,[(y-.044,r-.019),(y-.013,r+.012),
                  (y+.019,r+.011),(y+.04,r-.011)],24)
    for j in range(24):
        with m.place(yaw=tau*j/24):
            left = (.0,1.076,.833)
            center = (.0,1.314,.981)
            right = (.0,2.368,.981)
            m.branch(FIBRE,left,center,.019,.024,6)
            m.branch(FIBRE,center,right,.024,.02,6)
            if j%2==0:
                m.branch(BARK,(.0,1.047,1.002),(.0,2.412,1.002),.037,.039,7,caps=True)
    m.profile(CLAY,.0,.0,[(1.871,.989),(1.927,1.013),(2.183,1.002),(2.216,.929)],24)
    for h in (1.927,2.149):
        m.profile(CHALK,.0,.0,[(h-.018,1.021),(h+.018,1.02)],24)
    # Small inspection hatch, cane dowel and cord loop just above the ladder.
    m.box(DARK,(.0,1.504,1.026),(.683,.577,.134),bevel=.072)
    for i in range(7):
        x = (i-3)*.081
        m.box(WOOD if i%2 else REED,(x,1.537,1.096),(.077,.527,.047),bevel=.009)
    m.branch(BARK,(-.371,1.514,1.134),(.388,1.514,1.134),.038,.035,7,caps=True)
    for dx in (-.314,.314):
        tie(m,(dx,1.523,1.137),.048,RED)
    # Three overlapping skirts with irregular cut ends.
    for level in range(3):
        y = 2.341+.362*level
        r = 1.412-.412*level
        m.profile(BARK,.0,.0,[(y-.043,r-.083),(y+.417,r-.516)],24,caps=True)
        count = 52-level*10
        for j in range(count):
            a = tau*j/count
            spread = 3.286/count
            edge = y+rng.uniform(-.081,.012)
            reach = r+rng.uniform(-.028,.084)
            paint = tint(rng.choice(STRAW),.913+.067*level)
            with m.place(yaw=a):
                m.face(paint,[(-reach*spread,edge-.027,reach),(reach*spread,edge,reach),
                              ((r-.451)*spread,y+.481,r-.494), (-(r-.451)*spread,y+.475,r-.492)],
                       shade=(.671,.921,1.,1.174))
                m.branch(paint,(-.014,y+.424,r-.472),(.019,edge+.012,reach+.009),
                         .031,.057,5,caps=True)
        m.profile(CORD,.0,.0,[(y+.087,r+.008),(y+.111,r-.007)],32)
    m.profile(WOOD,.0,.0,[(3.337,.251),(3.543,.162),(3.749,.031)],13,caps=True)
    m.profile(RED,.0,.0,[(3.437,.221),(3.571,.149)],13)
    for j in range(4):
        with m.place(yaw=(j+.5)*pi*.5):
            m.branch(CORD,(.0,3.611,.134),(.0,2.358,1.461),.018,.021,5)
            m.branch(CORD,(.0,2.358,1.461),(.0,1.047,1.501),.021,.016,5)
    return m


def furrows():
    """An open bed under all 23 by 11 growing clumps. Keep feet on the original plane."""
    m = Part()
    rng = Random(17483)
    # Rows run toward the gates and follow the same 51.9 cm planting pitch.
    for j in range(-11,12):
        last = None
        for i in range(15):
            x = j*.519+.024*sin(i*1.414+j*.624)
            z = -8.146+.529*i+.057*cos(j*1.28)
            h = -.031 if i in (0,14) else rng.uniform(.007,.021)
            if i==13:h *= .317
            w = rng.uniform(.217,.286)
            row = [(x-w,-.013,z+.03),(x-.077,h,z),(x+.081,h+.002,z-.029),(x+w,-.019,z)]
            if last:
                for k,ink in enumerate([RICH,LOAM,LOAM]):
                    shade = [(.51,.49,.96,1.),(.951,.924,.897,1.008),(1.,1.,.622,.612)][k]
                    m.face(tint(ink,rng.uniform(.864,1.072)),
                           [last[k],row[k],row[k+1],last[k+1]],shade=shade)
            last = row
    # Loose straw and dropped grain collect in the outer furrows.
    for _ in range(114):
        x = rng.uniform(-6.051,6.092)
        z = rng.uniform(-8.512,-.661)
        if abs(x)<3.846 and z>-3.732:continue
        ink = rng.choice(STRAW)
        with m.place((x,.0,z),rng.random()*tau):
            for j in range(3):
                t = j*.017
                m.face(ink,[(t,-.013,-.107),(t,.031,.091),(t+.01,.017,.106),(t+.011,-.006,-.147)])
    return m


def bank(m,x,z,yaw,length,rng):
    """A shifting earthen bank, interrupted where the actors enter the field."""
    n = round(length/.348)
    with m.place((x,.0,z),yaw=yaw):
        prev = None
        for i in range(n+1):
            t = length*(i/n-.5)
            u = .128*sin(2.217*i/n+.986*t)+rng.uniform(-.043,.043)
            h = rng.uniform(.091,.168) if i not in (0,n) else -.049
            row = [(t-.064,-.071,u+.512),(t,.087*h,u+.269),(t+.077,h,u+.161),
                   (t,h*1.072,u-.128),(t,-.041,u-.371)]
            if prev:
                for j,col in enumerate((RICH,LOAM,PALE,LOAM)):
                    m.face(tint(col,rng.uniform(.734,1.136)),
                           [prev[j],row[j],row[j+1],prev[j+1]],shade=(.831,.933,1.,.956))
            prev = row
            if i and i<n and i%2==1:
                tuft(m,rng,(t,-.019,u+.128),rng.uniform(.163,.421),5)
            if i%4==2:
                for j in range(4):
                    xx = t+rng.uniform(-.217,.189)
                    zz = u+rng.uniform(-.269,.176)
                    w = rng.uniform(.051,.128)
                    m.profile(tint(PALE,rng.uniform(.594,1.221)),xx,zz,
                              [(-.013,w),(.066,w*1.26),(.103+w*.683,w*.71)],6,caps=True)


def rail(m,at,yaw,n,rng):
    with m.place(at,yaw=yaw):
        prev = None
        for j in range(n):
            x = j*1.326
            z = rng.uniform(-.121,.137)
            high = rng.uniform(.581,1.174)
            m.branch(BARK,(x,-.104,z),(x+.097,high,z+.021),.057,.039,7,caps=True)
            peg = (x+.062,high*.817,z+.018)
            tie(m,peg,.061,REED if j else RED)
            if prev:
                mid = ((x+prev[0])*.5,(peg[1]+prev[1])*.5-.134,(z+prev[2])*.5)
                m.branch(GRAIN,prev,mid,.022,.018,5)
                m.branch(GRAIN,mid,peg,.018,.022,5)
            prev = peg
            tuft(m,rng,(x,-.011,z),.317,6)


def edges():
    rng = Random(1179)
    m = Part()
    bank(m,.0,-8.917,.0,13.316,rng)
    for side in (-1,1):
        bank(m,side*6.887,-3.918,-side*pi*.5,9.427,rng)
        with m.place((side*7.841,.0,-6.741)):
            for j in range(3):sheaf(m,rng,.413*side*sin(j*2.4),.094,.416*cos(j*2.4),
                                     .191,1.+.311*cos(j))
            ginger(m,(.311,-.021,.751),.691,.619,False)
    rail(m,(-3.719,.0,-9.661),.07,8,rng)
    rail(m,(7.316,.0,-4.187),-1.631,5,rng)
    rail(m,(-7.486,.0,-3.46),-1.451,4,rng)
    return m


def stores():
    m = Part()
    # Grain to be winnowed and a reserve of dry, cut leaves for the roof.
    rng = Random(4572)
    for j in range(5):
        sheaf(m,rng,.434*cos(j*2.392),.079,.461*sin(j*2.392),.197,.94+.216*cos(j*2.339))
    jar(m,(-.728,-.006,.561),1.476,LATERITE)
    jar(m,(-.419,-.003,.693),.918,CLAY)
    for j in range(4):
        x = j*.287+.694
        z = .66-.334*j
        tuft(m,rng,(x,.0,z),.519,11)
    return m


def parts():
    return {"MilletStore":granary(),"MilletLand":furrows(),"MilletBanks":edges(),
            "WinterCane":stores()}
