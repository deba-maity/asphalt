"""The seal at Mayavi's cave, viewed twice from opposite sides.

The outside scene uses z > -3.077, the inside scene z < -5.32.
The opening lets Vali take the same route into daylight when the stone
moves. The crossing plane and crest height are shared by both accounts.
"""
from math import sin, cos, tau, pi
from random import Random

from mesh import Part, add, mul, tint, unit
from coast import spur, cluster
from contact import contact
from pampa import vines, SLATE, WARM, MOSS
from rivers import stone, tuft
from streambed import spray
from woodland import fern

BASALT = ('554d49',14)
GNEISS = ('796854',14)
VEIN = ('b88d60',14)
OCHRE = ('9a724e',14)
FLINT = ('65717a',14)
DARK = ('373440',14)
COPPER = ('8d5031',0)
LEAF = ('698e3e',8)
HERB = ('63864b',8)
ROOT = ('644929',3)
MOUTH = (.05,1.11,-3.886)
# The first and last two points lie below the ground. Keep these
# shoulders straight so the silhouettes of the actors read at the lip.
OPENING = [
    (-.896,-.43),(-.889,-.043),(-1.051,.274),(-1.137,.517),
    (-1.194,.784),(-1.171,.939),(-1.099,1.243),(-1.126,1.527),
    (-1.041,1.677),(-.931,1.983),(-.728,2.163),(-.651,2.243),
    (-.529,2.418),(-.369,2.471),(-.086,2.454),(.127,2.503),
    (.382,2.472),(.487,2.463),(.647,2.258),(.836,2.129),
    (.934,1.916),(1.037,1.728),(1.093,1.503),(1.113,1.236),
    (1.061,.952),(1.129,.674),(1.037,.314),(.867,-.029),(.891,-.337)]


def seal():
    """Round enough to roll with the existing movement, broad and nearly
    flat at both faces. The two bands of silica travel with the rotating rock."""
    m = Part()
    count = 31
    contour = []
    for j in range(count):
        a = tau*(j+.107*sin(6.231*j))/count
        u,v = sin(a),cos(a)
        r = (abs(u)**3.037+abs(v)**3.037)**(-1/3.037)
        rise = 1.414+.136*max(.0,v)**4
        contour.append((1.327*r*u,rise*r*v,.034*cos(3.88*a)+.026*cos(8.17*a)))
    def point(u,v,noise,z,k):
        bump = .029*sin(8.34*u+4.237*z)+.034*sin(6.541*v+2.381*u)
        size = k*(1.+noise+.026*sin(3.671*z+u*2.182-v*4.041))
        bow = max(.0,1.-k)
        return (u*size+.037*z-.239*bow, v*size-.047*z+.471*bow,
                .81*(z+bump*k+.031*k*v+.061*bow*sin(2.741*u+v*.421)))
    bands = [(-.706,.215,.817,GNEISS),(-.649,.56,.81,WARM),(-.618,.727,.87,WARM),
             (-.543,.873,.916,GNEISS),(-.391,.969,.923,GNEISS),(-.224,.981,.857,WARM),
             (-.157,1.011,1.,VEIN),(-.131,.996,.673,BASALT),(.184,1.026,.887,GNEISS),
             (.324,.953,.747,SLATE),(.462,.949,.91,WARM),(.521,.849,.817,SLATE),
             (.603,.779,.932,WARM),(.654,.691,.817,OCHRE),(.701,.253,.881,GNEISS)]
    prev = []
    for z,k,light,ink in bands:
        edge = [point(*p,z,k) for p in contour]
        for j in range(count):
            if prev:
                colour = tint(ink,.93+.121*sin(j*.638+z*4.859)+.029*cos(j*3.741))
                m.face(colour,[prev[j-1],prev[j],edge[j],edge[j-1]],shade=(last,last,light,light),reverse=True)
            if k==bands[0][1] or k==bands[-1][1]:
                centre = (-.216,.416,z*.831)
                m.face(ink,[centre,edge[j],edge[j-1]],reverse=z<.0)
        prev,last = edge,light
    return m


