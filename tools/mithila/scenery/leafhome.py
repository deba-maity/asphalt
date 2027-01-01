"""Interior of the leaf house on the Godavari. All parts use the origin
of kosala/shelter.py's wattle. No part crosses the open doorway, propped
window, moving lintel or the sheet carried up the eastern eave.
"""
from math import cos, sin, pi, tau

from ashram import CHALK, CLAY, CORD, DARK, WOOD, FIBRE, GOURD, jar, petal, reed_tray
from mesh import Part, tint
from palace import GOLD, BRONZE

SAL = ('58301e',3)
EARTH = ('a45e34',0)
LAC = ('9b311c',0)
TURMERIC = ('e2a335',0)
VIOLET = ('673741',6)
BORDER = ('cf9c47',0)
PEACOCK = ('1b5152',6)
CREAM = ('f8d49b',0)


def pillow(m,centre,yaw,side):
    """Two layers of woven cloth bound below a rolled reed headrest."""
    with m.place(centre,yaw):
        m.box(SAL,(0,.037,0),(.967,.057,.478),bevel=.073)
        for i,dye in enumerate((PEACOCK if side<0 else VIOLET,CREAM)):
            m.box(dye,(0,.082+i*.036,.0),(.946,.046,.463),bevel=.053)
        for j in range(2):
            y = .14+j*.034
            m.branch(CORD,(-.478,y,.211),(.478,y,.211),.027,sides=7,caps=True)
        m.branch(FIBRE,(-.47,.218,.0),(.47,.218,.0),.136,sides=15,caps=True)
        for s in [-1.,1.]:
            m.branch(BORDER,(s*.468,.218,.0),(s*.485,.218,.0),.108,sides=13,caps=True)
            m.branch(SAL,(s*.483,.218,.0),(s*.49,.218,.0),.044,sides=11,caps=True)
            for i in range(3):
                a = s*(.327+.031*i)
                m.branch(EARTH if i%2 else CREAM,(a,.218,.0),(a+s*.019,.218,.0),
                         .143,sides=15,caps=True)


def lamp(m,foot):
    with m.place(foot):
        m.profile(BRONZE,0,0,[(.0,.101),(.038,.113),(.049,.073),(.107,.046),
                  (.161,.041),(.207,.099),(.234,.126),(.247,.139)],13,caps=True)
        m.profile(GOLD,0,0,[(.239,.139),(.252,.147),(.258,.119)],13)
        m.profile(SAL,0,0,[(.253,.116),(.26,.114)],13,caps=True)
        m.branch(CORD,(.0,.257,.043),(.017,.267,.132),.012,.009,6,caps=True)
        m.profile(TURMERIC,.017,.132,[(.263,.007),(.293,.024),(.326,.014),(.389,.002)],9,caps=True)
        m.profile(CREAM,.018,.149,[(.267,.004),(.294,.012),(.323,.002)],7)


def side_table(m):
    # Stack of shallow bowls and a narrow shelf below the rolled window.
    with m.place((1.782,.023,1.453)):
        for x in [-.471,.471]:
            for z in [-.219,.219]:
                m.profile(SAL,x,z,[(-.012,.041),(.059,.051),(.148,.032),
                          (.519,.046),(.627,.033)],7,caps=True)
            m.branch(FIBRE,(x,.34,-.214),(x,.34,.219),.018,sides=6)
        m.box(SAL,(.0,.641,.0),(1.269,.073,.547),bevel=.044)
        m.box(CORD,(.0,.64,.0),(1.277,.017,.551),bevel=.041)
        for k in range(4):
            h = .679+.039*k
            m.profile(EARTH,-.288,.0,[(h,.074),(h+.03,.119),(h+.093,.171),
                      (h+.107,.177),(h+.104,.161),(h+.077,.129)],12)
            m.profile(CHALK,-.288,.0,[(h+.109,.176),(h+.119,.174)],12)
        jar(m,(.097,.677,-.113),.539,CLAY)
        lamp(m,(.39,.676,.044))


