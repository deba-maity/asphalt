"""The first assault. Sapper screens, archer cover and signal fires.

The sentry pavises preserve the original 1.171 by 1.292 m sight target.
Their grips are behind the curved shell. The four rock piles are in
frames tangent to Lakshmana's dashes, with the chased side facing him.
"""
from math import cos, pi, sin, tau
from random import Random

from contact import contact
from fortress import (BRONZE, CLAY, CORD, FLAME, GOLD, HEM, IRON, LACQUER,
                      PLATE, WOOD, boss, cloth, rectangle)
from mesh import Part, add, tint, unit
from suvela import chipped, slabs

BARK=('623827',3)
CANE=('bd8353',3)
ROCK=('796457',14)
DARK=('53473d',14)
COAL=('332226',3)


def pavise():
    """Hammered rim on a domed, dark lacquer shield."""
    m=Part()
    n=32
    def point(i,r,depth):
        a=i*tau/n
        return .5855*r*cos(a),.646*r*sin(a),depth
    prev=[]
    for r,depth,paint in [(1.,-.055,IRON),(1.,.013,IRON),(.974,.028,BRONZE),(.931,.041,GOLD),
                          (.881,.033,PLATE),(.826,.046,LACQUER),(.726,.052,LACQUER),(.459,.076,LACQUER),
                          (.39,.084,BRONZE),(.318,.078,IRON),(.217,.086,PLATE)]:
        row=[point(i,r,depth) for i in range(n)]
        if prev:
            for j in range(n):
                colour=tint(paint,.91+.077*cos(j*2.17)) if paint==LACQUER else paint
                m.face(colour,[prev[j-1],prev[j],row[j],row[j-1]])
        prev=row
    for i in range(n):
        m.face(BARK,[(.0,.0,.031),point(i,1.,-.055),point(i+1,1.,-.055)],reverse=True)
        if i%2:continue
        a,b=point(i-.86,.53,.077),point(i+.86,.53,.077)
        tip=point(i,.761,.062)
        heart=point(i,.416,.087)
        centre=point(i,.56,.104)
        for p,q in ((a,tip),(tip,b),(b,heart),(heart,a)):
            m.face(BRONZE if i%4 else GOLD,[p,q,centre])
        boss(m,GOLD,point(i,.917,.037),(.027,.026,.021),6)
    boss(m,IRON,(.0,.0,.076),(.145,.156,.061),16)
    boss(m,GOLD,(.0,.0,.113),(.099,.109,.047),12)
    for s in (-1,1):
        m.branch(IRON,(s*.16,.0,.0),(s*.16,.0,-.132),.029,.037,7)
    m.branch(BARK,(-.166,.0,-.132),(.166,.0,-.132),.037,.036,8,caps=True)
    return m


def hurdle(seed):
    m=Part()
    rng=Random(65912+1111*seed)
    for j in range(3):
        x=(j-1)*.629
        z=-.207+.133*cos(2.3*j)
        h=[.927,1.266,.743][j]+.067*sin(3.81*seed+1.77*j)
        shade=[ROCK,DARK,CLAY] if seed else [DARK,ROCK,ROCK]
        slabs(m,rng,(x,-.071,z),.786,h,.441,.019*(j-1),shade[j])
    # Stones and split rock facing the archers. Keep fragments inside
    # the radius cleared on the exit side of each guide mark.
    for j in range(15):
        x=(j-7)*.133
        z=.165+.046*rng.random()
        r=rng.uniform(.093,.26)
        chipped(m,rng,(x,-.038,z),r,r*.987,r*.81,ROCK if j%2 else CLAY)
    if seed:
        # Two lengths of the old revetment have held together.
        for i in range(3):
            y=.224+i*.142
            m.branch(BARK,(-1.184,y-.053,.204),(.871,y+.116,.213),.087,.076,8,caps=True)
        for x in [-.716,.581]:
            m.branch(CANE,(x,-.073,.344),(x,.727,.267),.057,.077,7,caps=True)
            for i in range(4):
                p=x,.429+i*.042,.304-.003*i
                m.branch(CORD,p,add(p,(0.,.031,0.)),.089,sides=7)
    return m


