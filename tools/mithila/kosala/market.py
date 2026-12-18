"""A mobile stall, baskets of flowers and the potter's wares."""
from kiln import *


def pottery(m,x,y,z,scale,k):
    profile=[(.0,.079),(.026,.098),(.066,.109),(.12,.154),(.184,.173),
             (.261,.142),(.294,.094),(.322,.076),(.356,.069),(.366,.084),
             (.382,.091),(.391,.075),(.371,.057),(.346,.052)]
    if k==1:profile=[(h*.82,r*1.15) for h,r in profile]
    if k==2:profile=[(h*1.24,r*.791) for h,r in profile]
    colour=['b6633d','a3482b','ce8654','9c5938'][k]
    m.turn((x,y,z),[(v*scale,r*scale) for v,r in profile],colour,0,12)
    m.turn((x,y+scale*profile[-1][0],z),[(.0,scale*profile[-1][1]),(.001,0.)],'391d16',0,9)
    for j in [4,6,8]:
        h,r=profile[j]
        m.beam((x,y+h*scale,z),(x,y+(h+.014)*scale,z),r*scale*1.019,cream if j==4 else '632e20',n=12,mat=0)


def make():
    m=Mesh('pushcart')
    for z in [-.43,.41]:
        for h in [.53,.673,.836]:
            m.box((.0,h,z),(1.889,.121,.064),oak,1)
        for x in [-.88,.88]:
            m.box((x,.688,z+.033),(.081,.554,.09),umber,1)
            for y in [.47,.79,.889]:
                m.box((x,y,z+.033),(.094,.027,.101),brass,2)
    for x in [-.91,.91]:
        m.box((x,.69,.0),(.049,.36,.82),umber,1)
        m.beam((x,.581,-.372),(x,2.14,-.372),.046,oak,.033,9)
        m.bulb((x,2.178,-.373),(.065,.09,.069),brass,2,9,5)
    m.beam((-.957,2.07,-.371),(.957,2.07,-.371),.049,copper,n=10)
    m.beam((.0,.463,-.77),(.0,.463,.771),.059,brass,n=9,mat=2)
    m.box((.0,.676,.0),(1.92,.122,.849),'83251f',3)
    for s in [-1.,1.]:
        m.beam((-.72,.417,s*.326),(1.971,.785,s*.326),.041,umber,n=9)
        m.beam((.674,.486,s*.318),(.826,.0,s*.31),.044,umber,n=7)
        centre=array([.0,.461,.568*s])
        m.turn(centre,[(-.092,.097),(.0,.117),(.107,.082),(.139,.067),(.139,.0)],oak,1,10,frame(along))
        m.turn(centre,[(-.053,.403),(-.053,.463),(.05,.463),(.05,.403),(-.053,.403)],'713926',1,20,frame(along))
        m.turn(centre,[(-.019,.464),(.018,.464)],brass,2,20,frame(along))
        for i in range(10):
            a=i*tau/10
            m.beam(centre,centre+array([.417*cos(a),.417*sin(a),0]),.021,oak,.024,6)
    m=Mesh('pots')
    for x in [-.65,-.334,.0,.334,.658]:
        for z in [-.187,.186]:
            pottery(m,x,.729,z,rng.uniform(.72,1.),rng.randrange(4))
    m=Mesh('terracotta')
    pottery(m,.0,.0,.0,.978,2)
    m=Mesh('garlands')
    for j in range(4):
        x=-.674+.44*j
        m.turn((x,.709,-.016),[(0,.147),(.216,.218),(.218,.206),(.179,.151)],'ba7843',1,12)
        for k in range(18):
            a=k*2.4
            r=(k/18)**.5*.19
            m.bulb((x+r*cos(a),.986-.214*r,r*sin(a)),(.064,.047,.061),rng.choice(['ed6819','ffc33f','c83026','ffc458']),0,6,4)
        for sign in [-1.,1.]:
            for k in range(12):
                x0=x+sign*(.049+.084*sin(k*.492))
                m.bulb((x0,.934-k*.048,.436+.083*sin(k*.353)),(.039,.041,.041),['f19b35','f6d491','db802b','bd3826'][k%4],0,6,3)
    m=Mesh('blind')
    for i in range(12):
        x0=-.862+i*.1436
        m.grid([[(x,y,.012*sin(x*39)+.017*sin(y*4.7+x*4.8)) for x in np.linspace(x0,x0+.144,6)] for y in np.linspace(-1.15,.0,9)],
               ['a62435','c33638','dea45f','e0b368','b13726','8b282c'][i%6],3)
    m=Mesh('roller')
    m.beam((-.912,.0,.0),(.912,.0,.0),.052,'ad3528',n=10,mat=3)
    for j in [-.902,-.393,.393,.902]:
        m.beam((j-.016,0,0),(j+.016,0,0),.061,brass,n=10,mat=2)
