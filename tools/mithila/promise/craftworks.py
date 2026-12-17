"""Timber, rope, rolled silks and vessels for the inhabited streets and pier."""
from math import sin, cos, pi, tau
import numpy as np


def pigments(art):
    art.SURFACES.update({
        "plank":("mango-bark.webp","ba9469"),
        "rubbing":("mango-bark.webp","795343"),
        "rope":("river-stone.webp","f9d8ab"),
        "rope_dark":("river-stone.webp","d1a971"),
        "peacock":("jade-brocade.webp","a5ccdb"),
        "claret":("pomegranate.webp","e3a19c"),
        "violet":("jade-brocade.webp","dea2ed"),
        "marigold":("saffron-silk.webp","eecc83"),
        "flax":("paving.webp","ecdabe"),
        "black_clay":("river-stone.webp","8d7371"),
        "fired":("sandstone.webp","c88978"),
        "slip":("paving.webp","fce7c2"),
        "lime":("river-stone.webp","d0ee73"),
        "mango":("river-stone.webp","83c36b"),
        "pomegranate":("pomegranate.webp","bc9181"),
    })


def line(s,points,width,mat="rope",sides=5):
    # A shared band at each station prevents light leaking through at bends.
    points=np.array(points,dtype=float)
    axis=np.gradient(points,axis=0)
    axis/=np.linalg.norm(axis,axis=1)[:,None]
    normal=np.eye(3)[np.argmin(abs(axis[0]))]
    ring=[]
    for p,v in zip(points,axis):
        side=np.cross(v,normal)
        side/=max(.0001,np.linalg.norm(side))
        normal=np.cross(side,v)
        ring.append([p+width*(cos(i*tau/sides)*normal+sin(i*tau/sides)*side) for i in range(sides)])
    for a,b in zip(ring,ring[1:]):
        for i in range(sides):
            j=(i+1)%sides
            s.face(mat,[a[i],a[j],b[j],b[i]])


def pontoon(s):
    # The supporting logs stay below the waterline when the pontoons
    # gather. The steps and corners remain inside the existing footpath.
    for k in range(9):
        x=(k-4)*.33
        length=4.018-.016*abs(k-4)**2
        s.box("plank" if k%3 else "woodlight",(x,-.087,0),(.324,.166,length),(.276,3.))
        for direction in (-1,1):
            s.box("rubbing",(x,-.121,direction*1.794),(.325,.041,.072))
    for side in (-1,1):
        s.box("rubbing",(0,-.236,1.43*side),(3.14,.21,.26))
        x=side*1.511
        s.box("plank",(x,.012,0),(.126,.372,3.544),(.13,3.))
        s.box("rubbing",(x,.213,0),(.164,.076,3.58),(.31,2.))
        s.box("ochre",(x,.251,0),(.053,.009,3.34))
        for y in (.042,.137):
            s.box("gunmetal",(x+side*.061,y,0),(.026,.028,3.49))
        for sign in (-1,1):
            z=sign*1.561
            p=x*.93
            s.lathe("plank",p,z,[(-.236,.128),(.454,.088),(.542,.116),(.607,.112),(.636,.0)],10)
            s.lathe("gunmetal",p,z,[(.512,.113),(.551,.124)],10)
            s.lathe("edgegold",p,z,[(.603,.118),(.629,.097),(.638,.0)],10)
            # A helix wound under the cleat ends in a dipped handline.
            rings=np.linspace(0.,tau*2.84,28)
            pts=[(p+.119*cos(a),.331+.0075*a,z+.119*sin(a)) for a in rings]
            line(s,pts,.024,"rope_dark",4)
        run=np.linspace(0.,1.,12)
        pts=[(x*.935,.396-.534*t*(1.-t),3.118*(t-.5)) for t in run]
        line(s,pts,.022)
        s.box("ochre",(.552*side,.007,0),(.036,.014,3.967))
    s.box("peacock",(0,.002,0),(1.052,.017,3.963),(1,3))
    # Sparse rivets pin the two short bronze strips into each side.
    for z in (-1.29,1.29):
        for side in (-1,1):
            s.box("gunmetal",(1.049*side,.003,z),(.886,.016,.051))
            for k in range(3):
                s.lathe("ochre",side*(.66+k*.33),z,[(.011,.037),(.023,.027),(.024,.0)],6)
    s.place()


