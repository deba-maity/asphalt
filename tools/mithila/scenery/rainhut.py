"""Seating under Sutikshna's eaves, after the flooded crossing.

The origin is the centre of the temporary cane bench. The front of the
existing reed cottage is 1.36 m behind it. The edge of the weather sheet
matches the drip curtain. Keep the old lamp and seat heights.
"""
from math import cos, sin, tau
from random import Random

from ashram import jar
from contact import contact, trunk
from mesh import Part, add, tint

HEART = ('693c28',3)
BEAM = ('8b4c27',3)
CANES = ('b67b38',3)
BINDING = ('a7643b',3)
RUSH = ('d7a252',3)
RED = ('b13825',6)
FIELD = ('725523',6)
WAX = ('f1c779',6)
DENIM = ('1b6868',6)
FERN = ('4f702e',8)
PALM = ('6b782e',8)
MOSS = ('505628',3)
CUP = ('bc6c28',4)
FLAME = ('ffcb54',4)
LIP = ('f7b945',4)
ENAMEL = ('8d3f29',0)


def rake(z):
    return 2.347-.126*z


def canopy(m,rng):
    for side in (-1.,1.):
        x = 2.13*side
        # Each cane bundle sits on a flared clay shoe. Two rails cross
        # above its rope neck, with an angled strut supporting each.
        m.profile(ENAMEL,x,1.342,[(-.063,.163),(.071,.166),(.119,.111),(.184,.107)],11)
        m.branch(BEAM,(x,.046,1.342),(x,2.271,1.342),.079,.066,10,caps=True)
        m.branch(BEAM,(x,1.611,1.342),(x-.724*side,2.171,1.342),.051,.044,8)
        m.branch(HEART,(x,1.78,1.342),(x,2.251,.591),.044,.049,8)
        for j in range(9):
            y = 1.917+j*.026
            m.profile(BINDING if j%3 else RUSH,x,1.342,
                      [(y-.014,.077),(y,.082),(y+.014,.074)],10)
        for j in range(3):
            z = 1.342+.113*(j-1)
            m.branch(BINDING,(x-.082,1.942,z),(x+.082,2.109,z),.014,.013,5)
        for z in [.891,.247,-.47]:
            m.branch(CANES,(x,.47,z),(x,rake(z)-.073,z),.027,.021,7)
        for j in range(27):
            y = .554+j*.051
            m.branch(tint(RUSH,.817+.177*sin(j*.26)),(x-.034*side,y,-.827),
                     (x-.034*side,y,.92),.026,.027,5,caps=True)
        m.branch(BEAM,(x,.531,-1.231),(x,.531,.939),.043,.041,7,caps=True)
        for j in range(6):
            z = -.776+.328*j
            low = x-.061*side,.459,z
            high = x-.061*side,rake(z)-.086,z
            m.branch(tint(RUSH,.733),low,high,.016,.016,5)
            for k in range(5):
                p = add(low,(-.012*side,.121+.259*k,.0))
                a = add(p,(.0,.079,.093))
                b = add(p,(.0,.079,-.093))
                q = add(p,(.0,.158,.0))
                for tip in (a,b):
                    m.branch(BINDING,p,tip,.011,.011,4)
                    m.branch(BINDING,tip,q,.011,.011,4)
    for j in range(6):
        z = -1.184+.492*j
        m.branch(HEART,(-2.514,rake(z)-.093,z),(2.521,rake(z)-.093,z),.078,.073,9,caps=True)
    for i in range(11):
        x = (i-5)*.471
        m.branch(CANES,(x,rake(-1.491),-1.491),(x,rake(1.728),1.728),.056,.051,8,caps=True)
    # Bundles overlap from back to front. The last ends hang below
    # the ledge and catch the rain, 1.68 to 2.05 m ahead of the seat.
    for i in range(51):
        x = (i-25)*.096
        phase = i*2.41
        spread = rng.uniform(.076,.112)
        p = x-.01,2.71,-1.418
        end = 1.812+.154*cos(4.618*i)+rng.uniform(-.081,.123)
        q = x,rake(.814)+.117,.814
        slant = rng.uniform(-.043,.063)
        t = x+slant,2.142+.054*sin(phase),end
        mat = tint(MOSS if i%4 else FIELD,rng.uniform(.83,1.126))
        for low,high,w,d in [(p,q,.074,spread),(q,t,spread,.037)]:
            rib = add(low,(.0,.042,.0))
            top = add(high,(.0,.037,.0))
            for s in [-1.,1.]:
                edge = add(low,(s*w,.0,.0))
                tip = add(high,(s*d,.0,.0))
                m.face(mat,[rib,top,tip,edge],reverse=s<.0,shade=(.77,.97,.861,.572))
            m.branch(CANES,rib,top,.008,.007,4)
        m.branch(BINDING,add(t,(.0,.014,-.053)),add(t,(.027,-.086,.097)),.013,.004,5)
    for k in range(3):
        z = 1.362+k*.049
        m.branch(RUSH,(-2.52,2.31-.071*k,z),(2.52,2.31-.071*k,z),.021,.018,6,caps=True)