def threshold(m):
    """A connected stone shell with flared inner walls. The inside and outside share a narrow, continuous closing lip."""
    rim = []
    for i,(x,y) in enumerate(OPENING):
        s = (i-14)/14
        a = s*1.871
        u = sin(a)*5.91+.46*sin(9.12*a)-.58
        v = 5.17*cos(a)+.36*cos(16.124*a)+.38
        rim.append((x,y,u,v))
    prev = []
    # Negative run projects an overhang on the upper arc only. The
    # luminous exterior and blue-black chamber meet on the same rim.
    for depth,width,bounce,col in [
        (-5.214,.861,.864,SLATE),(-4.886,.737,.887,MOSS),
        (-4.684,.694,1.111,WARM),(-4.578,.411,.913,GNEISS),
        (-4.679,.397,.716,BASALT),(-4.446,.287,.886,WARM),
        (-4.277,.199,.847,SLATE),(-4.376,.167,.711,BASALT),
        (-4.284,.113,.897,VEIN),(-4.317,.091,.918,GNEISS),
        (-4.336,.031,.813,SLATE),(-4.261,.0,.616,BASALT),
        (-4.511,.014,.661,BASALT),(-4.683,.038,.841,GNEISS),
        (-4.737,.081,.941,SLATE),(-4.883,.123,.819,FLINT),
        (-4.914,.211,.763,BASALT),(-5.047,.383,.929,FLINT),
        (-5.256,.463,.837,FLINT),(-5.764,.477,.577,BASALT)]:
        row = []
        for i,(x,y,u,v) in enumerate(rim):
            high = min(1.,max(.0,(y-1.99)*3.56))
            exposure = min(width*5.32,1.)
            crown = (.331+.287*sin(i*1.941+depth))*high
            a = .05+x+width*(u-x)+.047*sin(i*2.528+width*2.117)*exposure
            if depth< -4.901 and width<=.48 and x>.64:
                a+=min(.481,(x-.64)*1.061)
            h = y+width*(v-y)+.073*cos(i*.667+width*3.567)*exposure
            z = depth+exposure*(.134*sin(i*1.143+depth*1.9)+crown)
            row.append((a,h,z))
        if not prev:outer=row
        if prev:
            for i in range(1,len(row)):
                m.face(tint(col,.927+.083*sin(i*1.663)),
                       [prev[i-1],row[i-1],row[i],prev[i]],shade=(lo,bounce,bounce,lo))
        prev,lo = row,bounce
    return prev,outer


def chamber(m,rim):
    """The camera can look from z=-11.116. Keep the tall blue passage
    open around it, including the reverse angle of the tale."""
    prev = rim
    for j in range(1,24):
        row,colour = [],[]
        for i in range(len(rim)):
            a = (i-14)*1.876/14
            bend = sin(i*.741+j*.516)+.656*cos(i*1.771-j*.928)
            width = 4.338+.28*sin(j*.621)+.228*bend
            z = -5.72-.43*j+.092*sin(j*.663+i*1.216)
            h = .47+cos(a)*(4.627+.241*bend)+.078*cos(3.222*i)
            x1 = .386+width*sin(a)+.317*sin(j*.616)
            t = min(1.,j*.44)
            point = (x1,h,z)
            row.append(add(mul(rim[i],1.-t),mul(point,t)))
            colour.append(.834*max(.19,1.06-.058*j)*(.89+.163*cos(i*.719+j*.544)))
        for i in range(1,len(row)):
            ink = DARK if j%7==0 or i%5==1 else FLINT
            k = colour[i]
            m.face(ink,[prev[i-1],row[i-1],row[i],prev[i]],shade=(k,k*.807,k*.89,k))
        prev = row
    for i in range(len(prev)):
        m.face(('11131d',14),[prev[i-1],(.0,1.017,-17.),prev[i]])


def overhang(m,outer):
    """A winding crown over the chamber. The leading edge joins the
    moulded threshold ring. The high flanks merge into the outcrops."""
    prev = outer
    for j in range(1,11):
        row = []
        for i,p in enumerate(outer):
            wave = .19*sin(.438*i+1.183*j)+.074*cos(2.231*i-.486*j)
            a = (i-14)*1.853/14
            width = 6.784+.517*sin(j*.714)+.721*wave
            h = (7.81+.814*sin(j*.483))*cos(a)+.539+.65*wave
            q = (width*sin(a)-.385,h,-5.216-1.19*j+.221*wave)
            t = min(1.,.513*j)
            row.append(add(mul(p,1.-t),mul(q,t)))
        for i in range(1,len(row)):
            m.face(GNEISS if j%3 else MOSS,[row[i-1],prev[i-1],prev[i],row[i]],
                   shade=(.827,.793,.941,.894))
        prev = row


