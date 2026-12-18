"""The potters' quarter, the river stair and the field road to Nandigrama."""
from kiln import *


def cottages():
    for k in range(2):
        m=Mesh('clay_home' if k==0 else 'lime_home')
        c='d6864c' if k==0 else 'e9c48e'
        trim='98351e' if k==0 else '206459'
        # Rammed plinth and a deep shade line where the plaster meets the thatch.
        m.turn((0,0,0),[(0,2.363),(.13,2.351),(.193,2.33),(.232,2.16),(.24,2.121)],'945233',1,27)
        m.turn((0,0,0),[(.228,2.145),(.471,2.126),(1.811,2.061),(2.435,2.033)],c,1,27)
        for y,rad,h in [(.203,2.16,.225),(.484,2.14,.041),(.566,2.135,.028),(1.789,2.08,.076),(1.941,2.069,.046)]:
            m.turn((0,y,0),[(0,rad),(h,rad-.004)],trim,0,27)
        m.turn((0,1.973,0),[(.0,2.061),(.27,2.063),(.411,2.054)],'753b21',1,27)
        # Planks, threshold stones and the little reed shutters.
        m.box((0,.123,2.357),(1.347,.244,.62),'b57957',8)
        m.box((0,1.11,2.139),(1.237,1.897,.116),ebony)
        for j in range(8):
            m.box(((j-3.5)*.136,1.109,2.205),(.13,1.666,.04),['784326','673624','824422'][j%3],1)
        for y in [.63,1.552]:
            m.box((0,y,2.233),(1.132,.093,.032),umber,1)
        for side in [-1,1]:
            m.box((side*.621,1.164,2.184),(.136,2.081,.209),trim,1)
            m.box((side*2.113,1.32,0),(.063,.789,.946),ebony)
            for j in range(6):
                m.box((side*2.148,1.32,(j-2.5)*.13),(.061,.782,.071),oak,1)
            for y in [.91,1.751]:
                m.box((side*2.098,y,0),(.284,.098,1.103),trim,1)
        m.box((0,2.071,2.179),(1.501,.187,.226),umber,1)
        for i in range(16):
            x=i*.087-.653
            y=1.912+.277*x*x
            m.bulb((x,y,2.283),(.055,.064,.041),['eca626','e85921',gold,green][i%4],0,5,3)
        # Comb out each course of straw. The irregular edge casts shade
        # on the course below. A rope compresses the crown.
        r=random.Random(7924+k)
        for j in range(5):
            n=98-12*j
            rim=2.752-.491*j
            y=2.169+.343*j
            theta=np.linspace(0,tau,n+1)
            rays=np.column_stack((np.cos(theta),np.zeros(n+1),np.sin(theta)))
            heights=np.array([r.uniform(-.083,.055) for _ in range(n)]+[0.])
            heights[-1]=heights[0]
            start=rays*(rim+heights[:,None]*.28)+up*(y+heights[:,None])
            rows=[start-.173*rays+.043*up,start,start*.0+rays*(rim-.197)+up*(y+.17),
                  rays*(rim-.728)+up*(y+.483)]
            streak=np.array([r.uniform(.77,1.168) for _ in range(n)]+[1.])
            streak[-1]=streak[0]
            brightness=streak[None,:]*np.array([.517,.973,1.,.673])[:,None]
            m.grid(rows,'d2994a' if k==0 else 'bf8748',1,False,True,tint=brightness)
        m.turn((0,3.85,0),[(0,.452),(.258,.155),(.382,.167),(.461,.232),(.492,0)],'ae7334',1,13)
        m.turn((0,4.113,0),[(0,.162),(.091,.169)],umber,1,13)


def pottery():
    m=Mesh('kiln')
    m.turn((0,0,0),[(0,1.208),(.218,1.201),(.316,1.097),(.997,1.016),(1.47,.879),
        (1.681,.716),(1.956,.381),(2.046,.296),(2.068,.233),(1.76,.231)],'a54626',8,23)
    for j in range(7):
        y=.379+j*.195
        radius=1.114-.025*j-.041*max(j-3,0)
        m.turn((0,y,0),[(0,radius),(.019,radius)],'7d361f',1,23)
    m.box((0,.426,1.137),(.592,.681,.09),'241416',1)
    for sign in [-1,1]:
        for j in range(4):
            m.box((sign*.383,.117+j*.196,1.125),(.196,.189,.374),'83452d',8)
    m.box((0,.847,1.088),(1.068,.187,.378),'71361f',8)
    for j in range(13):
        m.bulb((.155*sin(j*3.42),.157+j*.009,1.199+.118*cos(j*4.6)),(.099,.093,.121),'831e0b' if j%2 else '852d0f',0,7,4)
    m=Mesh('river_steps')
    # A level apron ashore and submerged lowest step.
    for j in range(6):
        for i in range(8):
            height=.573-.093*j
            m.box(((i-3.5)*1.095,-.524+height*.5,1.119-.46*j),(1.081,height,.478),
                  ['c5865b','b98059','d49164'][(j+i*2)%3],8)
    for x in [-4.473,4.473]:
        m.box((x,-.082,0),(.224,.41,3.),'955437',8)
        for z in [-1.09,.934]:
            m.beam((x,-.273,z),(x,1.107,z),.113,oak,.084)
            m.turn((x,.876,z),[(0,.118),(.219,.122)],'c3854f',1,9)


def grain():
    m=Mesh('furrows')
    r=random.Random(2857)
    for i in range(11):
        x=(i-5)*.556
        m.grid([[(x+dx,y,z) for dx,y in [(-.279,.016),(-.147,.087),(.084,.103),(.281,.023)]]
             for z in [2.74,-2.74]],'744228',1)
        for j in range(17):
            z=(j-8)*.312+r.uniform(-.122,.122)
            base=array((x+r.uniform(-.06,.061),.082,z))
            size=r.uniform(.43,.687)
            for k in range(3):
                t=2.17*k+r.uniform(-.42,.37)
                edge=(east*cos(t)-along*sin(t))*.038
                outward=(along*cos(t)+east*sin(t))*.268
                mid=base+outward*.28+up*size*.72
                tip=base+outward+up*size
                m.grid([[base-edge*.36,base+edge*.36],[mid-edge,mid+edge],[tip-edge*.06,tip+edge*.06]],
                    r.choice(['a3a043','888839','c9b04a','708637']))
            a=base+up*size
            m.panel(base-east*.023,base+east*.023,a+east*.017,a-east*.017,'d4a04b')
            tip=a+up*.21+along*.075
            m.panel(a-east*.033,a+east*.033,tip+east*.016,tip-east*.016,'f3c059')


def make():
    cottages()
    pottery()
    grain()