def backrest(m):
    # Incised back shelf with a lamp and two baskets of gathered herbs.
    with m.place((.0,.018,-1.549)):
        for x in [-.716,.716]:
            for z in [-.18,.18]:
                m.branch(SAL,(x,.0,z),(x,.42,z),.051,.045,7,caps=True)
            m.box(WOOD,(x,.274,.0),(.127,.256,.467),bevel=.021)
        m.box(DARK,(0,.435,0),(1.943,.107,.539),bevel=.023)
        m.box(LAC,(0,.432,.273),(1.871,.081,.023),bevel=.008)
        for i in range(-6,7):
            edge = (.137*i,.397,.289)
            for side in [-.68,.68]:
                petal(m,edge,side,.067,.013,CHALK)
        lamp(m,(.0,.489,.032))
        reed_tray(m,(-.61,.489,-.016))
        jar(m,(.494,.489,.033),.91,GOURD)
        jar(m,(.779,.489,-.073),.756,CLAY)
        m.branch(DARK,(-.812,1.954,-.111),(.812,1.954,-.111),.039,sides=8,caps=True)
        for x in [-.694,.694]:
            m.branch(WOOD,(x,1.954,-.11),(x,1.949,-.326),.023,sides=6)
            m.branch(WOOD,(x,1.931,-.119),(x,1.678,-.326),.027,.037,6)
            for k in range(3):
                m.branch(CORD,(x+.018*(k-1),1.954,-.111),(x+.018*(k-.2),1.954,-.111),.044,sides=7)
            a = x*.743
            m.branch(CORD,(a,1.954,-.111),(a,1.166,-.111),.006,sides=5)
            for i in range(11):
                y = 1.881-.066*i
                dye = CLAY if i%3 else TURMERIC
                m.profile(dye,a,-.111,[(y-.027,.021),(y,.037),(y+.031,.024)],7)
            m.profile(BRONZE,a,-.111,[(1.133,.061),(1.161,.043),(1.198,.021)],10,caps=True)


def rooms():
    m = Part()
    for s in [-1.,1.]:
        with m.place((1.623*s,.038,-1.141)):
            pillow(m,(.0,.0,.0),s*.047,s)
        # A long narrow band on each reed mat, below the window sill.
        for k in range(3):
            x = s*(1.171+.039*k)
            m.box(BORDER if k==1 else LAC,(x,.044,-.317),(.019,.009,1.851))
    backrest(m)
    side_table(m)
    for i in range(19):
        x = (i-9)*.078
        m.box(tint(EARTH,.94+.073*cos(7.3*i)),(x,.032,.263),(.069,.011,1.672))
    for s in [-1.,1.]:
        for j in range(3):
            m.box(CHALK if j%2 else LAC,(.0,.039,.263+s*(.687+.047*j)),(1.461,.005,.031))
    return m


def token():
    """Cloth on the rear peg. UVs index the original three woven memories
    selected at Atri. A third of the silk atlas is 2:3 when unfolded.
    """
    m = Part()
    def fold(u,v):
        reach = (u-.5)*.673
        gather = sin(u*17.27+.826*v)
        drape = .016*sin(pi*u)+.011*sin(3.61*u+1.4*v)
        drop = .975*v+.021*v*gather+.011*v*sin(31.*u)
        return reach*(1.-.031*v),1.992-drape*v-drop,-1.633+.036*v*gather+.019*v
    for i in range(31):
        for j in range(8):
            uv = [(i/31,j/8),(i/31,(j+1)/8),((i+1)/31,(j+1)/8),((i+1)/31,j/8)]
            m.face(CREAM,[fold(u,v) for u,v in uv],uv)
    return m


def garland():
    # A five-leaf chalk design under the projecting eaves. Keep the
    # entrance and eastern window free for the door-side weapons.
    m = Part()
    with m.place((-1.794,1.367,1.993)):
        m.branch(SAL,(-.513,.0,-.133),(.496,.0,-.133),.031,sides=8,caps=True)
        m.box(DARK,(.0,.0,.0),(.897,.682,.067),bevel=.073)
        m.box(EARTH,(.0,.0,.041),(.821,.622,.031),bevel=.069)
        m.box(LAC,(.0,.0,.059),(.786,.576,.021),bevel=.067)
        for y in [-.257,.257]:
            m.box(CHALK,(.0,y,.073),(.692,.016,.014),bevel=.008)
        for n in range(5):
            a = n*tau/5
            petal(m,(.0,.0,.074),a,.231,.054,CREAM)
            petal(m,(.0,.0,.076),a,.179,.029,TURMERIC)
        m.branch(BRONZE,(.0,.0,.074),(.0,.0,.094),.055,.041,10,caps=True)
        for side in [-1.,1.]:
            for y in [-.18,-.09,.0,.09,.18]:
                loc = (.311*side,y-.031,.076)
                petal(m,loc,.747*side,.071,.019,CHALK)
        for x in [-.319,.319]:
            m.branch(CORD,(x,.288,.024),(x, .658,-.037),.009,.013,6)
    return m


def parts():
    return {'ReedRoom':rooms(),'FiveLeaves':garland(),'WeddingThread':token()}
