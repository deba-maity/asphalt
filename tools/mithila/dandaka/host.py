"""The Janasthana infantry. Shared shoulder-height grips let a rank
throw its lances and keep fighting behind shields. Joint origins match
the gait in kosala/column.gd. +Z forward and +Y up.
"""
from math import cos, sin
from sculpt import V, O, X, Y, Z, TAU, Mesh, write

BRASS = "d6a059"
GOLD = "f0bf70"
IRON = "51484a"
OXIDE = "735042"
BLACK = "291e22"
ROBE = "953a24"
SKIN = "995336"
TARNISH = "8b613e"
STEEL = "c3b8ad"

PLATE = (1.,0.)
FABRIC = (2.,0.)
HIDE = (3.,0.)
HAIR = (4.,0.)
FLESH = (5.,0.)


def lathe(m, pivot, rings, color, sides, surface=PLATE):
    rows=[(*(pivot+Y*y),width,depth) for y,width,depth in rings]
    m.pipe(rows,color,steps=1,segments=sides,hint=Z,uv=surface)


def cloak(m, near):
    lathe(m,O,[(.687,.247,.194),(.86,.201,.157),(.916,.209,.152),(1.144,.153,.126)],
          ROBE,12 if near else 6,FABRIC)
    lathe(m,O,[(.94,.191,.136),(1.14,.17,.145),(1.319,.241,.147),
               (1.422,.238,.137),(1.499,.121,.084)],IRON,15 if near else 7)
    lathe(m,O,[(.875,.224,.163),(.927,.221,.166),(.987,.206,.151)],
          OXIDE,12 if near else 7,HIDE)
    lathe(m,O,[(1.391,.251,.158),(1.418,.272,.167),(1.523,.145,.126)],BRASS,14 if near else 7)
    if not near:
        return
    for y in (.693,.878,.978,1.427):
        width = .25 if y<.72 else .222 if y<.98 else .273
        depth = .194 if y<.72 else .169
        lathe(m,O,[(y,width,depth),(y+.012,width-.001,depth-.001)],BRASS,14)
    for i in range(11):
        phi = (i-5)*.299
        n = V(sin(phi),0.,cos(phi))
        m.pipe([(*(n*V(.223,1.,.171)+Y*.967),.013),
                (*(n*V(.239,1.,.189)+Y*.839),.016),
                (*(n*V(.25,1.,.202)+Y*(.693+.022*cos(phi*7))),.008)],TARNISH,
               steps=1,segments=5,hint=Z)
    for i in range(6):
        y = .99+i*.067
        radius = .201 if i<3 else .212 if i<4 else .237
        lathe(m,O,[(y,radius,.161),(y+.015,radius+.003,.164),
                   (y+.066,radius-.01,.152)],"5e4942" if i%2 else "89624e",13)
        for x in (-.082,.082):
            m.oval(V(x,y+.02,.151),V(.012,.013,.009),GOLD,3)
    m.oval(V(.0,.938,.167),V(.062,.063,.018),GOLD,6)
    m.oval(V(.0,.938,.178),V(.047,.04,.014),"7e1d1b",5)


def face(m, near):
    head=V(0.,1.614,.018)
    lathe(m,head,[(-.132,.049,.071),(-.092,.074,.091),(-.023,.09,.103),
                  (.083,.088,.104),(.119,.036,.077)],SKIN,11 if near else 6,FLESH)
    lathe(m,head,[(.013,.117,.137),(.038,.119,.141),(.103,.103,.109),
                  (.153,.06,.071),(.252,.004,.006)],BRASS,13 if near else 6)
    lathe(m,head,[(-.028,.118,.145),(.011,.123,.147)],IRON,12 if near else 6)
    for s in (-1,1):
        m.pipe([(s*.078,1.686,.027,.046),(s*.137,1.722,.0,.029),
                (s*.167,1.799,-.028,.002)],BRASS,steps=2 if near else 1,segments=7 if near else 4,hint=Z,uv=PLATE)
    if not near:
        return
    lathe(m,head,[(-.024,.122,.146),(-.011,.125,.15)],GOLD,13)
    lathe(m,head,[(.039,.117,.138),(.066,.116,.135),(.114,.102,.108)],ROBE,13,FABRIC)
    m.oval(head+V(.0,-.078,.061),V(.079,.065,.069),BLACK,8,uv=HAIR)
    m.oval(head+V(.0,-.054,.127),V(.044,.012,.008),"552525",5,uv=FLESH)
    m.oval(head+V(0.,-.031,.132),V(.021,.029,.023),SKIN,5,uv=FLESH)
    for s in (-1,1):
        m.pipe([(s*.106,1.647,.051,.034),(s*.092,1.588,.088,.029),
                (s*.066,1.527,.096,.012)],TARNISH,steps=2,segments=6,hint=X,uv=PLATE)
        m.oval(head+V(s*.037,-.014,.118),V(.035,.015,.016),BLACK,6,uv=HAIR)
        m.oval(head+V(s*.037,-.014,.131),V(.02,.006,.005),"f9c881",4)
        m.pipe([(s*.028,1.555,.127,.012),(s*.037,1.571,.149,.009),
                (s*.041,1.584,.149,.001)],"e7d6b4",steps=2,segments=6,hint=X)
        m.oval(head+V(.0,.052,.158),V(.021,.048,.024),GOLD,6)


