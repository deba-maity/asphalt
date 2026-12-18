"""The royal viewing platform above the southern gate of Ayodhya."""
from kiln import *
from court import lotus, bronze, gilt, teak, honey, saffron_gold, vermilion, sand


def make():
    m=Mesh('gate_gallery')
    # The exported gate has two piers 8.72 m apart. Carry the deck on
    # those piers and bracket out over the avenue towards the royal city.
    for s in [-1,1]:
        x=4.36*s
        m.box((x,-.841,.047),(1.079,1.277,1.158),sand,8)
        for z in [-1,1]:
            p=array((x,-1.163,.17))
            q=p+array((.0,.94,1.516*z))
            m.beam(p,q,.186,teak,.215,7)
            m.beam(p+east*s*.167,q+east*s*.156,.039,gilt,n=7,mat=2)
        for y,swell in [(-1.303,.011),(-.948,.077),(-.79,.162),(-.61,.229)]:
            m.box((x,y,.033),(1.119+swell,.103,1.133+swell),honey if y<-.7 else saffron_gold,1)
    for y,h,b,d,c in [(-.47,.19,9.93,3.94,teak),(-.31,.174,10.39,4.287,sand),
                      (-.208,.062,10.42,4.312,gilt),(-.134,.098,10.677,4.393,honey),(-.054,.1,10.9,4.551,'a96647')]:
        m.box((0,y,.612),(b,h,d),c,8 if c!=gilt else 2)
    for row in range(6):
        for col in range(15):
            color=['c99364','ca8b59','c48e61','ce9865','c7804f'][(row+col*19)%5]
            m.box(((col-7)*.722,-.003,.59+(row-2.5)*.756),(.718,.006,.751),color,8)
    for x in [-3.51,3.51]:
        m.box((x,.009,.267),(1.488,.016,3.44),vermilion,3)
        for s in [-1,1]:
            m.box((x+s*.681,.018,.267),(.027,.006,3.439),saffron_gold,3)
    # The rail is at hand level. Keep the space between balusters open.
    for x in [-4.92,-2.7,-1.44,.033,1.627,2.842,4.92]:
        m.turn((x,.0,-1.497),[(0,.113),(.096,.137),(.138,.091),(.683,.071),(.744,.117),
               (.794,.097),(.94,.096),(.966,.134),(.995,.034),(1.137,.0)],honey,1,8)
        m.bulb((x,1.071,-1.497),(.084,.11,.084),gilt,2,8,6)
    for y,h,c in [(.089,.17,sand),(.217,.082,honey),(.757,.069,teak),(.834,.1,sand),(.896,.023,gilt)]:
        m.box((.0,y,-1.497),(10.16,h,.182),c,2 if c==gilt else 8)
    m.beam((-5.,.925,-1.497),(5.,.925,-1.497),.069,teak,n=10)
    for j in range(-17,18):
        x=j*.276+.041
        m.turn((x,.216,-1.497),[(.0,.073),(.08,.072),(.146,.038),(.212,.067),(.282,.058),(.35,.036),(.5,.065),(.531,.078)],'df975d',8,7)
        m.beam((x,.411,-1.497),(x,.438,-1.497),.076,gilt,n=7,mat=2)
    for s in [-1,1]:
        for y in [.116,.738,.89]:
            m.box((s*5.,y,.431),(.21,.091,3.991),sand,8)
        for z in [-1.327,-.34,.54,1.38,2.492]:
            m.box((s*5.,.445,z),(.19,.891,.157),honey,1)
        m.box((s*3.234,3.437,.391),(3.862,.214,4.614),teak,8)
        m.box((s*3.234,3.595,.391),(4.164,.136,4.866),sand,8)
        m.box((s*3.243,3.683,.391),(4.412,.062,5.087),gilt,2)
    m.box((.0,3.443,2.264),(7.471,.225,1.392),teak,1)
    m.box((.0,3.617,2.264),(7.771,.148,1.619),sand,8)
    m.box((.0,3.712,2.264),(7.821,.057,1.688),saffron_gold,2)
    for j in range(-7,8):
        lotus(m,(j*.631,3.457,1.542),-along,.097,8)
    # Floral ropes, marigold heads and silk tapes, hung in staggered loops.
    for j in range(3):
        rope=[]
        for i in range(33):
            t=i/32
            p=array((-4.275+(j+t)*2.85,3.19-(.479 if j==1 else .728)*sin(pi*t)**.87,1.552))
            rope.append(p)
            m.bulb(p,(.067,.079,.061),['fcca50','ce4829','ed9732','ed9732','ecb047'][i%5],0,6,4)
            if i%8==0:
                m.beam(p,p-up*.159,.017,bronze,n=6,mat=2)
                m.turn(p-up*.236,[(0,.064),(.039,.046),(.086,.026)],gilt,2,8)
        m.cable(rope,.034,'ea9021',5)
    # A few stray petals brought up from the garland makers' work.
    prng=random.Random(134151)
    for j in range(66):
        x=prng.uniform(-3.27,3.27)
        z=prng.uniform(.62,1.41) if j%3==1 else prng.uniform(-1.386,-1.112)
        m.bulb((x,.018,z),(.031,.008,.022),prng.choice(['df3421','f5cf71','eba62a']),0,5,3)
    silk=Mesh('gate_drapes')
    for sign in [-1,1]:
        points=[]
        for i in range(22):
            t=i/21
            y=.086+3.254*t
            waist=math.exp(-((t-.334)*6.5)**2)
            width=1.727-.992*waist
            mid=sign*(3.133+.422*waist)
            row=[]
            for j in range(34):
                u=j/33
                dy=.079*cos(u*39.1)*max(0.,1.-4.*t)
                row.append(array((mid+width*(u-.5),y+dy,2.133+.091*sin(u*41.2+.427*t)+.062*waist)))
            points.append(row)
        silk.grid(points,vermilion,3)
        for k in [0,2,31,33]:
            silk.cable([r[k] for r in points],.015 if k in [2,31] else .026,saffron_gold,5,2)
        silk.cable([p-along*.025 for p in points[7]],.037,gilt,6,2)
        silk.cable([p-along*.038 for p in points[8]],.034,gilt,6,2)
        silk.cable(points[0],.035,gilt,6,2)
    # Garlands on the two towers overlooking the potters' street.
    rope=Mesh('roof_flowers')
    for j in range(3):
        path=[]
        for i in range(29):
            t=i/28.
            p=array((-4.345+2.897*(j+t),-.751*sin(pi*t),.0))
            rope.bulb(p,(.113,.129,.102),['f4b638','cb2c18','e25e11','eba827'][(i//2)%4],0,5,4)
            path.append(p)
        rope.cable(path,.07,vermilion,6)

    # The queen rewards Manthara with an ornament. Its local Y axis is
    # the axis of the bangle, also used to settle it flat on the floor.
    m=Mesh('reward')
    for s in [-1.,1.]:
        m.cable([(.067*cos(t),s*.012,.067*sin(t)) for t in np.linspace(.0,tau,31)],.006,saffron_gold,7,2)
    m.turn((.0,.0,.0),[(-.013,.067),(.0,.069),(.013,.067),(.013,.065),(-.013,.065)],gilt,2,22)
    for i in range(14):
        n=east*cos(tau*i/14)+along*sin(tau*i/14)
        m.bulb(.07*n,(.008,.011,.01),'b61e38' if i%2==0 else 'f4daa2',7,7,5)
    m.turn((.0,.0,.071),[(-.017,.013),(.0,.018),(.017,.013)],saffron_gold,2,11)
    m.bulb((.0,.0,.087),(.014,.018,.013),'2fa387',7,10,7)
