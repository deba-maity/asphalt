"""Sal canopy, vine forks, path markers and hill accents at Chitrakuta."""
from kiln import *
from march import tube

wood=['78503a','573e31','69402a','6e4732']
tips=['59713a','526d33','708842','355e30','45652a']
STEP=.387
TOP=15


def tuft(m,p,axis,size,r,flowers=False):
    side,t,other=frame(axis)
    for j in range(7):
        a=j*tau/7+.417*size
        d=side*cos(a)+other*sin(a)
        u=unit(d+t*r.uniform(-.32,1.3))
        normal=unit(np.cross(u,t))
        path=p+size*t*.064*j
        reach=size*r.uniform(.53,.92)
        curl=reach*r.uniform(.073,.314)
        m.grid([[path+u*f*reach+normal*w*s*reach*.26-up*(f*f*curl+abs(s)*.052*reach)
                 for s in (-1.,.0,1.)] for f,w in [(0,.07),(.26,.78),(.67,1.),(1.,.021)]],r.choice(tips),3)
    if flowers:
        tip=p+t*size*.684
        m.beam(p,tip,.013*size,'948146',.006*size,4,1,False)
        for j in range(8):
            a=j*2.19
            q=p+(tip-p)*(.53+.077*j)+(side*cos(a)+other*sin(a))*.092*size
            m.bulb(q,array([.096,.118,.093])*size,r.choice(['e1b65b','f8e2a4','f1d179']),0,5,3)


def foothold(j):
    x=(-1. if j%2 else 1.)*(.231+.043*sin(j*2.136))
    z=.639-.007*j+.016*sin(1.72*j)
    return array((x,STEP*j-.061,z))


def sal():
    m=Mesh('flowering_sal')
    r=random.Random(461)
    # A tapering trunk with separate buttresses and undulating bark.
    def bark(y,rad,a):
        d=rad*(1.+.051*sin(a*9.+y*.527)+.032*cos(5*a-y*.398))
        return array((cos(a)*d+.012*y*sin(y*.663),y,d*sin(a)-.004*y*y))
    rows=[(-.1,.93),(.32,.68),(.85,.586),(1.384,.523),(2.3,.503),(3.648,.472),
          (4.73,.441),(5.72,.431),(6.671,.393),(7.852,.349),(8.91,.297),
          (9.513,.224),(10.668,.141),(11.1,.02)]
    m.grid([[bark(y,d,a) for a in np.linspace(0,tau,46)] for y,d in rows],wood[1],1,True,True)
    for n in range(24):
        a=tau*n/24
        m.cable([bark(y,d*.986,a+.079*sin(1.331*y)) for y,d in rows],r.uniform(.016,.044),r.choice(wood),5,1)
    for n in range(14):
        a=tau*n/14
        if sin(a)>.52:continue
        m.cable([bark(.068+1.594*(1.-s)**4,.411+1.827*s+.031*sin(n),a+.12*sin(s*5.186))
                 for s in np.linspace(0.,1.,9)],r.uniform(.123,.216),wood[n%4],7,1)
    # Broken branches enter from different sides. A pair of vines winds
    # around them. Animation and modelling share the same grip coordinates.
    for n in range(1,TOP+5):
        at=foothold(n)
        sign=np.sign(at[0])
        mid=at+(.063*sign,-.031,-.157)
        start=bark(at[1]-.257,.24,pi*.5-sign*.644)
        end=at+(.119*sign,r.uniform(-.053,.018),.103)
        tube(m,[(*start,.142),(*mid,.113),(*at,.084),(*end,.062)],wood[n%4],1,8)
        m.bulb(end,(.066,.054,.043),'bc8b56',1,6,4)
        if n%3==0:
            tip=at+(.459*sign,-.079,-.117)
            m.beam(mid,tip,.069,wood[n%4],.014,6)
            tuft(m,tip,(sign,.61,.08),.266,r,n%6==0)
    for s in [-1.,1.]:
        m.cable([(s*(.452+.061*sin(t*4.75)),t,.408+.056*sin(t*4.143+s)) for t in np.linspace(0.,8.,59)],
                .027,'674426',6,1)
    # A weight-bearing bough continues out over the eastward view.
    tube(m,[(.0,5.191,.0,.34),(.18,5.414,.344,.28),(.231,5.578,.655,.214),
        (.547,5.627,.774,.177),(1.184,5.684,.858,.124),(2.233,5.588,1.733,.071),
        (3.574,5.89,2.83,.015)],wood[2],1,12)
    for k in range(7):
        point=array((3.47+r.random()*.53,5.53+r.random()*.68,2.784+r.random()*.55))
        tuft(m,point,(.941,.644,.1),.627,r,True)
    for n in range(17):
        a=2.399*n
        y=5.61+n*.263
        # The side where Lakshmana looks out stays open.
        if 4.249<a%tau<6.28 and y<8.7:a+=2.
        if cos(a)>.17 and y<8.:a+=pi*.96
        start=bark(y,.0,a)
        horizontal=array([cos(a),.0,sin(a)])
        cross=np.cross(horizontal,up)
        reach=r.uniform(2.37,4.422)
        centre=start+horizontal*reach*.51+up*.952
        fork=centre+up*r.uniform(.28,1.57)+horizontal*reach*.302
        tube(m,[(*start,.197),(*centre,.112),(*fork,.061)],r.choice(wood),1,7)
        for j in range(6):
            tip=fork+cross*r.uniform(-1.183,1.304)+up*r.uniform(-.37,.891)+horizontal*r.uniform(-.3,1.13)
            m.beam(centre,tip,.056,wood[j%4],.017,6,1,False)
            tuft(m,tip,unit(tip-centre),r.uniform(.683,1.281),r,j%3==0)