def curtain(m):
    """A warm patch of woven grass against the dark doorway."""
    m.box(HEART,(.0,1.099,-1.007),(1.617,2.269,.031))
    for j in range(43):
        x = (j-21)*.037
        turn = .047*cos(4.341*j)
        m.branch(tint(CANES,.713+.096*cos(.43*j)),(x,.061,-.983),
                 (x+turn*.013,2.112,-.983),.019,.017,5)
    for j in range(27):
        y = .197+j*.071
        m.branch(tint(BINDING,.64+.116*sin(j*1.643)),(-.847,y,-.954),(.847,y,-.954),.009,.009,5)
    for side in [-1.,1.]:
        for j,hue in enumerate([RED,WAX,DENIM,RED]):
            x = (.716-.027*j)*side
            m.box(hue,(x,1.112,-.943),(.026,1.942,.023))
        for j in range(13):
            y = .194+j*.137
            x = side*.519
            m.face(tint(RUSH,.871),[(x-.06,y,-.936),(x,y-.064,-.936),
                                    (x+.06,y,-.936),(x,y+.064,-.936)])
            m.face(RED,[(x-.037,y,-.933),(x,y-.041,-.933),
                        (x+.037,y,-.933),(x,y+.041,-.933)])
        m.branch(BEAM,(.821*side,.0,-.962),(.821*side,2.079,-.962),.061,.044,9)
    # Dried herbs, two small flower garlands and a handful of sunlit
    # leaf tips make an edge that reads behind the three speaking heads.
    for j in range(29):
        t = j/28.
        x = 4.*t-2.
        d = abs(sin(t*tau*1.5))
        y = 2.147-.195*d+.043*sin(13.*t)
        p = (x,y,-.841)
        if j:m.branch(FIELD,prev,p,.021,.019,5)
        prev = p
        if j%4:
            q = add(p,(.066*cos(j*1.61),-.143-.116*sin(.86*j),.047))
            for side in (-1.,1.):
                edge = add(p,(side*.053,-.091,.061))
                m.face(FERN if side<0 else PALM,[p,edge,q],reverse=side>0)
        else:
            x,_,z = p
            m.branch(BINDING,p,(x,y-.203,z),.007,.007,4)
            for k in range(4):
                h = y-.036-k*.047
                m.profile(RED if k==2 else LIP,x,z,[(h-.039,.016),(h,.049),(h+.037,.021)],
                          count=8,flutes=.29)


