"""The farewell clearing and the water steps on the north bank of Pampa.

Two local origins follow the existing performance: the sandalwood bed
and the offering point 0.226 m inland. The water tongue rejoins the
actual Pampa surface. The path to the family stays on level ground.
"""
from math import sin, cos, tau, pi
from random import Random

from mesh import Part, add, tint, mul
from coast import spur, cluster
from contact import contact
from palace import GOLD, BRONZE, FRIEZE, urn
from pampa import WARM, MOSS, SLATE
from rivers import tuft, stone
from streambed import spray, flower
from woodland import fern

ROSE = ('a16a53',0)
LIME = ('d7b781',0)
OCHRE = ('bd763d',0)
DAMP = ('775745',14)
CORD = ('b58942',3)
SANDAL = ('a97043',3)
CUT = ('d3a360',0)
BARK = ('744832',3)
GREEN = ('709144',8)
CLAY = ('a5472b',0)
TEAL = ('245f59',5)

# z, water level, half-width. The channel narrows under a carved lip,
# breaks from it in a shallow sheet and passes below the river waves.
TONGUE = [
    (-.469,.028,.161),(-.412,.028,.287),(-.31,.027,.391),
    (-.181,.028,.457),(-.071,.027,.486),(.106,.026,.441),
    (.237,.025,.357),(.32,.024,.228),(.357,.023,.177),
    (.498,.022,.172),(.622,.016,.171),(.771,.009,.174),
    (.914,-.012,.177),(1.039,-.041,.213),(1.18,-.113,.26),
    (1.31,-.192,.296),(1.487,-.244,.351)]


def sill(m,water):
    prev = []
    last = []
    for j,(z,y,width) in enumerate(TONGUE):
        row = []
        for i in range(9):
            u = i/4.-1.
            bulge = (.0017+.006*max(.0,z))*(1.-u*u)
            row.append((width*u,y+bulge,z))
        if last:
            for k in range(1,len(row)):
                water.face((1.,1.,1.,.0),[last[k-1],row[k-1],row[k],last[k]])
        last = row
        edge = []
        for side in [-1,1]:
            band = []
            for dx,dy in [(-.009,-.041),(.009,.033),(.041,.062),
                          (.079,.061),(.089,.049),(.137,.036),(.176,-.021),(.231,-.146)]:
                band.append((side*(width+dx),y+dy,z))
            edge.append(band)
            if prev:
                old = prev[0 if side<0 else 1]
                for k,ink in enumerate([DAMP,ROSE,GOLD,FRIEZE,OCHRE,ROSE,DAMP],1):
                    m.face(ink,[old[k-1],band[k-1],band[k],old[k]],
                           shade=(.717,.817,1.,.921),reverse=side<0)
        prev = edge
    m.box(ROSE,(.0,.017,-.493),(.561,.128,.097),bevel=.027)
    m.box(GOLD,(.0,.081,-.498),(.533,.016,.053),bevel=.017)
    for side in [-1.,1.]:
        m.profile(ROSE,.288*side,-.482,[(-.037,.084),(.087,.071)],9,caps=True)
        m.profile(GOLD,.288*side,-.482,[(.083,.066),(.094,.059)],9,caps=True)
    # Wet stone extends under, but never through, the moving water.
    for side in [-1,1]:
        with m.place((.0,.0,.0),yaw=side*.034):
            m.box(DAMP,(side*.369,-.14,.426),(.417,.261,.873),bevel=.041)
            for z in [.341,.623,.814]:
                m.profile(BRONZE,side*.304,z,[(-.069,.071),(.059,.049),(.076,.033)],8,caps=True)
    m.box(DAMP,(.0,-.272,.956),(.763,.207,.438),bevel=.069)