def screen():
    """Lanka's wicker firing screen under a peaked rawhide hood."""
    m=Part()
    for i in range(9):
        x=(i-4)*.423
        top=2.119+.176*cos(i*1.78)
        m.branch(BARK,(x,-.13,.0),(x,top,.0),.078,.063,7,caps=True)
        m.branch(CANE,(x,top-.034,.0),(x+.037,top+.271,.0),.066,.006,6)
        for y in (.337,1.517,1.589):
            m.branch(CORD,(x,y,.0),(x,y+.057,.0),.089,sides=6)
    for i in range(11):
        y=.212+.116*i
        prev=None
        for j in range(17):
            x=(j-8)*.2115
            p=x,y+.032*sin(1.48*x),.114*cos(j*pi*.5+i*pi)
            if prev:m.branch(tint(CANE,.771+.119*sin(i*2.761)),prev,p,.059,.056,5)
            prev=p
    for s in (-1,1):
        x=s*1.542
        m.branch(WOOD,(x,-.142,-1.319),(x,2.617,-1.139),.103,.078,7,caps=True)
        m.branch(WOOD,(x,.162,-1.238),(x,1.171,.0),.083,.063,7)
        m.branch(PLATE,(x,-.047,.733),(x,2.173,.0),.057,.053,6)
        m.branch(BARK,(x,2.497,-1.268),(x,2.119,.39),.064,.061,7)
    m.branch(WOOD,(-1.824,2.517,-1.163),(1.824,2.517,-1.163),.067,sides=7)
    m.branch(WOOD,(-1.843,2.169,.0),(1.843,2.169,.0),.064,sides=7)
    def top(u,v):
        return (u-.5)*3.863,2.576-.448*v-.093*sin(pi*v)+.028*cos(33.*u),-1.426+1.752*v
    cloth(m,HEM,18,5,top)
    for j in range(12):
        a,b,c=top(j/12,1.),top((j+1)/12,1.),top((j+.5)/12,1.)
        m.face(HEM,[a,b,add(c,(.0,-.137-.041*cos(j*2.71),.063))],
               uv=[(.0,.0),(1.,.0),(.5,1.)])
    for i in range(2):
        z=-1.31-.067*i
        m.branch(CORD,(-1.53,2.511,z),(1.53,2.511,z),.027,sides=6)
    # Arrows lodged in the reeds, angled into the ground.
    for i in range(7):
        p=1.314*cos(i*4.114),.813+.411*sin(i*2.19),.0
        q=add(p,(.161*sin(i*5.1),.412+.193*cos(i),1.071+.273*sin(1.113*i)))
        m.branch(WOOD,p,q,.018,.013,5)
        m.branch(CORD,add(q,(.0,-.053,-.173)),q,.03,.037,5)
    return m


def screen_shadow():
    m=Part()
    rectangle(m,.0,.0,-.224,1.843,.473,.669,.486)
    rectangle(m,.0,1.172,.0,1.604,.723,.384,.412)
    rectangle(m,.0,2.421,-.371,1.824,.816,.317,.583)
    return m


def beacon():
    """Broad copper fire basket, held in a tripod of charred wood."""
    m=Part()
    for j in range(3):
        a=j*tau/3
        v=sin(a),0.,cos(a)
        p=.426*v[0],-.091,.426*v[2]
        q=.364*v[0],1.277,.364*v[2]
        m.branch(BARK,p,q,.076,.053,7,caps=True)
        m.branch(BRONZE,add(p,(.0,.103,.0)),add(p,(.0,.223,.0)),.089,.083,8)
        m.branch(WOOD,(.352*v[0],.166,.352*v[2]),(.0,.661,.0),.053,.067,6)
    m.profile(PLATE,.0,.0,[(.617,.131),(.877,.369),(.967,.429),(1.197,.581)],16,caps=True)
    for y,r in ((.874,.383),(1.14,.556),(1.196,.586)):
        m.profile(GOLD,.0,.0,[(y-.03,r),(y,r+.033),(y+.036,r+.017)],16)
    for i in range(16):
        a=i*tau/16
        m.branch(IRON,(.371*sin(a),.862,.371*cos(a)),(.613*sin(a),1.271,.613*cos(a)),
                 .033,.029,6,caps=True)
    for j in range(8):
        a=j*2.183
        p=(.387*sin(a),1.167+.036*sin(a*4.),.38*cos(a))
        q=(-.366*sin(a),1.281+.086*sin(a),-.388*cos(a))
        m.branch(COAL,p,q,.074,.091,7,caps=True)
        m.branch(FLAME,(p[0]*.688,1.237,p[2]*.688),
                 (p[0]*.384,1.917+.271*sin(a*3.17),p[2]*.384),.134,.009,7)
    return m


def glow():
    m=Part()
    contact(m,(0.,0.,0.),(2.864,2.171),.987,count=18,solid=.19)
    return m


def gust():
    """Leaves retain their spine and cupped edge as they tumble."""
    m=Part()
    for i in range(3):
        with m.place((.197*cos(i*4.511),.046*i,.236*sin(i*3.69)),i*2.671):
            colour=[('ab6224',8),('737833',8),('c69a46',8)][i]
            m.branch(CANE,(.0,.0,-.161),(.0,.013,.147),.006,.003,4)
            for s in (-1,1):
                last=(0.,.004,-.115)
                mid=last
                for j in range(1,6):
                    v=j/5
                    tip=(s*.073*sin(pi*v)+.002*s,.014+.041*sin(2.41*v),-.115+.27*v)
                    end=(.0,.008+.006*v,tip[2])
                    if j==1:m.face(colour,[last,tip,end])
                    else:m.face(colour,[last,tip,end,mid])
                    last,mid=tip,end
    return m


def parts():
    return {"FrontShield":pavise(),"FrontGrey":hurdle(0),"FrontRed":hurdle(1),
            "FrontScreen":screen(),"FrontScreenShade":screen_shadow(),"FrontBeacon":beacon(),
            "FrontGlow":glow(),"FrontGust":gust()}
