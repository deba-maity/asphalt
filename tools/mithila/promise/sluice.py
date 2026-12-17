"""A timber lifting wheel in its own stone race. All dimensions in metres.

The wheel and frame use different origins. The rotor turns about local Z
at 1.55 m. The dish of water stays with the braced frame on the ground.
"""
from math import sin, cos, tau
import numpy as np


def paints(art):
    art.SURFACES.update({
        "sal": ("mango-bark.webp", "daae8a"),
        "wet": ("mango-bark.webp", "866955"),
        "heartwood": ("mango-bark.webp", "bd8051"),
        "pitch": ("river-stone.webp", "392929"),
        "gunmetal": ("river-stone.webp", "63534a"),
        "patina": ("river-stone.webp", "6b9392"),
        "ochre": ("river-stone.webp", "df9646"),
        "edgegold": ("river-stone.webp", "ffe490"),
        "stain": ("river-stone.webp", "bda48f"),
    })


def board(s, mat, corners, lo, hi, shade=1., pattern=(1.,1.)):
    """Extrude a counterclockwise four-sided plank in the plane of the rim."""
    a = np.column_stack([corners, np.full(4,lo)])
    b = np.column_stack([corners, np.full(4,hi)])
    x,y = pattern
    uv = [(0,0),(0,y),(x,y),(x,0)]
    s.face(mat, b, uv, shade)
    s.face(mat, a[::-1], uv, shade)
    for i in range(4):
        j = (i+1)%4
        s.face(mat, (a[i],a[j],b[j],b[i]), shade=shade*.915)


def bar(s, mat, start, stop, r0, r1, z, depth):
    a, b = np.asarray(start), np.asarray(stop)
    v = (b-a)/np.linalg.norm(b-a)
    n = np.array([-v[1],v[0]])
    board(s,mat,(a-n*r0,b-n*r1,b+n*r1,a+n*r0),z-depth*.5,z+depth*.5,
          pattern=(.46,1.53))


def turned(s, mat, x, y, profile, sides=16, start=0.):
    """Lengths are along the spindle. A radial shoulder closes a cap."""
    for i in range(sides):
        u, v = tau*i/sides+start, tau*(i+1)/sides+start
        def point(theta, z, r):
            return (x+cos(theta)*r, y+sin(theta)*r, z)
        for (a,r),(b,t) in zip(profile,profile[1:]):
            p = [point(u,a,r),point(v,a,r),point(v,b,t),point(u,b,t)]
            if t==0.: p=p[:3]
            if r==0.: p=p[1:]
            s.face(mat,p,[(i/sides*3.,0.),((i+1)/sides*3.,0.),
                          ((i+1)/sides*3.,.6),(i/sides*3.,.6)][:len(p)])


