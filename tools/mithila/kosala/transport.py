"""Moving craft, draught horses and the royal chariot."""
from kiln import *
from draught import make as horse
from ratha import coach


def ferry():
    m=Mesh('riverboat')
    def hull(t,s):
        u=abs(t)**2.45
        # Carved prow, continuous bilge, and a rising stern.
        spread=(1.12+.24*s-.14*s*s)*(1.-.973*u)
        return spread,-.43+.93*s+.79*u+max(0.,t)**8*.46,t*4.7
    row=np.linspace(-1,1,39)
    for sign in [-1,1]:
        for k in range(6):
            planks=[]
            for s in np.linspace(k/6,(k+1)/6,4):
                y=[hull(t,s) for t in row]
                planks.append([(sign*(x+.007*sin(s*pi*6)),h,z) for x,h,z in y])
            m.grid(planks,['5c3826','75482c','8d5230','a76337','ae6732','ac6133'][k],1,sign>0)
        for s,r,c in [(1.,.055,'452620'),(.71,.029,red),(.66,.016,gold),(.52,.015,cream)]:
            edge=[hull(t,s) for t in row]
            m.cable([(sign*(x+.011),y,z) for x,y,z in edge],r,c,8)
    for k in range(-17,18):
        z=k*.242
        low=hull(z/4.7,.54)
        m.box((0,low[1],z),(2.*low[0]-.08,.087,.245),rng.choice([oak,'995834','b77348']),1)
        if k%4==0:
            for sign in [-1,1]:
                m.beam((sign*(low[0]-.058),low[1],z),(sign*(low[0]-.071),low[1]+.422,z),.043,'68422e')
    for z in [-3.15,-2.65,.482,.738,2.67,2.92]:
        x,y,_=hull(z/4.7,1)
        m.box((0,y-.09,z),(2*x,.087,.297),umber,1)
    for end in [-1,1]:
        x,y,z=hull(end,1)
        m.turn((0,y-.19,z),[(0,.115),(.32,.097),(.34,.14),(.47,.1),(.53,.014)],brass,2)
        for n in range(8):
            m.bulb((0,y+.16-.049*n,z-end*.089*n),(.078,.075,.074),gold if n%2 else 'ed6530',0,7,5)
    for sign in [-1,1]:
        for z in [.094]:
            m.beam((sign*1.22,.39,z),(sign*1.22,.824,z),.047,ebony)
            m.bulb((sign*1.22,.83,z),(.063,.078,.062),copper,2)
        m.beam((sign*1.198,.76,.094),(sign*1.198,.912,.094),.024,copper)
    m=Mesh('oar')
    m.beam((0,0,-.988),(0,0,1.93),.033,oak,n=12)
    m.beam((0,0,-.963),(0,0,-.406),.045,umber)
    m.bulb((0,0,1.96),(.16,.037,.53),oak,1,n=12,h=8)
    for z in [1.49,1.57,2.19,2.26]:
        m.box((0,0,z),(.22 if z>2 else .12,.07,.036),cream)
    from raft import fittings
    fittings()
    # Dry reeds and cane form a deck. Lash a low woven seat to it.
    m=Mesh('reeds')
    for i in range(39):
        x=1.271-i*.0671
        r=rng.uniform(.023,.039)
        m.beam((x,.139,-1.724),(x,.144,1.714),r,rng.choice(['d29e4d','d59b53','a77233','dea357']),r*.92,6)
    for j in range(5):
        z=-1.539+j*.77
        m.beam((-1.296,.164,z),(1.307,.17,z),.034,'8e5d38',.035,8)
        for k in [-1,1]:
            for i in range(3):
                x=(1.17-.033*i)*k
                m.cable([(x,.076+.135*cos(a),z+.071*sin(a)) for a in np.linspace(0,tau,11)],.013,cream,5)
    m=Mesh('river_seat')
    for x in [-.369,.369]:
        for z in [-.186,.196]:
            m.beam((x,0,z),(x,.445,z),.051,umber)
        m.beam((x,.412,-.239),(x,.42,.239),.045,oak)
    for j in range(14):
        z=-.2+.031*j
        m.beam((-.417,.428,z),(.417,.428,z),.024,cream if j%2 else 'ad853e',.021,6)
    for x in np.linspace(-.372,.372,19):
        m.cable([(x,.438+.016*(-1)**j,j*.042-.218) for j in range(12)],.012,'744729',4)
    # Folded robes, a basket and a short digging implement.
    m=Mesh('basket')
    m.turn((0,0,0),[(.0,.14),(.02,.146),(.189,.221),(.24,.237),(.25,.201)],oak,1,19)
    for j in range(11):
        h=.018+.01987*j
        r=.146+.00847*j
        m.cable([(r*cos(a),h,r*sin(a)) for a in np.linspace(0,tau,21)],.011,cream if j%3==0 else 'ab6638',6)
    for j in range(13):
        a=tau*j/13.
        m.beam((.145*cos(a),.005,.145*sin(a)),(.235*cos(a),.245,.235*sin(a)),.013,umber,n=5)
    m.cable([(.231*cos(a),.222+.392*sin(a),0.) for a in np.linspace(0,pi,15)],.021,oak,6)
    for colour,y in [(red,.245),(indigo,.301)]:
        m.bulb((0,y,0),(.18,.041,.161),colour,3,14,8)
        m.bulb((0,y,-.081),(.166,.044,.051),brass,3,14,8)
    m.beam((.339,.067,-.453),(.35,.074,.482),.026,oak)
    m.box((.35,.092,-.443),(.22,.053,.237),'4b4754',2)
    m=Mesh('paddle')
    m.beam((0,.0,0),(0,-1.62,0),.032,oak,.027,11)
    m.beam((-.135,.0,0),(.135,.0,0),.038,umber,n=9)
    m.bulb((0,-1.598,0),(.139,.386,.022),oak,1,13,9)
    for h in [-1.37,-1.39,-1.72]:
        m.box((0,h,0),(.223,.014,.036),cream)
