"""The low sea gate landing on the two medicine flights.

Local +Z is the city. A basalt shelf reaches out to a small panel of flat
paving over the water. Keep the paving level at the end of the descent. The
lateral beacons stay outside Hanuman's approach and the crane of the camera.
"""
from math import cos, pi, sin, tau
from random import Random

from fortress import AGATE, BASALT, COAL, IRON, PLATE, RED, SLATE
from mesh import Part, add, tint
from palace import BRONZE, FRIEZE, GOLD, WOOD
from skerries import (FOLIAGE, GRANITE, LAVA, LITTER, SHALE, bush, footing,
                      outcrop, palm)
from trikuta import cloth, rain_tree

TOP = 2.271


def knoll():
    m = Part()
    rng = Random(3401)
    # The framing of the landing must remain legible from eye level,
    # including the lowest approach when the load obscures the horizon.
    outcrop(m, rng, (0,.31), (5.132,4.716), 1.172, SHALE, LITTER, 14, shelf=True)
    for j in range(22):
        a = tau*(j+.089*sin(j*1.271))/22
        x = 4.246*sin(a)
        z = 4.038*cos(a)
        h = .826+.43*sin(j*2.726)
        outcrop(m,rng,(x,z),(1.301,1.192),h,GRANITE,SHALE,6)
        if abs(x)>2.077:
            p = x+.831*sin(a), z+1.427*cos(a)
            outcrop(m,rng,p,(1.25,1.094),.391+.117*cos(j),LAVA,GRANITE,5)
    # Arm to the rear, below the descent to the seaward parapet.
    for j in range(6):
        z = 3.938+1.84*j
        outcrop(m,rng, (.31*cos(j),z), (3.663,2.914), 1.151-.108*j, LAVA,SHALE,8)
        for side in (-1,1):
            p = side*(2.743+.496*cos(j*1.71)), z
            outcrop(m,rng,p,(1.652,1.357),.724+.231*sin(j),SHALE,GRANITE,6)
    return m


def palms():
    m = Part()
    rng = Random(1367)
    # The western palm grove is downwind of the first landing fire.
    for side in [-1,1]:
        for j in range(4):
            x = side*(7.816+.961*j)
            z = 1.016+1.963*j+side*.691
            h = 1.582+.117*cos(1.361*j)+.221*j
            outcrop(m,rng,(x,z),(2.281,2.031),h,
                    LAVA if j%2 else GRANITE,LITTER,7,shelf=j%2==1)
            for sign in (-1,1):
                p = (x+1.738*sign,z-.861*sign)
                outcrop(m,rng,p,(1.071,1.607),1.316+.317*cos(j+sign),SHALE,GRANITE,6)
                bush(m,p,(.882,.667,.933),FOLIAGE[(j+sign)%4])
            if j in (0,1,3):
                size = .791+.276*cos(j*3.113+side)
                palm(m,(x,z),size, .115*j+side*1.143)
            else:
                rain_tree(m,footing(m,(x,z)),.839,side*.513)
            bush(m,(x,z-.511),(.76,.413,.91),FOLIAGE[j])
    return m


def ring(m,inner,outer,y,h,paint,segments):
    # Broken stones and contrasting bedding are geometry, including
    # the outside lip and the joints visible from the final low camera.
    for i in range(segments):
        u = tau/segments
        a = (i+.009)*u
        b = (i+.991)*u
        floor = [(inner*sin(a),y,inner*cos(a)),(outer*sin(a),y,outer*cos(a)),
                 (outer*sin(b),y,outer*cos(b)),(inner*sin(b),y,inner*cos(b))]
        cap = [(x,y+h,z) for x,y,z in floor]
        pigment = tint(paint,.961+.119*cos(i*1.379))
        m.face(pigment,cap)
        for j,p in enumerate(floor):
            k = (j+1)%4
            m.face(pigment,(p,floor[k],cap[k],cap[j]),shade=(.581,.597,.897,.964))