def hands(m, near):
    for s in (-1,1):
        elbow = V(s*.326,1.167,.084)
        hand = V(-.383,1.228,.316) if s<0 else V(.273,1.199,.261)
        m.pipe([(s*.194,1.391,.0,.101),(*(elbow+Y*.088),.083),
                (*elbow,.068),(*(elbow*.36+hand*.64),.061),(*hand,.044)],
               SKIN,steps=2 if near else 1,segments=8 if near else 5,hint=X,uv=FLESH)
        lathe(m,V(s*.232,1.407,.016),[(-.079,.149,.159),(-.024,.156,.173),
              (.084,.079,.111),(.094,.031,.039)],TARNISH,9 if near else 5)
        if near:
            for i in (-.063,-.024):
                lathe(m,V(s*.232,1.407,.016),[(i,.155,.174),(i+.012,.154,.173)],BRASS,9)
            m.pipe([(*(hand*.29+elbow*.71),.069),(*(hand*.81+elbow*.19),.058)],
                   IRON,steps=1,segments=8,hint=Y,uv=PLATE)
            for i in (.32,.75):
                a=elbow+(hand-elbow)*i
                m.pipe([(*a,.069),(*(a+Z*.022),.069)],BRASS,steps=1,segments=9,hint=Y,uv=PLATE)
            for i in range(4):
                m.oval(hand+Y*(i-1.5)*.021,V(.054,.016,.046),SKIN,4,uv=FLESH)
        else:
            m.oval(hand,V(.052,.057,.052),SKIN,3,uv=FLESH)


def shield(m, near):
    cx=V(.292,1.203,.347)
    sides=16 if near else 8
    m.pipe([(*(cx-Z*.061),.344),(*cx,.356),(*(cx+Z*.066),.198),(*(cx+Z*.081),.004)],
           "512828",steps=1,segments=sides,uv=HIDE)
    rim=[(*(cx-Z*.03),.36),(*(cx+Z*.013),.362),(*(cx+Z*.027),.322)]
    m.pipe(rim,BRASS,steps=1,segments=sides,uv=PLATE)
    m.oval(cx+Z*.086,V(.081,.081,.047),GOLD,7 if near else 3,uv=PLATE)
    if not near:
        return
    for i in range(8):
        n=X*sin(i*TAU/8)+Y*cos(i*TAU/8)
        m.oval(cx+n*.276+Z*.048,V(.027,.027,.019),BRASS,4,uv=PLATE)
        m.pipe([(*(cx+n*.099+Z*.081),.012),(*(cx+n*.237+Z*.055),.006)],"b67f48",steps=1,segments=5,hint=Z,uv=PLATE)


def legs():
    thigh=Mesh("Thigh")
    shin=Mesh("Shin")
    lathe(thigh,O,[(-.461,.068,.073),(-.343,.091,.103),(-.179,.114,.138),
                   (-.081,.117,.139),(.034,.075,.102)],ROBE,8,FABRIC)
    lathe(shin,O,[(-.417,.043,.054),(-.281,.051,.07),(-.183,.074,.074),(.038,.067,.081)],SKIN,7,FLESH)
    lathe(shin,O,[(-.31,.054,.071),(-.149,.079,.081),(-.072,.078,.09)],OXIDE,7,HIDE)
    lathe(shin,O,[(-.087,.082,.092),(-.064,.081,.092)],BRASS,8)
    shin.oval(V(0.,-.412,.06),V(.064,.044,.131),BLACK,4,uv=HIDE)
    return [thigh,shin]


def lance():
    m=Mesh("Lance")
    lathe(m,O,[(-1.159,.016,.016),(-1.036,.023,.023),(1.111,.016,.016)],"744629",7,HIDE)
    for y in (-1.115,.996,1.064):
        lathe(m,O,[(y,.029,.029),(y+.038,.028,.028)],BRASS,7)
    lathe(m,O,[(1.106,.024,.023),(1.182,.091,.036),(1.528,.002,.002)],STEEL,5)
    return m


if __name__ == "__main__":
    parts=legs()+[lance()]
    for near in (True,False):
        m=Mesh("Captain" if near else "Rank")
        cloak(m,near)
        face(m,near)
        hands(m,near)
        shield(m,near)
        print(m.name,len(m.indices),"triangles")
        parts.append(m)
    write("dandaka-host",parts)
