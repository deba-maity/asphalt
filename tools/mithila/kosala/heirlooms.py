"""The two bows kept by Rama's teacher and a stand for their return."""
from kiln import *


def bow(name, binding, stone):
    m=Mesh(name)
    m.turn((0,-.138,.0),[(0,.019),(.041,.024),(.075,.02),(.17,.02),
        (.219,.026),(.266,.018),(.276,.0)],'51251c',1,14)
    for k in range(15):
        y=-.08+k*.012
        m.beam((0,y,0),(0,y+.009,0),.0228,binding,n=10,mat=3)
    for side in [-1.,1.]:
        def point(t):
            arc=.284*t*t+.054*sin(2.*pi*t)+.035*sin(t*pi)-.095*smooth(t)
            return array((.0,(.109+.73*t)*side,-arc))
        def smooth(t):
            u=min(1.,max(.0,(t-.808)/.184))
            return u*u*(3.-2.*u)
        def width(t):
            return .021-.017*t+.017*sin(pi*t)**2+.011*math.exp(-87.*(t-.11)**2)
        def ring(t):
            at=point(t)
            norm=unit(np.cross(east,point(t+.001)-point(t-.001)))
            return [at+width(t)*(cos(q)*east+.63*sin(q)*norm) for q in np.linspace(0,tau,13)]
        times=np.linspace(0,1.,44)
        m.grid([ring(t) for t in times],'973f23',1,side<0,True)
        for sign in [-1.,1.]:
            m.cable([point(t)+east*(sign*width(t)) for t in times],.0025,gold,6,2)
        for loc,span in [(.044,.088),(.236,.02),(.69,.035),(.913,.08)]:
            m.grid([[point(t)+(a-point(t))*1.137 for a in ring(t)] for t in np.linspace(loc-span*.5,loc+span*.5,6)],
                   gold,2,side<0,True)
        for face in [-1,1]:
            m.bulb(point(.131)+east*width(.131)*face,(.004,.031,.016),gold,2,10,6)
            m.bulb(point(.131)+east*(width(.131)+.003)*face,(.003,.018,.012),stone,0,8,6)
        tip=point(1.)
        m.bulb(tip,(.014,.022,.016),gold,2,8,5)
        for h in [.084,.122]:
            m.beam((0,(h-.012)*side,0),(0,h*side,0),.027,gold,n=12,mat=2)
    m.beam((0.,-.839,tip[2]),(0.,.839,tip[2]),.0028,cream,n=6,mat=0)


def make():
    bow('surya_bow','225a49','107c72')
    bow('river_bow','93532a','bb2a27')
    m=Mesh('bowstand')
    m.box((.0,.114,.0),(1.97,.19,.55),umber,1)
    m.box((.0,.186,.0),(1.98,.027,.56),brass,2)
    m.box((.0,.229,.0),(2.04,.044,.59),red,3)
    for i in range(13):m.bulb((-.93+i*.155,.124,.282),(.039,.033,.014),brass,2,7,5)
    for x in (-.79,.79):
        m.turn((x,.229,-.146),[(0,.074),(.076,.086),(.12,.049),(.972,.039),(1.11,.05),(1.14,.0)],oak,1,12)
        m.bulb((x,1.393,-.146),(.074,.091,.074),brass,2,12,7)
        for h in (.349,1.09,1.261):
            m.beam((x,h,-.147),(x,h+.047,-.147),.056,gold,n=10,mat=2)
        m.beam((x,1.162,-.116),(x,1.162,.101),.021,brass,n=9,mat=2)
        m.beam((x,1.128,.09),(x,1.241,.09),.021,gold,n=9,mat=2)
    m.box((.0,.67,-.181),(1.66,.222,.069),red,3)
    for h in (.576,.772):m.box((.0,h,-.18),(1.63,.019,.079),brass,2)
    for i in range(13):
        m.bulb((-.674+i*.112,.674,-.143),(.044,.061,.012),gold,2,7,4)
