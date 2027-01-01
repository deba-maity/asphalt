"""Suvela's two routes to Lanka. Keep the eight arrival points in suvela.gd.

Each neck stretches below its own landing, never the crown. Cut stones,
finger roots and exposed seams stay at the same scale on either route.
"""
from math import cos, pi, sin, tau
from random import Random

from coast import cluster, crown
from contact import contact
from mesh import Part, add, mul, tint
from rivers import tuft
from woodland import fern

SLATE = ('7d6967', 14)
BASALT = ('614f48', 14)
CLAY = ('a6764f', 14)
DUST = ('d4b08a', 7)
GREY = ('98877e', 7)
BARK = ('6c4936', 3)
ROOT = ('855b34', 3)
FRUIT = ('c16940', 0)
LEAF = ('7d9538', 8)


def wall(m, low, high, paint, a, b):
    for j in range(len(low)):
        k=(j+1)%len(low)
        colour=tint(paint,.923+.099*cos(2.871*j)+.053*sin(4.381*j))
        m.face(colour,[low[j],low[k],high[k],high[j]],shade=(a,a,b,b))


def edge(n,seed):
    rng=Random(seed)
    for j in range(n):
        a=tau*(j+rng.uniform(-.16,.16))/n
        chip=.071*sin(4*a+seed)+.048*cos(2*a-seed)+rng.uniform(-.037,.041)
        fall=.099*sin(3*a+seed)+.058*cos(7*a+seed)
        yield sin(a),cos(a),chip,fall


def rock(size,seed,paint):
    """Raked columns under the two ascent paths, normalised to a metre."""
    m=Part()
    spine=list(edge(23,seed))
    last=[]
    for k,(y,r,w,l) in enumerate([
            (0.,1.39,1.43,.638),(.146,1.19,1.37,.719),(.271,1.134,1.12,.838),
            (.293,1.081,1.19,.683),(.359,1.107,1.19,.817),(.536,1.021,.814,.791),
            (.624,1.061,1.232,.886),(.659,1.031,1.264,.669),(.722,.993,1.142,.781),
            (.934,.949,1.088,.873),(1.,.814,1.,.691)]):
        row=[]
        for i,(u,v,chip,fall) in enumerate(spine):
            depth=size*(r+chip*w+.061*sin(2.37*i+1.18*k))
            lift=y+(fall*.431+u*.059)*sin(y*pi) if 0<y<1 else y
            row.append((u*depth+.188*(1.-y),lift,v*depth-.291*(1.-y)))
        if last:
            wall(m,last,row,BASALT if k in (4,8) and seed!=716 else paint,light,l)
        last,light=row,l
    return m


def slabs(m,rng,p,width,height,depth,angle,paint):
    """A broken slab of lava, with planar breaks and chipped edges."""
    along=rng.uniform(-.417,.418)
    lean=rng.uniform(-.227,.212)
    outline=[]
    with m.place(p,angle):
        for j in range(9):
            a=tau*(j+rng.uniform(-.124,.114))/9
            dx=rng.uniform(.727,1.117)
            outline.append((dx*sin(a),dx*cos(a),rng.uniform(-.126,.093)))
        last=[]
        for t,(level,scale,shade) in enumerate([
                (-.26,.967,.491),(.191,.936,.753),(.326,.994,.711),
                (.417,.852,.597),(.796,.917,.827),(.919,.811,.896),(.964,.644,1.)]):
            ring=[]
            for i,(x,z,chip) in enumerate(outline):
                sx=width*(x*scale+along*level)
                sz=depth*(z*scale+lean*level)
                sy=height*(level+.128*x+.066*z+chip+.021*cos(1.3*i+t))
                ring.append((sx,sy,sz))
            if last:
                wall(m,last,ring,paint,l,shade)
            last,l=ring,shade
        top=(width*along,height,depth*lean)
        for j in range(9):
            m.face(paint,[top,ring[j],ring[(j+1)%9]],shade=(1.091,.817,.963))
        return m.transform(top)