def canopy(s,mat,near):
    for sign in (-1.,1.):
        for side in (-1.,1.):
            x,z=sign*1.833,side*1.046
            s.lathe("plank",x,z,[(.0,.076),(2.724,.047),(2.802,.081),(2.928,.0)],8)
            if near:
                for y in (1.02,2.38,2.473):
                    s.lathe("ochre",x,z,[(y,.082),(y+.064,.081)],7)
    s.box("rubbing",(0,.4,0),(3.84,.73,2.1),(3,1))
    s.box("plank",(0,.79,0),(3.98,.09,2.14),(4,1))
    s.box(mat,(0,.464,1.07),(3.427,.655,.048),(3,1))
    s.box("ochre",(0,.164,1.103),(3.472,.036,.031))
    s.box("rubbing",(0,2.998,0),(4.176,.091,.104),(4,1))
    if near:
        for side in (-1.,1.):
            s.box("plank",(0,2.468,side*1.04),(3.961,.092,.119),(4,1))
            s.limb("rubbing",(-1.905,2.225,side*1.04),(-1.516,2.504,side*1.04),.043,.041,6)
            s.limb("rubbing",(1.905,2.225,side*1.04),(1.516,2.504,side*1.04),.043,.041,6)
        for sign in (-1.,1.):
            s.box("ochre",(sign*1.648,.47,1.103),(.041,.613,.022))
            s.box("brass",(sign*1.841,.118,0),(.241,.2,2.176))
    count=11
    splits=3 if near else 1
    for j in range(count*splits):
        a=j/(count*splits)
        b=(j+1)/(count*splits)
        key=mat if (j//splits)%2==0 else "flax"
        for side in (-1.,1.):
            def point(t,row):
                x=(t-.5)*4.265
                sag=sin(pi*t)**2
                crease=sin(pi*count*t)**2
                height=[3.127-.043*sag,2.69-.107*sag-.064*crease,
                        2.484-.064*sag-.029*crease,2.345-.163*crease-.067*sag]
                reach=[.0,.758,1.412,1.447-.046*crease]
                return (x,height[row],side*reach[row])
            for lo,hi in ([(0,1),(1,2),(2,3)] if near else [(0,2),(2,3)]):
                pts=[point(a,hi),point(b,hi),point(b,lo),point(a,lo)]
                uv=[(a*6,hi*.37),(b*6,hi*.37),(b*6,lo*.37),(a*6,lo*.37)]
                if side<0:pts,uv=pts[::-1],uv[::-1]
                s.face(key,pts,uv)
                if near:s.face(key,pts[::-1],uv[::-1],shade=.628)
            if near and side>0:
                p=np.array([point(a,3),point(b,3)])
                s.face("edgegold",[p[0]-[0,.028,0],p[1]-[0,.028,0],p[1],p[0]])


def thrown(s,centre,width,mat,length):
    # The warp runs continuously over the turn of the counter. The free
    # end gathers along three creases, with a short fringe at the hem.
    along=[(.51,.84),(.964,.844),(1.088,.836),(1.132,.788),(1.143,.66),
           (1.144,.606-length),(1.141,.579-length),(1.145,.55-length)]
    def pt(j,k):
        u=j/18.
        z,y=along[k]
        fall=max(.0,(k-1)/6.)
        ripple=cos(tau*3.21*u+.441*k)
        return np.array([centre+(u-.5)*width+.022*fall*ripple,
                         y+.053*fall*sin(pi*(u-.11))+.013*fall*ripple,
                         z+.031*fall*ripple])
    for j in range(18):
        for k in range(7):
            fabric=("edgegold" if k==5 or j in [0,17] else ("claret" if k==6 else mat))
            coords=[(j,k+1),(j+1,k+1),(j+1,k),(j,k)]
            s.face(fabric,[pt(a,b) for a,b in coords],[(a/16.,b/6.) for a,b in coords],
                   shade=.876+.105*sin(j*.86))
        if j%2!=0:
            p=pt(j,7)
            s.limb("rope",p,p+[.006*cos(j),-.067,.0],.009,.014,4)


def bolt(s,x,y,z,r,mat,near):
    # Roll the fabric around a shaded hollow spindle. Give the last turn
    # a contrasting selvage. Use a single UV chart along the folded roll.
    sides=16 if near else 8
    for i in range(sides):
        def pt(k,depth,radius):
            a=tau*k/sides
            return (x+radius*cos(a),y+radius*sin(a),depth)
        def band(key,a,fa,b,fb,shade=1.):
            s.face(key,[pt(i,a,fa),pt(i+1,a,fa),pt(i+1,b,fb),pt(i,b,fb)],
                   [(i/sides,.0),((i+1)/sides,.0),((i+1)/sides,1.),(i/sides,1.)],shade)
        band(mat,-.551,r,z-.031,r)
        band("ochre",z-.031,r,z,r)
        band(mat,z,r,z+.002,r*.265,.751)
        band("pitch",z+.002,r*.265,z+.003,.002)
        if not near:continue
        band("rope_dark",z-.293,r+.002,z-.255,r+.002)
        band("edgegold",z-.281,r+.003,z-.271,r+.003)
        for n in (.49,.735,.93):
            a=r*(n+.033*i/sides)
            band("rubbing",z+.003,a,z+.003,a-.004,.757)
        band(mat,-.562,.003,-.551,r,.61)


def textiles(s,near):
    thread=["peacock","claret","marigold","peacock","violet"]
    for i,mat in enumerate(thread):
        r=.128+.012*sin(3.67*i)
        bolt(s,(i-2)*.288,.839+r,.861+.111*cos(i*3.49),r,mat,near)
    for i in (1,2):
        bolt(s,(i-1.5)*.288,1.198,.777-.076*i,.131,thread[i],near)
    for sign,mat in [(-1.,"claret"),(1.,"peacock")]:
        c=sign*1.192
        if near:thrown(s,c,.817,mat,.259+.1*sign)
        for j in range(5):
            fold=(.88+.082*j)
            x=c+.023*cos(j*1.13)
            z=.124-.066*sin(j+sign)
            fabric=thread[(j+int(sign))%5]
            s.box(fabric,(x,fold,z),(.783,.078,1.08),(.91,1.2))
            if near:
                s.box("edgegold",(x+.264*sign,fold,z+.544),(.042,.074,.012))
                s.box("marigold",(x-.24*sign,fold,z+.544),(.018,.075,.013))
        if near:
            s.box("rope_dark",(c-.099*sign,1.254,.062),(.044,.026,1.204))
    if near:
        # Swatches and cords hang against the back rail, well behind
        # Malini's gesture when she points out the weavers' colours.
        s.limb('plank',(-1.86,2.179,-1.032),(1.86,2.179,-1.032),.036,.036,7)
        for i in range(7):
            x=(i-3)*.459
            y=1.49+.177*sin(i*3.73)
            mat=thread[(i+2)%5]
            for j in range(6):
                def edge(k,h):
                    return (x+(k-3)*.065,h,-.99+.054*cos(2.84*k))
                a,b=edge(j,y),edge(j+1,y)
                s.face(mat,[a,b,edge(j+1,2.191),edge(j,2.191)],
                       [(j/12,1.),((j+1)/12,1.),((j+1)/12,0.),(j/12,0.)])
                s.face("ochre",[edge(j,y-.034),edge(j+1,y-.034),b,a])

def vessels(s,near,heights):
    for i in range(9):
        row=i//3
        if not near and row==1:continue
        x=(i%3-1)*1.19+(.438 if row==1 else .0)
        z=(row-1)*.621
        y=.839
        h=.46+heights[i]*.49+.269*(2-row)
        r=.239+.056*sin(i*3.61)
        mouth=[.42,.69,.55][(row+i)%3]
        colour=["fired","black_clay","fired","slip","ochre"][i%5]
        def pt(u,v):
            return (y+h*u,r*v)
        lathe=lambda k,shape:s.lathe(k,x,z,[pt(*p) for p in shape],15 if near else 8)
        if not near:
            lathe(colour,[(.0,.59),(.416,1.),(.872,mouth),(.94,mouth+.09),(.97,.0)])
            continue
        lathe(colour,[(.0,.561),(.066,.602),(.208,.887),(.36,1.),(.533,.952),
                      (.617,.839),(.747,mouth),(.863,mouth-.059),(.91,mouth+.044)])
        lathe("fired",[(.896,mouth-.023),(.92,mouth+.138),(.97,mouth+.118),(.987,mouth+.03)])
        lathe("slip",[(.987,mouth+.03),(.988,mouth-.057)])
        lathe("pitch",[(.988,mouth-.057),(.891,mouth-.131),(.791,.0)])
        # Paired slip rings follow the belly across its sharpest point.
        accent="slip" if colour!="slip" else "fired"
        for u in (.385,.453):
            a=1.01-(u-.36)*.278
            lathe(accent,[(u,a),(u+.031,a-.008)])
        lathe("pitch",[(.416,.988),(.453,.981)])
        lathe("ochre",[(.102,.685),(.151,.772)])
        if i in (1,3,6,8):
            for sign in (-1.,1.):
                path=[(x+sign*q*r,y+v*h,z) for q,v in
                      ((mouth-.04,.817),(mouth+.327,.83),(.987,.767),(1.124,.673),(1.127,.573),(.91,.518))]
                line(s,path,.024,colour,5)


def baskets(s,near):
    # Four covered trays of fruit. Leaves at the stalk break up the rim.
    for j in range(4):
        x=(j-1.5)*.945
        s.lathe("rubbing",x,.263,[(.835,.256),(.882,.335),(1.024,.411),(1.084,.382),(1.052,.011)],14 if near else 8)
        if not near:
            s.lathe(["marigold","lime","fired","slip"][j],x,.263,[(1.072,.368),(1.23,.222),(1.26,.0)],8,4)
            continue
        for n in range(5):
            h=.888+n*.041
            r=.352+n*.019 if n<4 else .414
            s.lathe("rope_dark" if n%2 else "wicker",x,.263,[(h,r-.019),(h+.018,r),(h+.032,r-.009)],13)
        for k in range(12):
            a=3.883*k+1.23*j
            r=.266 if k<8 else .114
            cx,cz=x+r*cos(a),.263+r*sin(a)
            h=1.104+.019*sin(k*4.719)+(0 if k<8 else .128)
            colour=["marigold","lime","pomegranate","slip"][j]
            width=.101+.009*sin(k*.82)
            s.lathe(colour,cx,cz,[(h-.094,.028),(h-.056,width*.892),(h+.019,width),
                                   (h+.091,width*.612),(h+.102,.0)],8,shade=.937+.04*cos(k))
            if k%3==2:
                p=np.array([cx,h+.081,cz])
                d=np.array([cos(a),.0,sin(a)])
                b=np.array([-sin(a),.0,cos(a)])
                q=p+.079*d+[.0,.054,.0]
                tip=q+.087*d
                s.face("lime",[p,q+b*.031,tip,q-b*.031])
                s.face("lime",[q-b*.031,tip,q+b*.031,p])
    if near:
        for j in range(4):
            s.lathe("wicker",(j-1.5)*.871,-.506,[(.84,.21),(1.17,.29),(1.27,.16),(1.36,.087),(1.36,.0)],9)


def stall(s,mat,goods,near,heights):
    canopy(s,mat,near)
    if goods=="cotton":
        textiles(s,near)
    elif goods=="pots":
        vessels(s,near,heights)
    elif goods=="fruit":
        baskets(s,near)


def festival_arch(s,near):
    # The lower arch is a garland of folded leaves and flower heads.
    # It sags to just over 2.8 m, above the quivers and the standards.
    for sign in (-1.,1.):
        x=sign*3.55
        s.lathe("plank",x,0,[(.0,.103),(4.72,.071),(4.874,.114),(5.22,.0)],9)
        if near:
            s.lathe("patina",x,0,[(.0,.207),(.094,.226),(.187,.131),(.417,.113)],10)
            s.lathe("ochre",x,0,[(4.11,.113),(4.18,.097),(4.591,.083),(4.622,.132),(4.71,.09)],10)
            s.lathe("edgegold",x,0,[(4.73,.065),(4.92,.108),(5.054,.067),(5.26,.0)],10)
            for j in range(6):
                y=3.944-j*.13
                s.lathe(["marigold","flax","pomegranate"][j//2],x,0,
                        [(y-.07,.105),(y,.152),(y+.061,.112)],10,5)
    for row in range(3):
        length=[1.02,1.257,1.518][row]
        def point(t):
            return np.array([(t-.5)*7.1,4.61-row*.14-length*4.*t*(1.-t),.123*sin(pi*t)*(row-1.)])
        count=52 if near else 19
        for i in range(count):
            a,b=point(i/count),point((i+1)/count)
            mat=["marigold","marigold","marigold","slip","pomegranate","pomegranate","slip"][(i+row*2)%7]
            if not near:
                s.limb(mat,a,b,.079,.078,4)
                continue
            mid=.5*(a+b)
            radius=.111 if row==2 else .082
            # The two halves of each head have different radii and a
            # distinct shadow in the small hollow between the flowers.
            s.limb(mat,a,mid,.048,radius,5)
            s.limb(mat,mid,b,radius,.053,5)
            if row!=2:continue
            if i%5==3:
                s.lathe("gold",mid[0],mid[2],
                        [(mid[1]-.266,.093),(mid[1]-.219,.061),(mid[1]-.157,.048),(mid[1]-.078,.011)],7)
                s.lathe("darkgold",mid[0],mid[2],[(mid[1]-.303,.024),(mid[1]-.24,.016)],6)
                continue
            for sign in [-1.,1.]:
                root=mid+[0.,-.016,.018*sign]
                tip=mid+[.135*sin(i*1.537),-.418-.063*sin(i*1.153),sign*.165]
                side=.57*root+.43*tip
                ridge=side+[0.,.0,sign*.036]
                for direction in (-1.,1.):
                    edge=side+[direction*.066,0.,0.]
                    pts=[root,ridge,tip,edge]
                    mat="mango" if (i+direction)%3==1 else "lime"
                    s.face(mat,pts,shade=.818 if direction<0. else .663)
                    s.face(mat,pts[::-1],shade=.678)
