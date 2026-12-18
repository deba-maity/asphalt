"""Regalia held in trust at Nandigrama, separate from the royal palace."""
from kiln import *
import court


def chhatra():
    m=Mesh('chhatra')
    # Origin at the crook of the palm. The shaft projects through the
    # crown of the parasol, whose fabric is scalloped between the ribs.
    m.beam((.0,-.663,0),(.0,1.179,.0),.021,umber,.016,12)
    for level in [-.672,-.187,-.134,.106,.136,.981,1.152]:
        m.beam((0,level,0),(0,level+.036,0),.026,brass,n=12,mat=2)
    m.bulb((0,-.661,.0),(.041,.063,.041),gold,2,12,7)
    m.turn((.0,1.097,.0),[(0,.049),(.11,.12),(.149,.085),(.193,.044),(.213,.054),(.28,.042),(.381,.005)],gilt,2,15)
    count=16
    def canopy(t,a):
        r=t*.988
        return array([r*cos(a),1.184-.213*t*t-.038*t*t*(1.-cos(a*count)),r*sin(a)])
    a=np.linspace(0,tau,97)
    for r,s,c,mat,detail in [(.01,.26,'f3cf79',2,4),(.26,.794,'fff0ce',3,7),(.794,.833,brass,2,2),(.833,.86,'9d2c2c',3,2),(.86,.971,'f0e5c9',3,3),(.971,1.,gold,2,2)]:
        m.grid([[canopy(t,q) for q in a] for t in np.linspace(r,s,detail)],c,mat,False,True)
    for i in range(count):
        angle=i*tau/count
        line=[canopy(t,angle)-up*.019 for t in np.linspace(.051,.997,9)]
        m.cable(line,.011,copper,6,2)
        p=line[-1]
        m.bulb(p,(.021,.032,.021),gold,2,7,5)
        m.beam(p,p-up*.089,.007,gold,n=6,mat=2)
        m.turn(p-up*.176,[(0,.019),(.046,.009),(.058,.016),(.083,.01)],brass if i%2 else red,2,7)
        m.beam((.0,.86,.0),line[5],.009,brass,n=6,mat=2)
        edge=[canopy(1.,angle+v*tau/count) for v in np.linspace(0,1,7)]
        m.grid([edge,[v-up*.038 for v in edge]],'fff1d1',3)


def dais():
    m=Mesh('dais')
    # Folded textile seat on a simple wooden throne. The padukas remain
    # visible from the front at the height of a kneeling petitioner.
    m.box((0,.031,.0),(1.534,.046,1.231),'963823',3)
    for x in [-.39,.39]:
        for z in [-.286,.286]:
            m.turn((x,.05,z),[(.0,.066),(.036,.077),(.062,.046),(.143,.068),(.229,.029),(.282,.07),(.334,.056)],brass,2,10)
        m.box((x,.235,.0),(.042,.069,.59),teak,1)
    m.box((0,.37,.0),(.941,.118,.714),teak,1)
    m.box((0,.398,.0),(.993,.023,.748),gold,2)
    m.box((0,.462,.0),(.92,.092,.683),'7f1420',3)
    for i in range(8):
        court.lotus(m,(-.385+i*.109,.353,.367),along,.037,7)
    m.box((.0,.857,-.339),(.857,.92,.084),teak,1)
    m.bulb((.0,1.289,-.334),(.438,.184,.049),brass,2,16,8)
    m.box((.0,.914,-.285),(.749,.798,.029),'983527',3)
    court.lotus(m,array((.0,1.091,-.263)),along,.214,14)
    for i in range(55):
        a=tau*i/55
        x=cos(a)*rng.uniform(.61,.699)
        z=sin(a)*rng.uniform(.45,.553)
        m.bulb((x,.092,z),(.045,.041,.042),rng.choice(['cc5234','e99938','f6b837']),3,6,3)
    m=Mesh('chauri')
    m.beam((.0,-.121,.0),(.0,.31,.0),.019,teak,n=8)
    for h in [-.104,.076,.112,.264]:
        m.beam((.0,h,.0),(.0,h+.023,.0),.022,brass,n=8,mat=2)
    for j in range(21):
        a=tau*j/21
        edge=along*sin(a)+east*cos(a)
        hair=[]
        for t in np.linspace(.0,1.,9):
            p=up*(.289+.206*sin(t*pi*1.344)-.106*t)+along*(.345*t+.111*t*t)
            p+=edge*(.023+.056*t+.016*sin(pi*t))+up*.019*sin(t*7.+j*13.)
            hair.append(p)
        m.cable(hair,rng.uniform(.009,.017),['f5e5c9','cba982','e8cfaa'][j%3],5,3)
    m=Mesh('petition')
    for j in range(3):
        y=.014*j
        m.box((.0,y,.0),(.344,.015,.128),['dab976','d19d53','e2ba76'][j],1)
        for s in [-1.,1.]:m.box((s*.117,y,.0),(.012,.019,.133),red,3)
    for x in np.linspace(-.142,.142,19):
        for z in [-.045,-.016,.015,.041]:
            m.box((x,.038,z),(.007,.001,rng.uniform(.007,.017)),umber,1)


teak='753c20'
gilt='d29542'


def make():
    dais()
    chhatra()