def strips():
    m=Mesh('knot')
    for n in range(3):
        m.cable([(.417*cos(a),1.246+.069*n-.091*cos(a+1.137)+.017*n*sin(a*3.),.417*sin(a))
                 for a in np.linspace(.0,tau,31)],.049,'be854a' if n%2 else 'ba7941',7,1)
    for n in range(6):
        m.cable([(.127*sin(a)+.054,.0+.059*sin(a*2.+n*.48)+1.324+n*.021,
           .423+.081*cos(a)) for a in np.linspace(.0,tau,19)],.026,'c29362' if n%2 else '8e5e3e',5,1)
    for k in range(4):
        m.grid([[((.051+k*.018)*sin(t*3.41+.83)+.037*u-.037*k,1.374-t*(.716-k*.046)+.021*u*sin(k),
            .495+t*.194+.053*sin(t*7.+u*.431+k*.151)) for u in [-1.,0.,1.]]
            for t in np.linspace(.0,1.,12)],['be8255','a45e38','da9c5a','bf7846'][k],3)
    for j in range(21):
        a=j*2.48
        m.beam((.061*sin(a),1.331,.511),(.182*cos(a),1.591+.177*sin(a),.73+.078*cos(a*2.)),.009,cream,.002,5,1,False)



def pass_stones():
    # Chitrakuta's terraces are cut in irregular horizontal beds. A low
    # spur breaks the line of sight to the pass from the foot of the sal.
    m=Mesh('spur')
    r=random.Random(2491)
    def stone(x,y,z,a,h,b,seed):
        strata=[(-.12,.81),(.138,.937),(.31,1.),(.453,1.),
                (.514,.96),(.534,.881),(.551,.936),(.66,.944),
                (.759,.92),(.897,.869),(.972,.728),(1.,.51),(1.014,.006)]
        theta=np.linspace(0.,tau,19)
        marks=[r.uniform(.899,1.132) for s in theta[:-1]]
        marks.append(marks[0])
        def form(t,u,size,i):
            dx=cos(t)
            dz=sin(t)
            uneven=marks[i]+.027*cos(7.*t+seed+3.241*u)+.019*sin(13.1*u+3.*t)
            k=size*uneven
            return (x+a*(dx*k+.13*u),y+h*(u+.031*sin(5*t+seed)+.077*cos(t+seed)*size),
                    z+b*(dz*k-.147*u))
        rings=[[form(t,u,size,i) for i,t in enumerate(theta)] for u,size in strata]
        shade=[.68,.776,.811,.97,.891,.691,.937,.95,.977,1.,1.06,1.033,.944]
        tint=array(shade)[:,None]*array(marks)[None,:]
        m.grid(rings,r.choice(['7a6351','796755','846952','89694d','766350']),8,True,True,tint=tint)
    for j in range(14):
        x=r.uniform(-1.331,1.712)
        z=r.uniform(-2.386,1.933)
        stone(x,.0,z,r.uniform(1.03,1.78),r.uniform(1.485,2.834),r.uniform(1.123,1.827),j*1.52)
    stone(-.77,.61,-.786,2.045,3.419,2.71,.663)
    stone(.22,1.282,1.79,1.56,2.473,1.832,1.546)
    for j in range(5):
        stone(.05+j*.318,2.78,-2.456+j*.813,1.203,1.567+r.uniform(-.19,.319),1.47,j*2.29)
    for j in range(47):
        s=r.uniform(.141,.83)
        a=j*2.119
        x=(2.413+r.random()*.871)*cos(a)
        z=(3.441+r.random()*.237)*sin(a)
        stone(x,-.173,z,s,s*r.uniform(.79,1.27),s*.72,a)
    for j in range(34):
        if j<19:
            x=r.uniform(-2.03,1.793)
            y=r.uniform(3.293,4.246)
            z=r.uniform(-1.962,1.645)
        else:
            a=j*1.079
            x,y,z=2.933*cos(a),.245,3.419*sin(a)
        for k in range(3):
            twig=array((x+.341*cos(k*2.19),y+.23*r.random(),z+.187*sin(j+k)))
            tuft(m,twig,(.34,.73,.22),.713,r,j%4==0)


def make():
    sal()
    strips()
    pass_stones()
