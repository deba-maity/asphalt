"""Agastya's paired quivers, sword and gift arrow, built from scratch."""
import numpy as np
from math import pi, sin, cos
from sculpt import X, Y, Z, O, TAU, V, Mesh, write
from heirloom import METAL, STONE, BARK, WRAP, GOLD, BRASS, LEAF, WOOD, JASPER, LAPIS, AMBER

SILVER = "bdd0e0"
SILK = "962d27"


def ring(m, y, r, w, ink, hint=Z):
    m.pipe([(0, y-w/2, 0, r), (0, y+w/2, 0, r)], ink, 1, 22, hint=hint, uv=METAL)


def quiver():
    m = Mesh("Quiver")
    # The upper ring is open, so the arrows pass inside the leather.
    m.pipe([(0, 0, 0, .031), (0, .034, 0, .071), (0, .11, 0, .076),
            (0, .55, 0, .094), (0, .61, 0, .097), (0, .63, 0, .112),
            (0, .643, 0, .109), (0, .644, 0, .092)], "703620", 3, 26, hint=Z, uv=BARK)
    ring(m,.432,.089,.11,"173846")
    for y,r,w,ink in [(.044,.075,.044,BRASS),(.069,.079,.006,GOLD),(.093,.079,.005,LEAF),
                      (.184,.083,.034,BRASS),(.216,.083,.011,GOLD),(.251,.086,.033,LAPIS),
                      (.338,.089,.026,BRASS),(.357,.089,.007,LEAF),(.504,.096,.029,GOLD),
                      (.528,.097,.023,LEAF),(.567,.098,.042,BRASS),(.621,.116,.021,GOLD)]:
        ring(m,y,r,w,ink)
    for j in range(8):
        a = j * TAU/8
        side = sin(a)*X+cos(a)*Z
        ornament = side*.093+Y*.433
        for dx in (-1,1):
            points = []
            for f in np.linspace(0.,1.,11):
                u = a+.214*dx*sin(f*pi)
                points.append((sin(u)*.094,.379+f*.105,cos(u)*.094,.0032))
            m.pipe(points,GOLD,1,4,hint=side,uv=METAL)
        m.oval(ornament,V(.009,.014,.0065),JASPER,4,axis=side,uv=STONE)
        m.oval(side*.098+Y*.569,V(.007,.008,.008),GOLD,3,axis=side,uv=METAL)
        root = side*.059+Y*.41
        tip = side*.082+Y*(.819+.032*sin(1.71*j))
        m.pipe([(*root,.0047),(*tip,.005)],"dbbb72",1,6,hint=Z,uv=BARK)
        for f in range(3):
            wing = cos(f*TAU/3+a)*X+sin(f*TAU/3+a)*Z
            m.sheet([[tip+wing*.004-Y*.118,tip+wing*.009-Y*.113],
                     [tip+wing*.004-Y*.071,tip+wing*.021-Y*.056],
                     [tip+wing*.004-Y*.017,tip+wing*.022-Y*.021]],
                    ["c08031","437c7f","ebd9ab"][f],WRAP)
        m.pipe([(*(tip-Y*.011),.0058),(*tip,.0058)],GOLD,1,6,hint=X,uv=METAL)
    return m


def scabbard():
    m = Mesh("Sword")
    def p(t):
        return X*.149*t*t-Y*.899*t
    points = [(*p(t),.046-.012*t,.023-.008*t) for t in np.linspace(.0,1.,22)]
    m.pipe(points,"203e4c",1,18,hint=Z,uv=WRAP)
    for j in (0,.071,.119,.196,.256,.795,.887,.935,.978):
        m.pipe([(*p(t),.048-.012*t,.026-.008*t) for t in (j,j+.021)],GOLD,1,16,hint=Z,uv=METAL)
    for s in [-1,1]:
        m.pipe([(*(p(t)+(X*s)*(.045-.012*t)),.003) for t in np.linspace(.0,.98,21)],BRASS,
               1,5,hint=Z,uv=METAL)
        points = []
        for t in np.linspace(.299,.771,51):
            x = s*sin(19.*pi*t)*.018
            points.append((*(p(t)+X*x+Z*(.023-.008*t)),.0019))
        m.pipe(points,AMBER,1,5,hint=Z,uv=METAL)
    m.oval(p(1.),V(.033,.037,.02),BRASS,8,uv=METAL)
    m.pipe([(-.117,-.048,0,.016),(-.087,-.017,0,.017),(0,.006,0,.037),
            (.097,.022,0,.016),(.091,.062,0,.011)],GOLD,4,11,hint=Z,uv=METAL)
    m.pipe([(0,.013,0,.023),(0,.031,0,.018),(0,.166,0,.016),(0,.181,0,.024)],
           WOOD,3,12,hint=Z,uv=BARK)
    for i in range(10):
        ring(m,.033+.013*i,.021,.009,SILK if i%3 else GOLD)
    for c,r in [(V(0.,.191,.0),.043),(V(.002,.001,.037),.024)]:
        m.oval(c,V(r,.913*r,.877*r),GOLD,8,uv=METAL)
        m.oval(c+Z*r*.764,V(.66*r,.665*r,.48*r),LAPIS,7,uv=STONE)
    return m


def bolt():
    m = Mesh("Astra")
    m.pipe([(.0,.0,.0,.008),(.0,.709,.0,.008)],"cf8951",1,12,hint=Z,uv=BARK)
    for y in [.011,.049,.141,.162,.221,.597,.653,.689,.705]:
        ring(m,y,.011,.012,GOLD if y!=.141 else LEAF)
    for i in range(4):
        s = cos(i*TAU/4)*X+sin(i*TAU/4)*Z
        u = s*.009
        q = s*.041
        m.sheet([[u+Y*.017,q+Y*.022],[u+Y*.089,q*.82+Y*.075],[u+Y*.129,u+Y*.136]],
                LEAF if i%2 else GOLD,WRAP)
        m.sheet([[u+Y*.678,s*.037+Y*.661],[O+Y*.719,s*.031+Y*.722],
                 [O+Y*.809,O+Y*.814]],SILVER, METAL)
        m.pipe([(*(u+Y*.672),.0065),(*(u+Y*.728),.006),(.0,.81,.0,.0007)],GOLD,
               2,5,hint=s,uv=METAL)
    return m


if __name__=="__main__":
    write("dandaka-gifts",[quiver(),scabbard(),bolt()])
