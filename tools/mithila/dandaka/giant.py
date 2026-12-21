"""Viradha's layered hide, broken horn rings and combed mane.

Meshes are fitted to the portrait, collar bones and spine independently
so his upper body can turn to catch and carry both brothers.
"""
from math import pi, sin, cos
from random import Random

import numpy as np

from sculpt import V, X, Y, Z, O, TAU, Mesh, rgb, frame, unit, write


rng = Random(6642)
IVORY, FUR, HIDE, METAL, HAIR = [(i+.0,.0) for i in range(1,6)]
LAC = "713421"
OXIDE = "392820"
BRONZE = "c68743"
COPPER = "854526"
GOLD = "edbf72"
BLACK = "251a1b"
BONE = "ddc099"
FANG = "f5dfb7"


def curl(m, points, ink, finish, thickness, segments=7, smoothing=3):
    rows=[(*p,thickness[i] if isinstance(thickness,list) else thickness) for i,p in enumerate(points)]
    m.pipe(rows,ink,steps=smoothing,segments=segments,
           hint=frame(points[-1]-points[0])[0],uv=finish)


def rope(m, base, radii, span, ink, finish, thickness, step=30):
    points=[base+V(radii[0]*sin(t),-radii[1]*cos(t),radii[2]*cos(t)) for t in np.linspace(*span,step)]
    curl(m,points,ink,finish,thickness,segments=6,smoothing=1)


def tuft(m, p, q, tip, width, ink, surface):
    u=np.array([-.99,.0,.99])[None,:,None]
    t=np.array([.0,.46,.8,1.])[:,None,None]
    wide=np.array([.61,1.,.73,.04])[:,None,None]
    side=unit(np.cross(tip-p,Z if abs(unit(tip-p)@Z)<.89 else X))
    bulge=unit(np.cross(side,tip-p))
    path=(1.-t)**2*p+2*t*(1.-t)*q+t*t*tip
    m.sheet(path+u*side*wide*width+bulge*(1.-np.abs(u))*(.004+.17*width),rgb(ink)*(.77+.29*t),surface)


def mane():
    crown=Mesh("Mane")
    # Bell-shaped top knot and strips flowing over the back of the head.
    crown.oval(V(0.,.146,-.04),V(.117,.103,.137),BLACK,12,uv=HAIR)
    crown.oval(V(0.,.217,-.081),V(.098,.082,.096),BLACK,11,uv=HAIR)
    for i in range(26):
        phi=i*TAU/26
        radial=V(sin(phi),0.,cos(phi))
        low=V(0.,.201,-.055)+radial*.061
        peak=V(0.,.295,-.092)+radial*.036
        mid=V(0.,.256,-.086)+radial*.092
        curl(crown,[low,mid,peak],rng.choice(["352524","4a3122",BLACK]),HAIR,
             [.007,.015,.011],segments=5)
    rope(crown,V(0.,.199,-.062),(.088,.016,.087),(0.,TAU),LAC,HIDE,.019)
    rope(crown,V(0.,.201,-.062),(.092,.016,.092),(0.,TAU),BRONZE,METAL,.007)
    for i in range(33):
        phi=1.113+i*(TAU-2.226)/32
        radial=V(sin(phi),0.,cos(phi))
        drift=V(sin(phi),0.,cos(phi)-.571)
        start=V(0.,.221,-.033)+radial*.072
        ear=V(0.,.119,-.016)+radial*.129
        cheek=V(.0,.037,-.024)+drift*.142
        point=V(.0,rng.uniform(-.151,-.064),-.037)+drift*.211
        curl(crown,[start,ear,cheek,point],rng.choice([BLACK,"322021","432921"]),HAIR,
             [.007,.019,.021,.002],segments=5)
        for j in range(3):
            offset=radial*rng.uniform(.002,.031)
            tuft(crown,ear+offset,cheek+offset,point+offset-Y*rng.uniform(.02,.084),
                 .018,rng.choice(["40302a",BLACK]),HAIR)
    # The brow is open over the eyes, mouth and bridge of the nose.
    rope(crown,V(0.,.16,-.006),(.123,.024,.126),(-pi,pi),OXIDE,HIDE,.023)
    for j in (-1,1):
        rope(crown,V(0.,.16+j*.016,-.006),(.132,.024,.136),(-pi,pi),
             BRONZE if j<0 else GOLD,METAL,.006)
    for i in range(-7,8):
        phi=.151*i
        knot=V(.142*sin(phi),.157-.023*cos(phi),.14*cos(phi)-.008)
        crown.oval(knot,V(.011,.015,.008),COPPER if i%3 else GOLD,5,uv=METAL)
    for s in (-1,1):
        def horn(t):
            arc=pi*.78*t
            return V(s*(.115+.117*sin(arc)),.131+.191*t*t,-.015-.113*t)
        def r(t):
            return .048*(1.-t)**.94+.001
        heights=np.linspace(.0,1.,27)
        curl(crown,[horn(t) for t in heights],lambda t:rgb("d9ba88")*(1.-.39*t*t),
             IVORY,[r(t) for t in heights],segments=13,smoothing=1)
        for start,end in [(.034,.082),(.116,.139),(.231,.253),(.261,.284),(.412,.431)]:
            mid=(start+end)*.5
            curl(crown,[horn(start),horn(mid),horn(end)],BRONZE if start<.24 else OXIDE,METAL,
                 [r(start)+.002,r(mid)+.004,r(end)+.002],segments=11)
        # Tusks follow the jaw contour. Keep the speaking lips exposed.
        row=[V(.041*s,.008,.071),V(.056*s,.014,.102),V(.063*s,.036,.121),V(.061*s,.062,.122)]
        curl(crown,row,FANG,IVORY,[.011,.012,.007,.0006],segments=9)
        curl(crown,[V(.095*s,.036,.022),V(.103*s,.057,.018),V(.133*s,.113,-.016)],
             "84462e",HIDE,[.017,.022,.002],segments=9)
        circle=[V(.108*s,.009+.032*sin(a),.04+.023*cos(a)) for a in np.linspace(0.,TAU,15)]
        curl(crown,circle,BRONZE,METAL,.006,smoothing=1)
        crown.oval(V(.108*s,-.021,.04),V(.008,.014,.009),GOLD,6,uv=METAL)
    return crown