def creeper(m,p,rng,fall,phase):
    # Pendulous shoots wrap across overhanging edges. Keep one connected
    # spine with sprouts in paired, alternating directions.
    last=p
    for j in range(7):
        t=(j+1)/7
        tip=add(p,(.123*sin(phase+t*4.913),-t*fall,.112*sin(t*3.981)+.079*t))
        m.branch(ROOT,last,tip,.032-.019*t,.028-.018*t,4)
        direction=1.117 if j%2 else -1.146
        cluster(m,tip,direction+phase*.13,.256+rng.uniform(-.071,.061),tint(LEAF,.991-.351*t))
        last=tip


def cleft():
    """A tilted central spine with patches of fern under the crown."""
    m=Part()
    rng=Random(3861)
    for j in range(13):
        x=(j%3-1)*.91+rng.uniform(-.11,.16)
        z=1.86+.87*(j//3)+rng.uniform(-.21,.24)
        h=7.31-1.139*(z-1.517)-.854*abs(x)
        p=slabs(m,rng,(x,-.224,z),rng.uniform(.572,1.271),h,
                rng.uniform(.937,1.319),-.281+.073*j,rng.choice((SLATE,CLAY,BASALT)))
        if j%2:fern(m,add(p,(0,-.069,.0)),.744,1.2*j,True)
        else:
            tuft(m,rng,p,.516,6)
            creeper(m,add(p,(.0,-.071,.457)),rng,1.19+j*.109,j)
    for i in range(17):
        x=rng.uniform(-1.73,1.91)
        z=6.136+.61*sin(i*.719)
        p=slabs(m,rng,(x,-.126,z),.513,rng.uniform(.311,1.146),.782,.573*i,SLATE)
        tuft(m,rng,p,.186+.117*cos(i),6)
    return m


def foothill():
    """Broad, off-axis rock fans on either side of the hill."""
    m=Part()
    rng=Random(4941)
    for row in range(3):
        for j in range(9):
            x=(j-4)*1.76+rng.uniform(-.291,.261)
            z=1.866*row+.592*cos(j*1.472)
            size=.567+.413*cos(x*.178)
            y=size*(3.469-.933*row+1.261*sin(j*2.267+row))
            p=slabs(m,rng,(x,-.364,z),2.119,y,2.261,.511+1.091*j,
                    rng.choice((BASALT,SLATE,CLAY)))
            for i in range(3):
                tuft(m,rng,add(p,(.081*(i-1),-.04,.083)),rng.uniform(.217,.61),5)
            if j%4==2:fern(m,add(p,(.0,-.09,.0)),.932,row,True)
    return m


def vines():
    """Roots growing down the two visible sides of a climbing ledge."""
    m=Part()
    rng=Random(841)
    for j in range(3):
        p=(.163*(j-1),-.112,.037*j)
        fern(m,p,.562+.143*j,j*1.41,True)
        top=add(p,(.14*sin(j),.141,.191))
        a=add(p,(.197*sin(j),-.117,.463))
        m.branch(ROOT,add(p,(.0,.016,-.091)),top,.071,.059,5)
        m.branch(ROOT,top,a,.074,.046,5)
        creeper(m,a,rng,.61+.381*j,j)
    return m


def chipped(m,rng,p,rx,ry,rz,paint):
    n=rng.randint(6,8)
    last=[]
    base=list(edge(n,rng.randrange(2143)))
    for y,scale,l in ((-.51,.814,.64),(.29,1.,.81),(.728,.631,1.)):
        row=[add(p,((scale+r)*x*rx,(y+c)*ry,(scale+r)*z*rz)) for x,z,r,c in base]
        if last:wall(m,last,row,paint,shade,l)
        last,shade=row,l
    high=add(p,(rx*.21,ry,.0))
    for i in range(n):
        m.face(paint,[high,row[i],row[(i+1)%n]],shade=(1.1,.881,.921))


def crownstone(size,seed,paint,way):
    """The upper metre has a level, uninterrupted boot and hand contact."""
    rng=Random(seed)
    m=Part()
    outline=list(edge(26,seed))
    last=[]
    for t,(y,r,l) in enumerate(((.0,.794,.451),(.182,.944,.612),(.276,1.015,.946),
                                 (.362,.931,.677),(.498,1.04,1.),(.612,1.02,.917),
                                 (.671,.949,1.047),(.719,.831,.966))):
        row=[]
        for j,(u,v,chip,fall) in enumerate(outline):
            width=size*(r+chip+.019*sin(2.74*j+t))
            at=y+.47*fall*(1.-(y/.719)**3)
            row.append((width*u,at,width*v))
        if last:wall(m,last,row,DUST if t==7 else paint,old,l)
        last,old=row,l
    core=[(x*.671,.719,z*.671) for x,_,z in last]
    for i in range(len(core)):
        k=(i+1)%len(core)
        for pts in (((0,.719,0),core[i],core[k]),(core[i],row[i],row[k],core[k])):
            uv=[(x*.47+.12*z,.46*z-.12*x) for x,_,z in pts]
            shades=[1.081-.132*(x*x+z*z)/(size*size)+.071*cos(2.138*x-2.473*z) for x,_,z in pts]
            m.face(way,pts,uv=uv,shade=shades)
    # A broken rim and small tufts approach the landing from below.
    for i in range(7):
        angle=2.398*i+.431
        with m.place(yaw=angle):
            h=rng.uniform(.116,.291)
            chipped(m,rng,(.0,.474,.988*size),.39,h,.193,tint(paint,rng.uniform(.76,1.21)))
            if i%3!=1:
                for j in range(3):
                    tuft(m,rng,(.117*(j-1),.583,.885*size),rng.uniform(.138,.369),6)
            else:
                chipped(m,rng,(.0,.654,.821*size),.197,.168,.149,GREY)
    # A few chips in the upper pavement instead of a smooth disc.
    for j in range(11):
        with m.place(yaw=j*2.391+seed*.22):
            z=size*rng.uniform(.561,.761)
            h=rng.uniform(.027,.061)
            chipped(m,rng,(0,.716,z),h*2.131,h,h*1.544,tint(way,rng.uniform(.534,.801)))
    return m


def saddle():
    """An old landslip below the summit joins the free-standing columns."""
    m=Part()
    rng=Random(889)
    n=37
    perimeter=list(edge(n,819))
    prev=[]
    for k,(height,w,d,shade) in enumerate([
            (-.377,9.29,7.31,.41),(.254,8.99,7.01,.59),(.917,7.681,6.216,.81),
            (1.161,6.962,5.492,.62),(1.526,6.591,5.164,.82),(2.067,5.811,4.997,.91),
            (2.229,5.214,4.157,.57),(3.556,4.677,3.681,.79),(3.91,4.511,3.578,.97),
            (4.274,3.711,3.329,.59),(5.236,3.44,2.922,.87),(6.159,2.191,2.783,.71),
            (6.916,1.13,1.447,.95)]):
        row=[]
        for j,(u,v,chip,fall) in enumerate(perimeter):
            f=1.+chip+.069*sin(j*1.173+k*.749)
            row.append((w*u*f,height+fall*(2.162+.18*cos(j*3.1+k)),v*d*f-1.316))
        if prev:wall(m,prev,row,SLATE if k%3==1 else BASALT,l,shade)
        prev,l=row,shade
    for j in range(n):
        m.face(CLAY,[(0,7.067,-1.36),row[j],row[(j+1)%n]])
    for j in range(16):
        angle=-1.541+.188*j
        with m.place(yaw=angle):
            x=rng.uniform(-1.484,1.61)
            p=(x,-.133,rng.uniform(4.111,5.314))
            chipped(m,rng,p,1.53,rng.uniform(.428,1.121),1.473,CLAY if j%4==0 else SLATE)
    return m


def roots(m,rng,tip):
    for j in range(8):
        theta=2.371*j
        root=(.62*cos(theta),-.117,.62*sin(theta))
        ankle=(.42*cos(theta),.327+rng.uniform(-.196,.391),.422*sin(theta))
        m.branch(ROOT,tip,ankle,.13,.074,6)
        m.branch(BARK,ankle,root,.082,.049,6)
        m.branch(BARK,root,add(root,(.177*cos(theta),-.691,.171*sin(theta))),.046,.012,5)


def fig():
    """A wind-grown fig bends over the downslope side of the path."""
    m=Part()
    rng=Random(792)
    elbow=(.397,.689,.096)
    fork=(.716,1.367,.157)
    m.branch(BARK,(-.061,-.491,0),elbow,.211,.17,9,caps=True)
    m.branch(BARK,add(elbow,(-.036,-.065,0)),fork,.166,.194,8,caps=True)
    roots(m,rng,elbow)
    for j in range(5):
        a=2.37*j
        knuckle=add(fork,(.784+.717*cos(a),.483+.121*j,.946*sin(a)))
        tip=add(knuckle,(.341*cos(a),.436,.271*sin(a)))
        m.branch(BARK,fork,knuckle,.113,.071,7)
        m.branch(BARK,knuckle,tip,.079,.024,6)
        spread=.561+.126*sin(a*1.862)
        crown(m,rng,tip,spread)
        for t in range(11):
            phase=t*2.398+j
            stem=add(tip,(.896*spread*sin(phase),spread*rng.uniform(.019,.377),.896*spread*cos(phase)))
            cluster(m,stem,phase,rng.uniform(.297,.511),tint(LEAF,rng.uniform(.639,1.18)))
        if j%2==0:
            for k in range(3):
                anchor=add(knuckle,(.021*k,.0,.019*k))
                end=add(anchor,(.061,-rng.uniform(.417,1.301),-.074))
                m.branch(ROOT,anchor,end,.018,.009,4)
                m.profile(FRUIT,end[0],end[2],[(end[1]-.107,.012),(end[1]-.065,.052),(end[1],.027)],5,caps=True)
    return m


def spur():
    """Rubble and ferns on the unbroken backs of the stepping stones."""
    m=Part()
    rng=Random(918)
    for j in range(4):
        p=(.143*cos(j*1.61),-.084,.487*(j-1.5))
        h=.231+.291*sin(pi*j/3)
        chipped(m,rng,p,.416,h,.418,SLATE if j%2 else CLAY)
        for t in range(3):
            tuft(m,rng,add(p,(-.143,.114,.13*(t-1))),rng.uniform(.267,.564),7)
    return m


def brush():
    """Low, wind-bent thickets at the foot of the landslide."""
    m=Part()
    rng=Random(6913)
    for j in range(3):
        a=2.397*j
        base=(.31*cos(a),-.148,.319*sin(a))
        fork=(.733*cos(a),1.332+.428*j,.881*sin(a))
        tip=add(fork,(.39*cos(a),.481,.328*sin(a)))
        m.branch(BARK,base,fork,.143,.079,7)
        m.branch(BARK,fork,tip,.093,.061,6)
        crown(m,rng,tip,.812)
        for k in range(4):
            v=mul((cos(a+k),.227,sin(a+k)),.931)
            cluster(m,add(tip,v),a+k,.576,tint(LEAF,.829+.127*sin(k)))
        tuft(m,rng,(cos(a),.0,sin(a)),1.391,8)
        chipped(m,rng,(.791*cos(a),-.047,.797*sin(a)),.561,.641,.681,CLAY)
    return m


def shade():
    m=Part()
    contact(m,(.0,.0,-.744),(10.726,7.887),.721,count=22,solid=.731)
    return m


def parts():
    return {"SuvelaBed":saddle(),"SuvelaShade":shade(),
            "SuvelaCleft":cleft(),"SuvelaFoot":foothill(),"SuvelaVines":vines(),
            "SuvelaSteep":rock(1.593,987,SLATE),"SuvelaFace":crownstone(1.593,987,SLATE,GREY),
            "SuvelaClimb":rock(1.841,716,CLAY),"SuvelaTrail":crownstone(1.841,716,CLAY,DUST),
            "SuvelaCore":rock(2.428,644,BASALT),"SuvelaPeak":crownstone(2.428,644,BASALT,DUST),
            "SuvelaFig":fig(),"SuvelaSpur":spur(),"SuvelaBrush":brush()}
