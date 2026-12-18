"""Terracotta milk pots and reed packing for the first petition."""
from kiln import *


def make():
    m=Mesh("milk_jar")
    # Thrown clay with fired red slip. The opening and the foot are
    # returned to the inside so the same jar works empty or full.
    m.turn((0,0,0),[(0,0),(0,.079),(.014,.087),(.031,.086),(.061,.129),
          (.102,.157),(.159,.171),(.212,.166),(.239,.154),(.284,.12),
          (.312,.092),(.358,.089),(.372,.102),(.383,.106),(.392,.1),
          (.397,.092),(.392,.08),(.379,.076),(.332,.075),(.268,.094),
          (.201,.133),(.048,.065),(.048,.0)],"b95e36",0,28)
    for y,r,col in [(.053,.12,"db8149"),(.152,.171,"f6ae6c"),(.162,.173,"73342b"),
                    (.193,.169,"73342b"),(.207,.168,"f7b365"),(.299,.108,"e29a55"),
                    (.32,.093,"753221"),(.367,.103,"87412f")]:
        m.turn((0,y,0),[(0,r-.002),(.002,r+.002),(.007,r+.001),(.008,r-.003)],col,0,28)
    for a in np.linspace(0,tau,31)[:-1]:
        m.bulb((.171*cos(a),.181,.171*sin(a)),(.006,.009,.006),cream,0,5,3)
    m=Mesh('milk')
    m.turn((0,0,0),[(.337,.077),(.348,.076),(.345,.042),(.345,.0)],"fff0cf",2,24)
    m=Mesh('stopper')
    m.turn((0,0,0),[(.372,.0),(.375,.107),(.386,.113),(.394,.111),
          (.413,.087),(.419,.035),(.435,.023),(.453,.018),(.457,.0)],"9e4834",0,21)
    m=Mesh('jar_bed')
    # The straw rests below the tie ropes. The pots are added separately.
    for side in [-1,1]:
        for j in range(3):
            y=.035+j*.049
            m.box((.39*side,y,.0),(.037,.045,1.169),'b67c45' if j!=1 else '906137',1)
            m.box((.0,y,.565*side),(.817,.045,.042),oak,1)
        for j in [-2,-1,0,1,2]:
            m.beam((.386*side,.0,j*.268),(.386*side,.199,j*.268),.013,umber,n=5)
    r=random.Random(3317)
    for j in range(127):
        x=r.uniform(-.326,.327)
        z=r.uniform(-.451,.451)
        t=r.uniform(-1.14,1.14)
        m.beam((x-.078*cos(t),.131,z+.081*sin(t)),(x,.044,z),.011,r.choice(['ce9b45','ecbd63','ae7038']),n=4)
    for side in [-1.,1.]:
        for k in [-1,1]:
            p=array([.47*side,.004,k*.363])
            m.cable([p, p+up*.19, p-east*.454*side+up*.339],.018,'c69259',6)
    m=Mesh('work_bench')
    for x in [-.711,.711]:
        for z in [-.251,.251]:
            m.beam((x*1.051,0,z*1.138),(x,.681,z),.049,"7a4425",.063,7)
    for i in range(4):
        m.box((0,.689,(i-1.5)*.187),(1.844,.078,.18),'ab6936' if i%2 else '97572f',1)
    m=Mesh('cup_bowl')
    m.turn((0,0,0),[(0,0),(0,.05),(.021,.066),(.086,.108),(.094,.109),
        (.096,.098),(.025,.054),(.021,0)],'c77743',0,16)
    m=Mesh('cloth_roll')
    for k in range(5):
        m.box((.0,.011+k*.024,.0),(.941-.022*k,.026,.417+.017*sin(k)),cream if k%2 else 'ab3c27',3)
