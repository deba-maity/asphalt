"""Curved petals and wind-bent leaves for the four herb close-ups."""
from math import cos, pi, sin, tau
from random import Random

from mesh import add, sub, mul, cross, unit, tint

PETAL = [('ffb734',10),('fff9ed',10),('f75a37',10),('52c7c9',10)]
LEAF = [('629543',11),('5f904c',11),('8bac44',11),('74a85c',11)]
POLLEN = [('e9752e',12),('f6ae37',12),('ffc351',12),('ffcf56',12)]
STALK = ('6d883d',3)


def sheet(m,paint,section,nx,ny):
    """A double-curved surface with uninterrupted normals across the vein."""
    rows = [[section(i/nx,j/ny) for i in range(nx+1)] for j in range(ny+1)]
    normals = []
    for j,row in enumerate(rows):
        band = []
        for i in range(nx+1):
            side = sub(row[min(nx,i+1)],row[max(0,i-1)])
            rise = sub(rows[min(ny,j+1)][i],rows[max(0,j-1)][i])
            band.append(unit(cross(rise,side)))
        normals.append(band)
    for j in range(ny):
        shade = .517+.478*(j/ny)**.63
        high = .517+.478*((j+1)/ny)**.63
        for i in range(nx):
            indices = [(j,i),(j+1,i),(j+1,i+1),(j,i+1)]
            m.face(paint,[rows[b][a] for b,a in indices],
                   [(a/nx,b/ny) for b,a in indices],[normals[b][a] for b,a in indices],
                   shade=(shade,high,high,shade))


def bract(m,rng,hue,angle,reach,up,base,wide,details):
    d = (sin(angle),.0,cos(angle))
    flank = (cos(angle),.0,-sin(angle))
    bend = rng.uniform(-.741,.781)
    arch = rng.uniform(.28,.57)
    def along(u,t):
        q = 2*u-1.
        w = wide*(.083+.981*sin(pi*t)**.716)
        y = up*(t+arch*sin(pi*t))
        y -= .237*w*abs(q)
        curve = q*w+wide*bend*t*t
        axis = reach*(.316*t+.684*t*t)
        return add(add(base,add(mul(d,axis),mul(flank,curve))),(0,y,0))
    sheet(m,tint(LEAF[hue],rng.uniform(.814,1.073)),along,2,5 if details else 3)


def corolla(m,rng,tip,hue,layer,angle,large):
    d = (sin(angle),0.,cos(angle))
    flank = (cos(angle),0.,-sin(angle))
    length = [.126,.194,.148,.157][hue]*rng.uniform(.91,1.117)
    lift = [.149,.073,.113,.092][hue]*rng.uniform(.739,1.174)
    width = [.059,.061,.076,.071][hue]*rng.uniform(.93,1.17)
    # Half-open inner whorl. A tipped edge and shallow keel catch opposing light.
    length *= .673 if layer else 1.
    lift *= 1.118 if layer else 1.
    width *= .673 if layer else 1.
    lean = rng.uniform(-.643,.516)
    edge = [.931,.641,1.146,1.113][hue]
    tilt = rng.uniform(-.321,.311)
    def petal(u,t):
        q = 2*u-1.
        w = width*(.117+.879*sin(pi*t**edge)**(.461 if hue in (0,2) else .737))
        y = lift*(t*t+.316*t*sin(pi*t))+.029*layer*t
        y += w*(.343*q*q+tilt*q+.117*sin(phase+t*4.316+q))
        r = length*(t+.081*sin(t*pi))-.14*w*q*q
        r -= length*.034*sin(pi*t)**2
        return add(add(tip,mul(d,r)),add(mul(flank,w*q+lean*width*t*t),(.0,y,.0)))
    phase = angle*1.831
    paint = tint(PETAL[hue],rng.uniform(.849,1.124))
    sheet(m,paint,petal,4 if large else 2,5 if large else 3)


def blossom(m,p,size,hue,phase,*,large=False):
    rng = Random(3683+int(phase*2613))
    with m.place(p,phase,size):
        count = 11 if large else 6
        for j in range(count):
            turn = 2.399*j+rng.uniform(-.16,.16)
            t = j/count
            distance = .239-.109*t+rng.uniform(-.034,.033)
            rise = .082+.168*t+rng.uniform(-.016,.013)
            bract(m,rng,hue,turn,distance,rise,(0.,-.018,0.),.048+.018*sin(j),large)
        stem = [(0.,-.081,0.),(-.016,.143,.011),(.0,.28,.029),(.027,.406,.009)]
        for i in range(3):
            m.branch(STALK,stem[i],stem[i+1],.013-.002*i,.011-.002*i,7 if large else 5)
            if i:
                bract(m,rng,hue,i*3.281,.109,.073,stem[i],.027,large)
        tip = stem[-1]
        for layer in range(2 if large else 1):
            n = [7,6,5,7][hue]-layer
            for k in range(n):
                angle = tau*k/n+.53*layer+rng.uniform(-.073,.069)
                corolla(m,rng,tip,hue,layer,angle,large)
        core = POLLEN[hue]
        m.profile(core,tip[0],tip[2],[(.393,.013),(.426,.049),(.451,.039),(.461,.011)],
                  9 if large else 6,caps=True)
        n = 11 if large else 4
        for k in range(n):
            a = k*tau/n
            r = rng.uniform(.036,.057)
            end = add(tip,(r*sin(a),rng.uniform(.081,.143),r*cos(a)))
            m.branch(('ffca6c',12),tip,end,.004,.002,3)
            m.branch(core,end,add(end,(.0,.017,.0)),.008,.004,4,caps=large)