def paving():
    m = Part()
    m.profile(SLATE,0,0,[(-1.304,3.21),(.491,2.967),(1.931,2.461),
                          (2.073,2.329),(2.177,2.47),(2.214,2.378)],26,caps=True)
    m.profile(FRIEZE,0,0,[(1.886,2.487),(2.061,2.512)],26,repeat=25)
    ring(m,.471,1.627,2.176,.095,AGATE,12)
    ring(m,1.641,1.779,2.167,.104,PLATE,24)
    ring(m,1.793,2.146,2.172,.099,BASALT,24)
    ring(m,2.151,2.421,2.119,.152,RED,24)
    m.profile(AGATE,0,0,[(2.161,.511),(TOP,.464)],20,caps=True)
    # Twelve bronze ribs lead the eye from the foaming rim to the centre.
    for i in range(12):
        with m.place(yaw=i*tau/12):
            m.face(BRONZE,[(0,TOP+.005,.487),(.209,TOP+.005,1.083),
                           (0,TOP+.005,1.603),(-.209,TOP+.005,1.083)])
    # A shallow spread of worn stone steps reaches the seaward gate.
    m.box(SLATE,(0,-.127,8.23),(3.707,2.517,11.843))
    for i in range(16):
        z = 2.641+i*.733
        h = 2.132-.055*i
        m.box(BASALT if i%3 else AGATE,(0,.5*h,z),(3.278,h,.735),bevel=.067)
        for side in (-1,1):
            x = side*1.757
            m.box(SLATE,(x,.483*h,z),(.439,h+.173,.739))
            m.box(AGATE,(x,h+.114,z),(.472,.139,.732),bevel=.049)
    return m


def signal(m,x,z,scale):
    with m.place((x,.0,z),scale=scale):
        m.box(SLATE,(0,.491,.0),(1.393,2.736,1.393),bevel=.147)
        m.box(FRIEZE,(0,1.784,0),(1.513,.236,1.513),repeat=4)
        m.profile(RED,0,0,[(1.849,.594),(2.063,.596),(2.321,.38),
                           (3.197,.231),(3.701,.296),(3.991,.507)],8)
        for h,r in [(2.123,.663),(2.461,.414),(3.673,.337)]:
            m.profile(BRONZE,0,0,[(h-.094,r),(h,r*1.06),(h+.093,r)],8)
        m.profile(GOLD,0,0,[(3.941,.467),(4.176,.711),(4.236,.693)],10)
        m.profile(PLATE,0,0,[(4.163,.293),(4.491,.473),(4.729,.717)],16,caps=True)
        m.profile(GOLD,0,0,[(4.636,.656),(4.709,.781),(4.782,.726)],16)
        for i in range(12):
            a = tau*i/12
            p,q = sin(a),cos(a)
            m.branch(IRON,(.286*p,4.23,.286*q),(.746*p,4.884,.746*q),.041,.034,5)
        for i in range(6):
            a = i*2.413
            p,q = .591*sin(a),.582*cos(a)
            m.branch(COAL,(p,4.696+.041*i,q),(-p,4.809+.019*i,-q),.081,.071,5,caps=True)


def sentries():
    m = Part()
    for side in (-1,1):
        signal(m,side*6.74,3.417,.896)
        signal(m,side*6.963,5.283,.779)
        with m.place((side*8.386,.0,3.941),-pi*.579*side):
            m.branch(WOOD,(0,-.452,0),(0,6.273,0),.136,.081,7)
            m.branch(GOLD,(-1.107,6.211,0),(1.107,6.211,0),.083,.076,7)
            cloth(m,.0,6.184,.146,1.917,2.418)
    return m


def flares():
    """Coals and plumes in a separate, additive surface with a soft aura."""
    m = Part()
    for side in [-1,1]:
        for z,x,size in [(3.417,6.74,.896),(5.283,6.963,.779)]:
            with m.place((side*x,0,z),scale=size):
                for j in range(10):
                    phase=j*2.4+side
                    root=(.348*sin(phase),4.804,.346*cos(phase))
                    h=1.043+.41*sin(3.17*phase)+.171*cos(j)
                    old=[]
                    for k in range(6):
                        t=k/5
                        radius=.237*(1.-.964*t)
                        p=add(root,(.091*sin(phase+7.3*t),h*t,.067*cos(2*phase+6.75*t)))
                        row=[add(p,(radius*sin(i*tau/5),0.,radius*cos(i*tau/5))) for i in range(5)]
                        if old:
                            for i in range(5):
                                n=(i+1)%5
                                m.face(('ff9533',0),[old[i],old[n],row[n],row[i]],
                                       [(j*.1,t-.2),(j*.1,t-.2),(j*.1,t),(j*.1,t)])
                        old=row
                m.face(('ffa14a',1),
                       [(-1.49,3.641,0.),(1.49,3.641,0.),(1.49,6.621,0.),(-1.49,6.621,0.)],
                       [(0.,0.),(1.,0.),(1.,1.),(0.,1.)])
                for j in range(15):
                    p=(.384*sin(2.403*j),4.96,.34*cos(j*2.41))
                    m.face(('ff7221',2),[p,add(p,(.039,0,.038)),add(p,(.017,.119,-.041))],
                           [(j/15.,side)]*3)
    return m


def parts():
    return {"LandingKnoll":knoll(), "LandingPalm":palms(), "LandingFire":sentries(),
            "HerbPlinth":paving(), "LandingFlare":flares()}