def mantle():
    hide=Mesh("Hide")
    # Angle the edge across the body, exposing one arm and shoulder.
    rows,cols=15,30
    def contour(t,u):
        a=t*TAU
        bottom=1.047+.036*sin(a*3.)+.032*cos(a*8.3)
        top=1.374+.194*sin(a-.36)+.064*sin(2.*a+.23)
        y=bottom*(1.-u)+top*u
        x=.209+.066*u+.011*cos(a*7.12)
        z=.167+.026*sin(u*pi)+.012*cos(a*9.)
        return V(sin(a)*x,y,cos(a)*z)
    points=np.array([[contour(j/cols,i/rows) for j in range(cols)] for i in range(rows+1)])
    hide.sheet(points,"9c5b2e",FUR,wrap=True)
    for edge in (.01,.974):
        curl(hide,[contour(t,edge) for t in np.linspace(.0,1.,42)],"44261d",HIDE,.012,smoothing=1)
    for group in range(6):
        for j in range(37):
            t=(j+.353*(group%2))/37
            u=.14+group*.168+rng.uniform(-.027,.023)
            p=contour(t,u)
            n=unit(p*V(1.,0.,1.))
            q=contour(t,u-.174)+n*.026
            tip=contour(t,u-rng.uniform(.226,.343))+n*rng.uniform(.0,.029)
            tuft(hide,p,q,tip,.033,rng.choice(["bf7634","814025","a95728","b5753d"]),FUR)
    # The collar rides above the skin and the pelt.
    rope(hide,V(0.,1.493,.008),(.202,.197,.211),(-pi,pi),BLACK,HIDE,.012)
    for i in range(-8,9):
        phi=i*.179
        p=V(.207*sin(phi),1.493-.197*cos(phi),.215*cos(phi)+.008)
        n=V(sin(phi),0.,cos(phi))
        q=p+n*.029-Y*.062
        tip=p+n*.041-Y*(.096+.044*cos(i*.78))
        curl(hide,[p,q,tip],BONE,IVORY,[.015,.008,.001],segments=7)
        hide.oval(p,V(.017,.017,.018),BRONZE if i%3 else COPPER,5,uv=METAL)
    return hide


def shoulder():
    part=Mesh("Pelt")
    base=V(.234,1.449,.0)
    part.oval(base,V(.122,.119,.163),"91592d",12,uv=FUR)
    for i in range(18):
        n=V(sin(i*TAU/18),0.,cos(i*TAU/18))
        for j in range(4):
            p=base+n*(.041+.028*j)+Y*(.115-.022*j)
            q=p+n*.088-Y*.033
            tip=p+n*.083-Y*rng.uniform(.115,.191)
            tuft(part,p,q,tip,.03,rng.choice(["c97735","905531","9f5524"]),FUR)
    return part


def belt():
    buckle=Mesh("Girdle")
    base=V(.0,1.022,.0)
    buckle.pipe([(0.,.973,.0,.231,.188),(.0,1.061,.0,.213,.175)],OXIDE,steps=1,hint=Z,segments=20,uv=HIDE)
    for j in (-1,1):
        rope(buckle,base+Y*.041*j,(.23-j*.012,.006,.19-.009*j),(-pi,pi),BRONZE,METAL,.009)
    for i in range(-6,7):
        a=.24*i
        n=V(sin(a),-.041,cos(a))
        start=base+n*V(.229,.2,.189)
        buckle.oval(start,V(.023,.032,.015),BRONZE,6,n,uv=METAL)
        curl(buckle,[start,start+n*.026-Y*.093,start+n*.046-Y*(.163+.067*cos(a))],
             COPPER,HIDE,[.016,.024,.009],segments=6)
    return buckle


if __name__=="__main__":
    write("dandaka-viradha",[mane(),mantle(),shoulder(),belt()])
