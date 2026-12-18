"""The clay light, coronation vessels and the impressions under the tree."""
from kiln import *


def light():
    m=Mesh("dipika")
    # Fired clay, pinched up into a lip to hold the cotton wick.
    def rim(y,sz):
        for a in np.linspace(0,tau,27):
            lip=max(0.,sin(a))**12
            yield (cos(a)*sz,y+.037*lip*sz/.121,sin(a)*sz*(1.+.467*lip))
    m.grid([list(rim(y,r)) for y,r in [(.0,.001),(.0,.057),(.011,.06),(.027,.094),
              (.061,.123),(.073,.121),(.069,.105),(.023,.044),(.023,.001)]],
           'bc542b',1,True,True)
    m.cable(list(rim(.071,.121)),.0047,'db7935',6,1)
    m.turn((0,.052,0),[(0,.098),(.002,.001)],'88501e',2,20)
    m.cable([(0,.054,.033),(.0,.061,.103),(.0,.106,.171),(.0,.115,.19)],.007,cream,6)
    for j in range(3):
        m.bulb((.003*j-.004,.126+.017*j,.19),(.013-.002*j,.022,.013-.002*j),'ffdc68',6,8,5)
    m=Mesh("water_table")
    m.box((.0,.58,.0),(1.64,.11,.658),umber,1)
    for s in [-1,1]:
        for t in [-1,1]:
            m.turn((.658*s,.0,.209*t),[(0,.071),(.093,.064),(.134,.083),(.157,.044),
                   (.426,.05),(.46,.075),(.486,.071),(.52,.072),(.612,.083)],'813e26',1,11)
        m.beam((-.812,.576,.321*s),(.812,.576,.321*s),.017,brass,.017,7,2)
    m.box((0,.644,0),(1.78,.018,.686),'922f29',3)
    for s in [-1.,1.]:
        m.box((s*.845,.567,.0),(.02,.174,.687),'812327',3)
        for j in range(15):
            z=j*.044-.313
            m.beam((s*.842,.484,z),(s*.842,.423,z+.016),.009,gold,.021,5,2)


def grass_bed():
    m=Mesh("kusa")
    r=random.Random(484)
    # Two flattened hollows with taller grasses at the edges. In the
    # second hollow a thread has caught in a raised blade.
    for j in range(334):
        x=r.uniform(-.536,.536)
        y=r.uniform(.0,.022)
        z=r.uniform(-1.12,.8)
        l=r.uniform(.291,.677)
        side=r.uniform(-.054,.052)
        wide=r.uniform(.012,.031)
        lift=.013+max(.0,abs(x)-.28)*.366
        m.grid([[(x+side*u+t*wide*(1.-.7*u),y+lift*u*u+.011*sin(u*2.),z+l*u) for t in [-1.,1.]]
                for u in [0.,.453,.824,1.]],r.choice(['94813d','b1994b','a59340','969348','9c853b','b4a144']),3,True)
    m=Mesh("silk_thread")
    for j in range(3):
        for k in range(2):
            m.cable([(.0+t*.33+.046*sin(t*5.61+j*.21),.023+.034*cos(7.*t)+.005*k,
                      t*.067+.047*sin(t*8.52)+.0031*j+.02*k) for t in np.linspace(0.,1.,24)],
                    .0031,'ffc85e' if j else '3a939b',5,2)
    for j in range(13):
        a=j*3.512
        m.bulb((.129+.093*cos(a),.065,.083*sin(a)),(.01,.002,.008),gold,2,5,3)


def coronet():
    m=Mesh("younger_band")
    for j in range(6):
        m.cable([(.102*sin(a),.118+j*.005+.014*cos(a)+.005*sin(2*a),.113*cos(a)-.003)
                 for a in np.linspace(0,tau,33)],.0049,gold if j in [0,5] else '29736a',6,2 if j in [0,5] else 3)
    m.bulb((0,.143,.111),(.016,.023,.007),gold,2,12,7)
    m.bulb((0,.144,.117),(.009,.014,.006),'305e65',2,11,6)
    for sign in [-1,1]:
        m.cable([(.017*sign,.07,.104),(.008*sign,.093,.107),(.006*sign,.113,.103)],.0022,cream,6,2)


def make():
    light()
    grass_bed()
    coronet()
