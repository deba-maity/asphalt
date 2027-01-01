"""The dry rock chamber and sight-line covers in the Dandaka refuge."""
from math import sin, cos, pi
from random import Random
from mesh import Part, add, mul, tint
from woodland import SLATE, GREY, ledge, fern, ginger
from contact import contact
from rivers import tuft, stone

WET = ('545552',14)
DARK = ('3d3833',14)
BARK = ('835533',3)
MOSS = ('616c3a',8)
LEAF = ('8ca546',8)


def vine(m, root, yaw, length, rng):
    with m.place(root,yaw,scale=length):
        def point(t):
            return (.076*sin(4.1*t),-.097-.89*t,.053*cos(7.8*t)+.061*t)
        for j in range(8):
            start = point(j/8)
            end = point((j+1)/8)
            m.branch(('826143',8),start,end,.023-.002*j,.022-.002*j,4)
            if j==0:
                m.branch(BARK,(0,.057,-.116),start,.034,.031,5)
                continue
            for side in (-1,1):
                if rng.random()<.231:continue
                a = side*(1.011+.57*sin(j*.93))
                reach = .123+.051*sin(j*1.536)
                axis = mul((sin(a),.0,cos(a)),reach)
                tip = add(start,add(axis,(0,-.156,0)))
                belly = add(start,add(mul(axis,.728),(0,-.052,.019)))
                width = mul((cos(a),0,-sin(a)),.067)
                mid = add(belly,(0,.026,0))
                for sign in (-1,1):
                    edge = add(belly,mul(width,sign))
                    dye = MOSS if j%2 else LEAF
                    for reverse in (False,True):
                        m.face(dye,[start,mid,tip,edge],shade=(.533,.971,.782,.631),reverse=reverse)


def shell(m):
    """One closed arch. Its inner contour continues into the roof and
    down the far side, so entering from either forest path shows solid rock."""
    levels = [(1.66,2.131,-6.61,.354), (1.81,2.336,-5.733,.394),
              (2.174,2.476,-4.697,.474), (2.147,2.702,-4.213,.49),
              (2.381,2.856,-3.672,.603), (2.29,2.984,-3.316,.734),
              (2.536,3.162,-3.203,.74), (2.91,3.754,-3.304,.861),
              (3.391,4.028,-3.786,.919),(3.461,4.318,-4.613,1.),
              (3.539,4.119,-5.173,.957),(3.561,3.683,-6.592,.914),
              (3.41,3.006,-6.843,.781)]
    count = 26
    previous = []
    lip = []
    for i,(rx,ry,depth,value) in enumerate(levels):
        ring = []
        for j in range(count+1):
            phi = pi*(j+.174*sin(j*3.16))/count
            h = max(.0,sin(phi))**.71
            wave = .075*sin(7.73*phi+i*.71)+.054*sin(16.71*phi+.687*i)
            x = (rx+wave)*cos(phi)+.179*h*sin(3*phi+.687)
            y = -.186+ry*h+.104*h*cos(5.314*phi)+.064*h*sin(11.79*phi+i*.46)
            z = depth+.116*sin(j*.717+i*.816)+.072*h*cos(6.07*phi-.832*i)
            ring.append((x,y,z))
        if i in (0,len(levels)-1):
            for j in range(count):
                m.face(DARK if i==0 else WET,[(.0,-.173,depth),ring[j],ring[j+1]],
                       shade=(value*.641,value*.736,value),reverse=i!=0)
        if i==6:lip = ring
        if previous:
            for j in range(count):
                pigment = GREY if i>5 else WET
                dye = tint(pigment,.971+.109*sin(j*1.713+i*.22))
                m.face(dye,[previous[j],ring[j],ring[j+1],previous[j+1]],
                       shade=(old,value,value,old))
        previous,old = ring,value
    return lip


