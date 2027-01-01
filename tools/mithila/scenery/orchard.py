"""The journey home. All crowns use the existing animated branch atlas."""
from math import sin, cos, tau
from random import Random
from mesh import Part, add, sub, mul, unit, tint

BARK = ('715340', 3)


def mango(m, size, ripe, twist):
    """A shouldered fruit, blushed on the sunny cheek. The stone lies
    off-centre and the skin curls back into the stem."""
    with m.place(scale=size,yaw=twist):
        last = []
        for j,(y,x,r,colour) in enumerate([
                (-.19,.041,.009,'e4882b'),(-.171,.019,.043,'ffac28'),
                (-.124,.003,.07,'f9b738'),(-.068,-.006,.077,'fa972a'),
                (-.024,-.006,.068,'ed7f24'),(.005,.0,.038,'c98f2b'),
                (-.007,.0,.008,'916c29')]):
            section = []
            for i in range(7):
                a = tau*i/7
                p = x+r*sin(a),y+.221*r*sin(a),.847*r*cos(a)
                n = unit((sin(a),[-1.4,-.67,-.28,.1,.46,.93,1.4][j],cos(a)))
                shade = .841+.171*cos(a)+.157*sin(2.1*twist)
                section.append((p,n,shade))
            if last:
                for i in range(7):
                    points,normals,shade = zip(last[i-1],last[i],section[i],section[i-1])
                    paint = (colour,0) if ripe else ('deb94b' if j<4 else 'a6b553',0)
                    m.face(paint,points,normals=normals,shade=shade)
            last = section