def seat(m):
    # The woven top remains at y=.468, the existing seated pose height.
    for side in [-1.,1.]:
        x = side*.893
        for z in [-.184,.184]:
            m.profile(HEART,x,z,[(-.017,.061),(.077,.066),(.099,.039),
                                  (.231,.041),(.332,.069),(.416,.049)],10,caps=True)
        m.branch(BEAM,(x,.408,-.314),(x,.408,.297),.039,.038,7,caps=True)
        m.branch(BEAM,(-1.141,.393,side*.214),(1.141,.393,side*.214),.037,.041,9,caps=True)
    for j in range(13):
        z = (j-6)*.042
        m.branch(tint(RUSH,.817+.097*sin(2.341*j)),(-1.143,.443,z),(1.143,.443,z),
                 .024,.025,8,caps=True)
    for q in range(39):
        x = (q-19)*.056
        for side in (-1.,1.):
            low = x,.364,side*.226
            mid = x,.431,side*.274
            high = x,.461,side*.192
            hue = RUSH if q%3 else BINDING
            m.branch(hue,low,mid,.013,.012,5)
            m.branch(hue,mid,high,.012,.01,5)


def weatherhouse():
    m = Part()
    rng = Random(157)
    canopy(m,rng)
    seat(m)
    curtain(m)
    # A reed mat over the apron with a double woven border.
    m.box(tint(FIELD,.731),(.0,-.013,.347),(2.627,.028,1.371),bevel=.053)
    for side in (-1.,1.):
        for i,hue in enumerate([BINDING,WAX,RED]):
            m.box(tint(hue,.571),(.0,.002,.347+side*(.616-.027*i)),(2.519,.004,.021))
            m.box(tint(hue,.571),(side*(1.257-.027*i),.002,.347),(.021,.004,1.219))
        for i in range(24):
            z = .347-.561+i*.048
            m.branch(tint(RUSH,.71),(1.286*side,.0,z),(1.36*side,.0,z+.011*cos(i)),.006,.004,4)
    jar(m,(1.827,-.007,-.557),1.543,ENAMEL)
    jar(m,(1.627,-.007,-.291),.764,DENIM)
    return m


def flame():
    """Oil dish, shallow bronze base and a loop for carrying the lamp."""
    m = Part()
    m.profile(ENAMEL,.0,.0,[(-.049,.183),(-.011,.198),(.004,.144)],15,caps=True)
    m.profile(CUP,.0,.0,[(.0,.142),(.033,.149),(.043,.13),(.091,.065),
                         (.113,.033),(.403,.021),(.444,.061),(.503,.043),
                         (.526,.069),(.537,.061),(.586,.173),(.599,.177),
                         (.607,.149),(.547,.041)],17,caps=True)
    for base,r in [(.03,.151),(.099,.061),(.389,.041),(.577,.171)]:
        m.profile(LIP,.0,.0,[(base,r-.006),(base+.011,r),(base+.019,r-.003)],17)
    for i in range(25):
        a = tau*i/24.
        p = .137*sin(a),.134+.163*cos(a),.0
        p = add(p,(.0,.289,.0))
        if i:m.branch(CUP,prev,p,.011,.013,6)
        prev = p
    m.profile(FLAME,.0,.0,[(.574,.089),(.589,.113),(.592,.017)],15,caps=True)
    m.profile(HEART,.0,.0,[(.581,.009),(.636,.006)],6,caps=True)
    return m


def wick():
    m = Part()
    m.profile(FLAME,.0,.0,[(.196,.019),(.246,.033),(.305,.013),(.339,.001)],9,caps=True)
    m.profile(FLAME,.0,.017,[(.196,.008),(.241,.023),(.304,.001)],9,caps=True)
    return m


def shade():
    m = Part()
    contact(m,(.0,.0,.371),(3.276,2.17),.361,solid=.641,count=15)
    contact(m,(.0,.0,.0),(1.571,.716),.681,solid=.466)
    contact(m,(-1.682,.0,.723),(.419,.437),.818,solid=.447)
    contact(m,(1.776,.0,-.451),(.451,.571),.731,solid=.411)
    for s in (-1.,1.):
        for z in [-.184,.184]:
            contact(m,(s*.893,.0,z),(.134,.196),.817,solid=.387)
        p = (s*2.13,.0,1.342)
        contact(m,p,(.433,.461),.773,solid=.371)
        trunk(m,p,add(p,(.0,2.1,.0)),.237,.364)
    return m


def parts():
    return {'WeatherEaves':weatherhouse(),'WeatherShade':shade(),
            'RainLamp':flame(),'RainWick':wick()}