def ghat():
    m,water = Part(),Part()
    rng = Random(68141)
    sill(m,water)
    for side in [-1,1]:
        x = .626
        m.box(DAMP,(side*2.431,-.271,.603),(3.994,.281,1.766),bevel=.067)
        for i,width in enumerate([.694,.869,.841,.599,.917]):
            for j,(y,z,depth) in enumerate([(.057,-.051,.586),(.018,.531,.58),(-.117,1.091,.546)]):
                front = .043*i+.027*sin(2.96*i)
                h = y+.007*cos(i*1.714+j)-.024*front
                stone = (side*(x+.5*width),h-.166,z+front)
                m.box(tint(ROSE if j==0 else DAMP,.831+.193*cos(i*1.631)),stone,
                      (width-.006,.332,depth),bevel=.042)
                m.box(LIME if j<2 else ROSE,(stone[0],h+.005,stone[2]+depth*.5-.039),
                      (width-.029,.021,.068),bevel=.016)
                if i==0:
                    for n in range(3):
                        cx = stone[0]+side*(n-1)*.187
                        m.face(TEAL if n==1 else OCHRE,[(cx+.067,h+.003,z-.041),
                               (cx,h+.003,z-.126),(cx-.067,h+.003,z-.041),(cx,h+.003,z+.044)])
            x+=width
        with m.place((4.367*side,.0,-.271),yaw=.167*side):
            m.box(DAMP,(0.,-.113,.421),(.883,.573,2.329),bevel=.117)
            m.box(LIME,(0.,.219,.421),(.814,.141,2.228),bevel=.067)
            for z in [-.317,1.171]:
                m.profile(ROSE,0.,z,[(.271,.391),(.414,.366),(.462,.293),
                          (.571,.264),(1.143,.177),(1.193,.228),(1.307,.264)],10,caps=True)
                m.profile(FRIEZE,.0,z,[(.497,.283),(.647,.273)],12,repeat=3)
                m.profile(BRONZE,.0,z,[(1.281,.257),(1.377,.263),(1.411,.219)],10,caps=True)
                urn(m,.0,1.377,z,.731)
            for j in range(9):
                a = (sin(j*3.16)*.071,.724+.044*cos(j*3.631),-.323+j*.184)
                if j:m.branch(BARK,last,a,.063,.057,7)
                last = a
        for j in range(11):
            x = side*(5.221+.574*j+.241*cos(j*2.341))
            z = .43+.41*sin(j*3.461)
            h = .916+.418*cos(j*.617)+.38*sin(j*1.813)
            spur(m,rng,(x,-.347,z),(.816,.863),h+.293,SLATE if j%3 else WARM,
                 top=MOSS,count=7)
            tuft(m,rng,(x,.0,z-.942),.71+.268*cos(j),8)
            if j%3==0:
                fern(m,(x,.094,z-.742),1.073,2.117*j,True)
            for i in range(3):
                at = (x+.22*i,-.124,z+.914+.437*sin(i+j*2.31))
                tuft(m,rng,at,.581+.17*i,6)
    return m,water


def sandalwood():
    """A supported lattice below the bundle. The top of the upper tier
    meets the carried branches, and the last crosspiece ends before the
    walker's mark at local z=1.29."""
    m,shade = Part(),Part()
    for j in range(3):
        z = .736*(j-1)
        m.box(('624838',14),(0.,.013,z),(1.691,.167,.388),bevel=.031)
        m.box(('825138',0),(0.,.091,z),(1.719,.041,.397),bevel=.047)
    def log(start,end,r,wood):
        m.branch(wood,start,end,r,r*.94,11,caps=True)
        for p,q in [(start,end),(end,start)]:
            face = add(mul(p,1.003),mul(q,-.003))
            m.branch(CUT,p,face,r*.84,r*.863,10,caps=True)
            m.branch(SANDAL,face,add(mul(p,1.005),mul(q,-.005)),r*.349,r*.358,8,caps=True)
    for j in range(6):
        x = (j-2.5)*.243
        r = .119+.007*cos(j*.731)
        log((x,.219,-.949-.059*sin(j*2.411)),(x,.219,.927+.052*sin(j*4.317)),r,
            tint(BARK,.927+.136*sin(j*2.161)))
    for j in range(7):
        z = (j-3)*.24
        log((-.921,.421,z),(.932+.047*cos(j*4.311),.421,z),.098,
            tint(SANDAL,1.+.131*cos(j*2.473)))
    for side in [-1.,1.]:
        # The bundles are bound in a loop around both layers.
        with m.place((.537*side,.0,.0)):
            knots = [(.0,.103,-.931),(.0,.369,-.931),(.0,.52,-.81),
                     (.0,.526,.796),(.0,.397,.941),(.0,.093,.929)]
            for j,b in enumerate(knots):m.branch(CORD,knots[j-1],b,.027,sides=6)
        for j in range(8):
            x = side*(.701+.036*sin(j*2.617))
            z = (j-3.5)*.204
            p = (x,.509,z)
            cluster(m,p,side*1.421,.163,GREEN)
            flower(m,add(p,(0.,.034,0.)),.117 if j%2 else .097)
    contact(shade,(.0,.0,.0),(1.49,1.693),.87,count=20,solid=.693)
    contact(shade,(.0,.441,.0),(1.211,1.41),.62,count=18,solid=.81)
    return m,shade