def chamber():
    m, shadow = Part(), Part()
    rng = Random(679)
    lip = shell(m)
    contact(shadow,(0,0,-4.771),(4.721,2.873),.877,solid=.611,count=21)
    contact(shadow,(.39,0,-3.431),(3.713,2.383),.541,solid=.39,count=16)
    for sign in (-1,1):
        for j in range(6):
            z = -3.832-j*.451
            height = 2.682+.512*cos(.893*j+sign)
            x = sign*(3.202+.163*cos(j*1.167))
            ledge(m,rng,(x,-.126,z),(.616,height,.527),SLATE,9,False,-.143*sign)
            p = (x-sign*.63,-.31,z)
            ledge(m,rng,p,(.642,.723,.761),WET,9,False,.061*sign)
        for j in range(7):
            x = sign*(3.711-j*.27)
            z = -3.461-.291*sin(j*.83)
            r = rng.uniform(.237,.376)
            ledge(m,rng,(x,-.117,z),(r,r*1.137,r*.883),GREY,7,True)
        for j in range(7):
            point = (sign*(2.516+.301*sin(j)),.141,-3.571+.512*cos(j*.841))
            if j%2==1:
                fern(m,point,rng.uniform(.391,.811),j*.63,True)
            else:
                tuft(m,rng,point,rng.uniform(.251,.441),6)
        # A dark rear ledge and a half-buried scree fan are visible beyond
        # the characters in both listening angles.
        ledge(m,rng,(sign*1.118,-.061,-6.263),(1.116,.813,.724),DARK,9,False)
        for i in range(24):
            at = (sign*rng.uniform(.19,2.07),-.018,rng.uniform(-5.91,-2.871))
            r = rng.uniform(.047,.207)
            stone(m,rng,at,(r,.47*r,.721*r),6)
    for i in (2,3,5,6,8,11,12,16,17,20,21,23,24):
        base = lip[i]
        length = .239+.96*abs(cos(pi*i/26))**1.27
        vine(m,base,rng.uniform(-.571,.565),length,rng)
    # Broken bedding courses become a much lower gully on the back.
    # Keep the footprint inside the existing 8 x 4 m camera obstacle.
    for i in range(9):
        x = (i-4)*.647
        height = 3.519-.163*x*x-.222*x+.243*cos(i*2.741)
        p = ledge(m,rng,(x,height,-4.82+.31*sin(i*2.21)),(.962,1.27,.879),SLATE,9,False,-.09)
        if i%3:
            ginger(m,p,.674+.291*sin(i),i*.46,False)
        else:
            fern(m,p,.697,i*1.036,True)
    # Thin scree tongues run up the outer sides of both cover rocks. The
    # walkable slot behind them extends to x ±3.47, z −2.036.
    for side in (-1,1):
        for j in range(9):
            u = j/8
            x = side*(4.069-.193*sin(j*.716))
            z = -4.17+5.1*u
            width = .391+.331*max(0,1-u*3)
            h = 2.541*(1-u)**3+.331+.196*cos(j*2.37)
            ledge(m,rng,(x,-.036,z),(width,h,.629),GREY,8,j>3,-.09*side)
            if j%2==0:
                contact(shadow,(x,0,z),(.952,1.21),.691,solid=.419)
            p = (x+side*.377,-.011,z+.36)
            tuft(m,rng,p,.552+.203*sin(j*.81),6)
            if j%3==0:
                ginger(m,(x-.371*side,-.031,z-.114),.913,j*.899,True)
        for j in range(19):
            pos = (side*rng.uniform(.19,3.76),-.019,rng.uniform(-3.366,1.092))
            r = rng.uniform(.05,.129)
            stone(m,rng,pos,(r,.33*r,.731*r),6)
    return m, shadow


def screen(side):
    """A low wing wraps each cover marker. Keep a clear crouching point
    at x ±2.614, z -1.387 and the turn towards the entrance at x ±1.1."""
    m, shade = Part(), Part()
    rng = Random(891+side)
    x = 2.396*side
    z = .777
    ledge(m,rng,(x,-.126,z),(.909,1.725,.784),SLATE,11,False,.188*side)
    ledge(m,rng,(x+.793*side,-.178,z+.294),(.711,1.434,.791),GREY,10,False,-.171*side)
    ledge(m,rng,(x+1.413*side,-.098,z+.581),(.841,1.116,.673),WET,9,False,.098*side)
    ledge(m,rng,(x-.431*side,-.194,z+.163),(.47,1.064,.654),WET,9,False,.179*side)
    contact(shade,(x+.442*side,0,z+.319),(2.36,1.439),.792,-.451*side,solid=.63)
    for j in range(13):
        a = j*2.41
        d = rng.uniform(.179,.49)
        p = (x+side*(.519+1.331*sin(a)),-.074,z+.351+.792*cos(a))
        ledge(m,rng,p,(d,.817*d,.77*d),WET,6,True)
        if j%4==0:
            fern(m,p,.791,a,True)
        elif j%2:
            ginger(m,p,.461,a,False)
    vine(m,(x+.147*side,1.517,z+.414),.157,.763,rng)
    return m, shade


def parts():
    arch,ink = chamber()
    result = {"RockShelter":arch, "ShelterShade":ink}
    for sign,direction in [(-1,"West"),(1,"East")]:
        wall,shadow = screen(sign)
        result[direction+"Screen"]=wall
        result[direction+"ScreenShade"]=shadow
    return result