def wheel(s):
    # Twin rows of scarfed wooden felloes, laced by scoops. A clear inner
    # opening lets the sun through to the post and the opposite set of arms.
    slots = 12
    for j in range(slots):
        a = tau*j/slots
        d = np.array([cos(a),sin(a)])
        n = np.array([-d[1],d[0]])
        def along(r,t=.0):
            return d*r+n*t
        def sector(r0,r1,t0,t1):
            return [r*np.array([cos(a+t),sin(a+t)]) for r,t in
                    [(r0,t0),(r1,t0),(r1,t1),(r0,t1)]]
        for side in (-1,1):
            z = side*.313
            bar(s,"heartwood",along(.109),along(1.336),.073,.046,z,.104)
            bar(s,"sal",along(.332),along(1.137),.044,.022,z+side*.053,.012)
            # A pair of mortises with square bronze collars on the tenon.
            for r,w in ((.36,.072),(1.086,.055)):
                bar(s,"gunmetal",along(r-.021),along(r+.021),w+.008,w+.007,z,.13)
            for k in range(3):
                t = (k-1.5)*tau/slots/3.
                q = t+tau/slots/3.
                board(s,"sal" if j%3 else "heartwood",sector(1.163,1.347,t,q),
                      z-.066,z+.066,.95 if k==0 else 1.,(.29,.61))
                board(s,"wet",sector(1.347,1.378,t,q),z-.076,z+.076)
                board(s,"ochre",sector(1.307,1.327,t,q),z-.072,z+.072)
            for sign in (-1,1):
                x,y=along(1.233,sign*.061)
                pin=.397*side
                turned(s,"gunmetal",x,y,[(pin-.021,.0),(pin-.021,.034),
                                         (pin+.021,.034),(pin+.021,.0)],6)
            bar(s,"patina",along(1.168),along(1.353),.041,.033,z+side*.07,.023)
            x,y = along(1.253)
            turned(s,"gold",x,y,[(.399*side-.018,0.),(.399*side-.018,.025),
                                 (.399*side+.018,.025),(.399*side+.018,.0)],7)
        # The trailing lip is angled into the flow. A clear gap between the
        # paddles and the static posts is required over a full revolution.
        for k in range(2):
            h=1.268+k*.102
            t=.012+.032*k
            board(s,"wet" if k==1 else "sal",
                  [along(h,t-.022),along(h+.099,t+.009),along(h+.099,t+.049),along(h,t+.019)],
                  -.467,.467,pattern=(.32,1.58))
        board(s,"wet",[along(1.451,.055),along(1.478,.065),along(1.46,.153),along(1.429,.147)],-.467,.467)
    turned(s,"heartwood",0,0,[(-.46,.276),(-.319,.26),(-.177,.175),
                                (.177,.175),(.319,.26),(.46,.276)],24)
    turned(s,"wet",0,0,[(-.918,.139),(.918,.139)],16)
    for side in (-1,1):
        z=.458*side
        turned(s,"gunmetal",0,0,[(z-.041,.0),(z-.041,.294),(z+.041,.294),(z+.041,.0)],24)
        z=.511*side
        turned(s,"ochre",0,0,[(z-.024,0.),(z-.024,.246),(z+.024,.246),(z+.024,0.)],24)
        z=.946*side
        turned(s,"patina",0,0,[(z-.05,.0),(z-.05,.174),(z-.019,.199),
                                (z+.019,.199),(z+.05,.174),(z+.05,.0)],20)
        z=side*1.006
        turned(s,"edgegold",0,0,[(z-.022,.0),(z-.022,.124),(z+.022,.124),(z+.022,.0)],18)
        z=side*1.04
        turned(s,"gunmetal",0,0,[(z-.028,0.),(z-.028,.085),(z+.028,.085),(z+.028,.0)],8,.3927)

def stand(s):
    # Darken the lower courses below the waterline. Water spans the
    # space inside the stone cheeks, clear of the wheel's two bearings.
    s.box("pitch",(0,.014,0),(3.56,.046,1.72),(3,2))
    s.ground("water",-1.597,-.625,1.597,.625,.128,(3,1))
    for side in (-1,1):
        s.box("stain",(1.699*side,.065,0),(.224,.25,1.56))
        s.box("stain",(1.709*side,.213,0),(.261,.062,1.64))
        z=side*.756
        for j in range(7):
            x=(j-3)*.529
            s.box("stain",(x,.073,z),(.523,.239,.332))
            s.box("stain",(x,.206,z),(.523,.053,.366))
            if j==3: continue
            s.box("deepstone",(x,.115,z+side*.168),(.515,.119,.02))
        s.box("wet",(0,.312,z),(2.83,.17,.229),(.58,3))
        s.box("heartwood",(0,.978,z),(.253,1.26,.215),(.49,1.62))
        # The fork and twin stays sit outside the scoop ends.
        for direction in (-1,1):
            sign=float(direction)
            bar(s,"sal",(sign*1.116,.358),(sign*.082,1.356),.086,.068,z,.158)
            bar(s,"wet",(sign*.641,.374),(sign*.073,.936),.048,.041,z,.114)
            for x,y in ((sign*1.107,.347),(sign*.244,1.203)):
                at=z+side*.104
                turned(s,"gunmetal",x,y,[(at-.037,.0),(at-.037,.053),(at+.037,.053),(at+.037,.0)],8)
        for h in (.423,.511,1.168,1.235):
            s.box("gunmetal",(0,h,z),(.276,.044,.234))
        for height,depth,span,width in ((1.414,.258,.526,.187),(1.625,.241,.491,.233),
                                        (1.763,.287,.544,.061)):
            s.box("sal" if height<1.72 else "wet",(0,height,z),(span,width,depth))
        for sign in (-1.,1.):
            x=sign*.201
            s.box("gunmetal",(x,1.55,z),(.043,.526,.279))
            s.lathe("ochre",x,z,[(1.8,.048),(1.83,.048),(1.842,.001)],7)
        s.box("wet",(0,1.261,z),(.977,.079,.179),(.72,.3))
        turned(s,"gunmetal",0,1.55,[(z-.154,.152),(z-.154,.226),(z+.154,.226),
                                      (z+.154,.152),(z-.154,.152)],20)