def weather(m,canopy,shade):
    """Mossy roots and a fractured granite outcrop curling forward.
    Keep the right pocket clear through the entire roll of the seal."""
    rng = Random(63187)
    for side in [-1.,1.]:
        for j in range(9):
            x = side*(5.341+.914*cos(j*2.344)+.376*side)
            z = -5.38-1.076*j
            width = 1.66+.276*sin(3.128*j)
            rise = 5.377+1.566*sin(j*3.714+side)
            if j==0:
                x = side*(5.938 if side>0 else 4.796)
                z = -4.17
            spur(m,rng,(x,-.49,z),(width,1.697),rise,SLATE if j%3 else GNEISS,
                 top=MOSS,count=8)
        for j in range(5):
            x = side*(3.621+.426*j+.147*sin(j*1.313))
            if side>.0:x+=.943
            z = -3.348+.313*j-.636*sin(j*2.119)
            h = .911+.473*cos(j*1.749)
            spur(m,rng,(x,-.142,z),(.661,.919),h+.213,SLATE,count=7,top=MOSS)
            tuft(m,rng,(x,-.012,z+.817),.633+.223*cos(j),9)
            fern(m,(x,.042,z+.727),.791,j*1.837,True)
            contact(shade,(x,.0,z),(2.483,1.811),.671,solid=.314)
        for j in range(5):
            x = side*(1.99+.476*j)
            y = 3.476+.376*cos(4.211*j)
            z = -4.167-.078*j
            if j<=1:y+=.747
            spur(m,rng,(x,y-.521,z),(.853,.814),1.275,SLATE,top=MOSS,count=7)
            for k in range(4):
                p = (x+.117*k-.223,y-.028*cos(k),z+.494)
                length = .877+.521*cos(j*2.646+k*1.314)
                if side>0.:length*=.47
                vines(m,rng,p,length,pi)
            twig = (x,y+.16,z-.229)
            crown = add(twig,(side*.321,.629,.436))
            m.branch(ROOT,twig,crown,.064,.026,5)
            for k in range(6):
                turn = tau*k/6+.61*j
                spray(canopy,crown,turn,1.117,.646,.591+.426*cos(k*2.161),
                      rng.randrange(3),.632+.183*cos(k*3.617))
            cluster(m,crown,side*.413,.931,LEAF)
    for j in range(9):
        x = -2.417+.531*j
        y = 3.716+.264*cos(3.163*x)+.156*sin(9.334*x)
        z = -4.161+.079*sin(4.361*j)
        if x>-.46:y+=.143
        for k in range(3):
            a = (x+.093*k,y+.366,z-.296)
            b = add(a,(.143*sin(j),-.591,.614))
            c = add(b,(.123*cos(j),-.264-.173*cos(k*1.781+j*1.634),-.039))
            m.branch(ROOT,a,b,.074,.054,4)
            m.branch(ROOT,b,c,.053,.023,4)
            cluster(m,c,.453*j,.373,HERB)
    for j in range(18):
        x = -1.452-.349*(j%6)+.053*sin(j)
        z = -3.311+.896*(j//6)+.14*cos(j*2.963)
        if x> -1.807 and z> -2.487:continue
        h = .149+.073*cos(j)
        stone(m,rng,(x,.019,z),(.216,h,.233),7)
        tuft(m,rng,(x-.114,.0,z),.276,7)


def drapery(m):
    """Wet calcite lips form where the chamber widens behind the stone."""
    rng = Random(7516)
    for side in [-1.,1.]:
        for j in range(17):
            z = -5.476-j*.558
            x = side*(3.827+.374*sin(j*2.38))+.316
            h = rng.uniform(1.937,4.736)
            width = rng.uniform(.49,1.084)
            spur(m,rng,(x,-.361,z),(width,.93),h,DARK if j%2 else FLINT,count=7,top=SLATE)
            if j>=10:continue
            for k in range(4):
                u = side*(2.077+.236*k+rng.uniform(-.181,.263))+.297
                high = 2.177+.277*k+.381*sin(k+j*3.617)
                low = .151+.127*cos(j)+.134*k+.214*rng.random()
                rise = high+.737*cos(j*1.311+k*1.792)
                m.profile(tint(FLINT,.764+.247*cos(j)),u,z,[
                    (rise,.017,.916),(rise+.281,.063,.814),(rise+.733,.096,.846),
                    (rise+.874,.163,.751),(5.591,.296,.591)],6,flutes=.236)
                if k>=2 and j%3!=1:
                    for i in range(3):
                        h = low*(.72+.949*rng.random())
                        q,v = u+.059*i,z+.131*i
                        m.profile(tint(FLINT,.769+.129*i),q,v,[(-.117,.196,.43),
                                  (.167,.114,.64),(h,.071,.867),(h+.143,.019,1.)],6,caps=True)
            for k in range(3):
                u = (2.881 if side>0 else 2.037)+rng.uniform(-.173,.527)
                r = rng.uniform(.113,.421)
                h = rng.uniform(.16,.51)
                spur(m,rng,(side*u,-.116,z+.217*k),(r,r*1.483),h,DARK,count=6,top=FLINT)


def daylight(m,canopy,shade):
    """A broken sunlit shelf and a fallen sal tree on the far side of
    the path. This is the view Vali recovers when the stone rolls clear."""
    rng = Random(53307)
    for j in range(11):
        x = j*.934-4.583
        z = 8.416+.741*sin(j*1.471)+.317*sin(j*3.344)
        rise = 1.017+.456*cos(j*1.732)+.096*x*x
        spur(m,rng,(x,-.219,z),(1.146,1.137),rise,WARM,top=MOSS,count=6)
        tuft(m,rng,(x,.0,z-1.231),.611+.273*sin(1.411*j),8)
        if j%2:
            fern(m,(x,.0,z-1.138),.966,x,True)
        for k in range(7):
            turn = .916*k+1.303*j
            spray(canopy,(x,rise*.59,z+.146),turn,1.193,.712,
                  .42+.637*cos(k*1.714),rng.randrange(3),.697+.313*sin(j*1.725))
        contact(shade,(x,.0,z),(1.316,1.844),.811,solid=.417)
    a,b = (-3.734,.677,6.693),(.937,.247,7.141)
    m.branch(ROOT,a,b,.256,.173,9,caps=True)
    m.branch(('957954',3),b,add(b,(.012,.0,.0)),.156,.139,8,caps=True)
    for t in [.177,.294,.577]:
        p = add(mul(a,1.-t),mul(b,t))
        q = add(p,(.751,.331,-.473))
        m.branch(ROOT,p,q,.114,.047,6,caps=True)
        spray(canopy,q,1.19,.917,.57,.117,1,.91)
    contact(shade,(-1.384,.0,6.719),(3.074,.729),.617,solid=.38)


def soil():
    """A dark floor tapering into the district ground. Neither the marked
    trail nor the moving feet sink into the rock where the camera turns."""
    m = Part()
    rows = [(-17.49,.024,.146),(-11.613,.016,.209),(-9.74,.009,.184),
            (-7.412,.006,.317),(-5.373,.004,.277),(-4.164,.002,.23),
            (-3.451,.003,.683),(-3.076,.003,.82),(-2.164,.001,.934),
            (-1.446,.001,.977),(-.377,-.044,1.)]
    prev = []
    for j,(z,y,k) in enumerate(rows):
        edge = []
        for i in range(43):
            x = (i-21)*.363
            side = min(1.,max(.0,(abs(x)-2.453)*.507))
            d = .087*cos(2.116*i+j*.697)+.116*sin(x*3.687-j*.567)
            light = k*(1.-.29*side)*(.991+.413*d)
            yy = -.041 if i in (0,42) else y+side*(.017+.038*d)
            edge.append(((x,yy,z+d),light))
        if prev:
            for i in range(1,len(edge)):
                quad = prev[i-1],edge[i-1],edge[i],prev[i]
                m.face((1.,1.,1.,.5),[p for p,l in quad],shade=[l for p,l in quad])
        prev = edge
    return m


def hearth():
    """Sixteen firebricks with a band of burnt clay around the existing
    embers. The procession turns at 1.03 m and the lip stops at .79 m."""
    m,shade = Part(),Part()
    paint = ('b65534',0)
    cream = ('e4ba73',0)
    rng = Random(4219)
    count = 16
    for j in range(count):
        high = .109+.012*cos(j*3.12)
        arc = j*tau/count
        with m.place(yaw=arc):
            edge = []
            col = tint(paint,.921+.113*sin(j*2.472))
            for r,h in [(.463,-.024),(.458,high-.034),(.489,high),(.691,high),
                        (.714,high-.023),(.726,.006),(.763,-.039)]:
                dx = r*.188
                edge.append([(-dx,h,r),(dx,h,r)])
            for i in range(1,len(edge)):
                a,b = edge[i-1]
                c,d = edge[i]
                m.face(col,[a,c,d,b],shade=(.843,1.,.963,.884))
            for k,side in enumerate([-1,1]):
                for i in range(1,len(edge)):
                    m.face(tint(col,.83),[(side*.114,.018,.582),
                                          edge[i-1][k],edge[i][k]],reverse=side<0)
            m.face(cream,[(0.,high+.003,.643),(.074,high+.003,.586),
                          (.0,high+.003,.522),(-.074,high+.003,.586)])
            for i in range(5):
                a = .11*sin(i*1.739+j*.311)
                z = .77+.092*cos(2.41*i)
                q = (a,.0,z)
                stone(m,rng,q,(.049,.031,.058),5)
    # The scorched earth is a shallow ring. The four cardinal groups
    # of pale chips point along the procession without raising its feet.
    for j in range(96):
        with m.place(yaw=tau*j/96):
            colour = tint(('96613f',0),.767+.127*cos(j*.431))
            m.face(colour,[(-.0234,.009,.717),(-.0368,.003,1.127),(.0368,.003,1.127),(.0234,.009,.717)])
            if (j+2)%24<5:
                m.face(cream,[(0.,.011,.913),(-.031,.011,.973),(.0,.011,1.059),(.031,.011,.973)])
    contact(shade,(.0,.0,.0),(.979,.984),.817,solid=.673,count=22)
    return m,shade


def reed_mat():
    """A foldable palm-leaf mat beneath the yellow cloth. The centre
    lies just under the draped edge, with a loose braided fringe."""
    m,shade = Part(),Part()
    edge = ('825237',3)
    reed = ('78a7ad',6)
    cobalt = ('26565e',5)
    saffron = ('d79933',5)
    m.box(edge,(.0,.003,.0),(1.81,.053,1.116),bevel=.036)
    for i in range(21):
        z = (i-10)*.052
        ink = cobalt if i in [1,2,18,19] else saffron if i in [0,20] else reed
        for j in range(18):
            x = (j-9)*.099
            light = .87+.074*cos(i*2.437+j*.633)
            if (i+j)%2:light+=.134
            colour = tint(cobalt if j in [0,1,16,17] else ink,light)
            m.face(colour,[(x,.032,z-.024),(x,.032,z+.024),(x+.098,.032,z+.024),(x+.098,.032,z-.024)],
                   shade=(.713,1.,.877,.731))
        for side in [-1.,1.]:
            border = (side*.891,.036,z)
            tip = (side*(.999+.027*sin(i*1.37)),.008,z+.009*cos(i*.792))
            m.branch(edge,border,tip,.016,.011,4)
            m.branch(saffron,tip,add(tip,(side*.056,-.003,.006)),.017,.009,5,caps=True)
    for side in [-1,1]:
        for i in range(24):
            x,z = (i-11.5)*.067,.456
            m.face(saffron,[(x,.035,z*side),(x-.03,.035,(z+.027)*side),
                            (x,.035,(z+.063)*side),(x+.03,.035,(z+.027)*side)],reverse=side<0)
        for i in range(12):
            x,z = .767,(i-5.5)*.071
            m.face(('edd5a7',6),[(x*side,.035,z),((x+.047)*side,.035,z+.03),
                             ((x+.081)*side,.035,z),((x+.047)*side,.035,z-.03)],reverse=side<0)
    contact(shade,(.0,.0,.0),(1.334,.981),.848,solid=.821,count=20)
    return m,shade


def parts():
    rock,canopy,shade,sill = Part(),Part(),Part(),Part()
    lip,outer = threshold(rock)
    chamber(rock,lip)
    overhang(rock,outer)
    weather(rock,canopy,shade)
    drapery(rock)
    daylight(rock,canopy,shade)
    pit,cinder = hearth()
    mat,edge = reed_mat()
    contact(sill,(.0,.0,.0),(1.891,1.027),.959,count=18,solid=.481)
    contact(sill,(.0,.731,.0),(1.477,.886),.736,count=16,solid=.574)
    return dict(MayaGrotto=rock, MayaBranches=canopy, MayaShade=shade,
                MayaSoil=soil(), SealStone=seal(), SealShade=sill,
                PactHearth=pit,PactHearthShade=cinder, JewelMat=mat,JewelMatShade=edge)