def orchard():
    m, leaves, fruit = Part(), Part(), Part()
    rng = Random(7176)
    trunk = [(0,-.127,0),(.037,.154,-.078),(.142,1.07,.09),(.021,1.89,.154),
             (-.216,2.61,.171),(-.148,3.763,.268)]
    radii = [.359,.274,.183,.143,.113,.02]
    # Continuous fluted bark avoids seams where the old cylinders met.
    last = []
    for k in range(16):
        j = min(k//3,4)
        t = k/3-j
        pivot = add(trunk[j],mul(sub(trunk[j+1],trunk[j]),t))
        radius = radii[j]+t*(radii[j+1]-radii[j])
        section = []
        for i in range(12):
            a = tau*i/12+.233*sin(k*.638)
            r = radius*(1.+.119*cos(a*5.016)+.067*sin(k*1.431+a*1.737))
            p = add(pivot,(r*sin(a),0,r*cos(a)))
            n = unit((sin(a),.092+.113*sin(.79*k+a),cos(a)))
            section.append((p,n,.86+.099*sin(4.*a+k*.317)))
        if last:
            for i in range(12):
                points,normals,shade = zip(last[i-1],last[i],section[i],section[i-1])
                uv = [(u/9,-q[1]*.973) for q,u in zip(points,[i-1,i,i,i-1])]
                m.face(BARK,points,uv=uv,normals=normals,shade=shade)
        last = section
    for i in range(7):
        a = tau*i/7+.124*cos(3.614*i)
        start = add((.091,.561,-.014),(.113*sin(a),.173*cos(i*1.21),.126*cos(a)))
        base = (.311*sin(a),.141,.32*cos(a))
        m.branch(BARK,start,base,.109,.089,6)
        m.branch(BARK,base,(.438*sin(a+.193),-.04,.449*cos(a+.193)),.096,.043,6)
    for j in range(11):
        angle = 2.4*j
        v = (sin(angle),0,cos(angle))
        side = (cos(angle),0,-sin(angle))
        reach = 1.42-.073*j
        end = add(mul(v,reach),(0,2.19+j*.147,0))
        root = 2+j//4
        origin = add(trunk[root],mul(sub(trunk[root+1],trunk[root]),.074*(j%4)))
        bend = add(add(origin,mul(sub(end,origin),.62)),mul(side,rng.uniform(-.217,.213)))
        m.branch(BARK,origin,add(bend,(0,.049,0)),.102,.059,6)
        m.branch(tint(BARK,1.22),bend,end,.063,.027,6)
        for sign in (-1,1):
            base = add(add(end,mul(side,sign*.363)),(0,.159,0))
            m.branch(BARK,bend,base,.046,.021,4)
            for k in range(7):
                a = angle+tau*k/7
                r = rng.uniform(.719,1.215)
                t = rng.uniform(-.218 if j<3 else -.617,.941)
                tip = add(base,(r*sin(a),t,r*cos(a)))
                half = mul((cos(a),.52*sin(3.61*j+1.716*k),-sin(a)),rng.uniform(.41,.659))
                root = mul(half,.556)
                normal = unit((sin(a),.574+.689*t,cos(a)))
                dye = (.58+.139*cos(a),.49+.022*j+.176*t,.737,(32.+(j+k)%3)/255.)
                leaves.face(dye,[sub(base,root),add(base,root),add(tip,half),sub(tip,half)],
                            uv=[(.019,.981),(.981,.981),(.981,.019),(.019,.019)],
                            normals=[normal]*4,shade=(.58,.58,1.,1.))
            if j>5:
                continue
            for i in range(3):
                p = add(base,mul(side,.121*(i-1)))
                tip = add(p,(.074*cos(j+i),rng.uniform(-.543,-.241),.086*sin(i*1.814)))
                fruit.branch(BARK,base,tip,.014,.007,4)
                with fruit.place(tip):
                    mango(fruit,.866+.207*cos(i*1.812+j*2.18),(j+i)%3!=0,j*1.33+i*2.64)
    return {"FruitTree":m,"FruitCrown":leaves,"Mangoes":fruit}





def jatayu_memorial():
    """A winged stone at the place Jatayu fell, seen from Pushpaka."""
    m = Part()
    basalt = ('665449',11)
    ivory = ('fff3ce',0)
    for i in range(3):
        with m.place(yaw=.091*i):
            m.box(basalt,(0,.112+i*.232,0),(2.861-i*.419,.266,2.3-i*.316),bevel=.141)
    m.profile(('976447',11),0,0,[(.647,.882),(.764,.891),(.812,.669),
                                  (1.514,.462),(1.601,.637),(1.727,.612)],9)
    for side in [-1,1]:
        m.branch(ivory,(0,1.672,.163),(1.041*side,2.006,-.171),.234,.116,8)
        for i in range(7):
            t = i/6
            root = (side*(.168+.778*t),1.726+.251*t,-.18*t)
            tip = (side*(.579+1.464*t),2.033+.741*t*t,-.871-.351*t)
            m.branch(tint(ivory,.81+.188*t),root,tip,.147,.025,6)
        for i in range(8):
            x = side*.796*sin(.411*i)
            z = .794*cos(.411*i)
            m.profile(('f58337',0),x,z,[(.698,.083),(.787,.127),(.871,.057)],5)
    return m


def jatayu_relief():
    """A limestone breast, turned head and overlapping flight feathers.
    Mount directly on JatayuStone, with the very same transform."""
    m = Part()
    ivory = ('f8e6bb', 0)
    umber = ('865937', 0)
    gold = ('e6ad54', 4)
    ash = ('8b725d', 0)
    iris = ('45261c', 0)
    m.profile(ash, 0, 0, [(1.478, .414), (1.539, .551), (1.604, .596)], 16)
    m.profile(gold, 0, 0, [(1.589, .637), (1.616, .669), (1.668, .619)], 16)
    for k in range(16):
        with m.place(yaw=k*tau/16):
            m.branch(umber, (0, .794, .669), (0, 1.514, .477), .043, .037, 5)
            if k % 2 == 0:
                m.branch(gold, (0, .816, .648), (0, 1.249, .561), .027, .043, 5)
    m.profile(ivory, 0, .116, [(1.562, .177), (1.684, .281), (1.786, .299),
              (1.923, .242), (1.969, .197)], 13, caps=True)
    for j in range(5):
        m.branch(tint(ivory, .741+.051*j), ((j-2)*.087, 1.776, -.071),
                 ((j-2)*.196, 1.857-.057*abs(j-2), -.856), .107, .046, 6)
    with m.place((0, 1.837, .163), .91):
        m.profile(ivory, 0, 0, [(-.137, .192), (.119, .206), (.261, .133),
                  (.423, .136), (.541, .096)], 11, caps=True)
        m.profile(ash, 0, .084, [(.271, .146), (.429, .221),
                  (.571, .191), (.62, .133), (.653, .061)], 13, caps=True)
        m.branch(gold, (0, .476, .206), (0, .407, .437), .116, .091, 9, caps=True)
        m.branch(umber, (0, .384, .163), (0, .362, .361), .089, .047, 8, caps=True)
        m.branch(gold, (0, .439, .421), (0, .282, .519), .093, .021, 9)
        for side in (-1, 1):
            m.branch(ivory, (.104*side, .521, .254), (.227*side, .537, -.039), .054, .026, 6)
            m.branch(gold, (.152*side, .469, .19), (.211*side, .469, .196), .061, .051, 9, caps=True)
            m.branch(iris, (.187*side, .469, .198), (.219*side, .469, .202), .033, sides=9, caps=True)
            for i in range(5):
                m.branch(tint(ivory, .76+.059*(4-i)), (.107*side, .361, .194-i*.051),
                         ((.231+.031*i)*side, .099-.027*i, .106-i*.064), .068, .019, 5)
    for s in (-1, 1):
        for i in range(10):
            t = i/9
            start = (s*(.176+.814*t), 1.713+.287*t, .271-.299*t)
            root = (s*(.351+.991*t), 1.849+.41*t, .237-.317*t)
            tip = (s*(.693+1.293*t), 2.053+.638*t*t, -.591-.429*t)
            v = sub(tip, root)
            last = None
            for j in range(6):
                f = j/5
                ridge = add(root, mul(v, f))
                width = .127*(1.-.61*f)+.037*sin(f*3.14)
                vein = (ridge[0], ridge[1]+.041, ridge[2]+.037)
                edge = (s*width, -.021, -.016)
                row = sub(ridge, edge), vein, add(ridge, edge)
                if last:
                    for k in range(2):
                        m.face(tint(ivory, .836+.127*k), (last[k], row[k], row[k+1], last[k+1]),
                               shade=(.797, .96, 1., .917), reverse=s > 0)
                last = row
            m.branch(gold if i % 3 == 0 else ivory, start, root, .093, .076, 7)
    return m





def island():
    from ghats import headwaters, watershed
    ridge, canopy = headwaters()
    divide, high = watershed()
    return {"WesternGhats": ridge, "HillForest": canopy, "JatayuStone": jatayu_memorial(),
            "DistantDivide": divide, "FarPlateau": high}