def bower():
    """Fragrant boughs and loose trails of white blossoms shade the
    kinsmen. Common tree crowns are sourced from the district atlas."""
    m,leaves,shade = Part(),Part(),Part()
    rng = Random(57321)
    for i in range(6):
        x = (i-2.5)*.831
        z = .197*cos(i*1.431)
        h = .912+.443*sin(i*1.667)
        spur(m,rng,(x,-.317,z),(.968,.913),h+.243,WARM if i%2 else SLATE,top=MOSS,count=7)
        fern(m,(x,.016,z+.861),.83+.226*sin(i),x,True)
        tuft(m,rng,(x,.0,z+.937),.527+.171*sin(i*1.343),7)
        contact(shade,(x,.0,z),(1.426,1.774),.727,solid=.41)
    for i in range(3):
        x,z = (i-1)*1.547,-.347+.31*sin(i*1.286)
        a = (x,-.164,z)
        b = add(a,(-.127+.244*sin(4.211*i),.847,.077))
        c = add(a,(.386*cos(i*2.681),1.914,.176))
        d = add(a,(.491*cos(i*2.681),2.851+.337*sin(4.33*i),.241))
        for p,q,r,u in [(a,b,.324,.237),(b,c,.241,.143),(c,d,.146,.116)]:
            m.branch(BARK,p,q,r,u,8)
        for j in range(9):
            point = c if j%3==0 else d
            angle = 2.471*j+.871*i
            tip = add(point,(1.223*sin(angle),.247+.552*cos(j*1.836),1.17*cos(angle)))
            m.branch(BARK,point,tip,.091,.053,5)
            for k in range(5):
                turn = k*1.237+angle
                spray(leaves,tip,turn,1.064,.667,.391+.673*sin(turn*2.716),
                      rng.randrange(3),.97+.141*cos(k*3.119))
            if j%2:continue
            old = tip
            for k in range(6):
                low = add(old,(.014*sin(k),-.109+.061*cos(angle),.086*cos(k*1.172)))
                m.branch(GREEN,old,low,.009,.008,3)
                if k%2:flower(m,low,.119)
                old = low
        contact(shade,(x,2.723,z),(2.719,2.464),.437,count=13,solid=.494)
    return m,leaves,shade


def garland():
    """Tapered ivory sprays on three slack lengths of twine, supported
    by a timber across the opening in the grove behind the family."""
    m = Part()
    m.branch(BARK,(-3.94,3.467,.0),(3.94,3.467,.0),.081,.079,7,caps=True)
    for side in [-1.,1.]:
        m.branch(BARK,(side*3.614,.0,.0),(side*3.41,3.617,.0),.116,.079,8,caps=True)
        m.branch(BARK,(side*3.451,2.731,.0),(side*2.597,3.467,.0),.05,.08,6)
        for x in [1.241,3.41]:
            m.branch(CORD,(side*x-.081,3.467,.0),(side*x+.081,3.467,.0),.094,sides=7)
    for j in range(3):
        a,b = (-3.41,-1.241,1.241,3.41)[j:j+2]
        for i in range(25):
            t = i/24.
            y = 3.467-(.571 if j!=1 else .423)*t*(1.-t)*4.
            p = (a+(b-a)*t,y,.073+.129*t*(1.-t))
            if i:
                m.branch(CORD,prev,p,.021,sides=4)
                m.branch(('ee9a36',8) if i%7<3 else ('fff7da',8),prev,p,.071,.053,6)
            if i%2:
                with m.place(p,yaw=.291*sin(i)):
                    m.face(GREEN,[(-.047,.0,.0),(.044,.0,.0),(.021,-.226,.073)])
                    m.face(GREEN,[(.018,.0,.0),(-.067,.0,.0),(-.036,-.217,-.079)])
            if i in [0,12,24]:
                end = add(p,(.0,-.27,.0))
                m.branch(CORD,p,end,.016,.023,5)
                m.profile(BRONZE,end[0],end[2],[(end[1]-.093,.074),(end[1],.034)],8,caps=True)
            prev = p
    return m


def parts():
    bank,water = ghat()
    wood,shade = sandalwood()
    bough,leaves,foot = bower()
    return dict(TaraSteps=bank, PampaInlet=water, SandalBed=wood, SandalBedShade=shade,
                KinsmenGrove=bough, KinsmenLeaves=leaves, KinsmenShade=foot, PampaArch=garland())
