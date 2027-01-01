"""Lanka's southern water offering and the later journey for coronation water.

All coordinates are local to the raised sea. The two lenses face opposite
directions. A line of storm-worn rocks remains to the west, with a bathing
ghat and its shaded pavilion up the coast to the east.
"""
from math import cos, sin, tau
from random import Random

from coast import palm
from fortress import AGATE, BASALT, PATINA, PLATE, RED, ROOF, SLATE, sconce
from mesh import Part, add, cross, tint, unit
from palace import BRONZE, FRIEZE, GOLD, SHADE, flower, urn
from rivers import stone, tuft
from suvela import chipped, slabs
from woodland import fern

SAND = ('c99a6a', 0)
SHELL = ('ffe2b6', 1)
RUST = ('dca67f', 1)
CLIFF = ('736355', 14)
SLAB = ('806857', 14)
ORE = ('954f39', 14)
KELP = ('5e6d33', 8)
FLAME = ('ffd47d', 7)


def ease(t):
    t=min(1.,max(.0,t))
    return t*t*(3.-2.*t)


def bank_height(x,z):
    # The player stands at Z=1.73. Keep the bowl within reach of the
    # wash at Z=.81, even when a walk ends at either edge of its tolerance.
    outer=ease((abs(x)-6.71)/4.13)
    hollow=ease((abs(x)-1.331)/2.153)*(.347+.231*sin(x*1.279)+.133*cos(x*2.119))
    tide=.909+.016*sin(.931*x)+outer*(.614*sin(.48*x)+.581*sin(.773*x))-hollow
    lip=ease((z-tide)/.482)
    back=ease((z-1.771)/5.213)
    grain=.036*sin(x*1.459+z*.614)+.039*cos(x*.681-z*1.741)+.014*sin(3.613*x+z*2.716)
    dunes=.416*sin(x*.652+z*.417)+.727*sin(z*.516-x*.237)+.177*sin(x*1.679-.851*z)
    swell=.599+outer*.771+outer*dunes+grain
    mass=-.502+.651*lip+.082*ease((z-1.33)/.713)+back*swell
    return mass-.811*ease(.67-z)-2.611*ease((abs(x)-25.)/12.)-2.1*ease((z-14.)/13.)


def beach():
    """One continuous triangulation doubles as the real footing surface."""
    m=Part()
    xs=sorted(set(side*x for side in (-1,1) for x in
                  ([i*.278 for i in range(31)]+[9.,9.61,10.236,11.,12.,13.,14.,15.113,16.8,18.4,20.7,23.8,27.4,32.,37.])))
    zs=[-5.,-3.,-1.613,-.774,-.383,-.09]+[.076+.107*i for i in range(7)]+[.817+.063*i for i in range(12)]
    zs += [1.616+.196*i for i in range(7)]
    zs += [3.+.291*j for j in range(21)]+[9.37,10.,11.,12.2,13.8,16.,19.,23.,27.,31.]
    def point(x,z):
        y=bank_height(x,z)
        a=(.02,bank_height(x+.01,z)-bank_height(x-.01,z),0)
        b=(0,bank_height(x,z+.01)-bank_height(x,z-.01),.02)
        light=.71+.264*ease((y+.16)/1.11)+.079*cos(x*1.181+z*.716)
        return (x,y,z),(x*.47,z*.41),unit(cross(b,a)),light
    before=None
    for z in zs:
        after=[point(x,z) for x in xs]
        if before:
            for j in range(len(xs)-1):
                m.face(SAND,*zip(before[j],after[j],after[j+1],before[j+1]))
        before=after
    return m


def foreshore():
    """A few low spots of colour just outside each walk into the sea."""
    m=Part()
    rng=Random(6931)
    for i in range(62):
        side=-1 if i%2 else 1
        x=side*rng.uniform(1.87,8.277)
        z=rng.uniform(1.428,4.293)
        r=rng.uniform(.021,.081)
        y=bank_height(x,z)-.009
        if i%5:
            chipped(m,rng,(x,y,z),r,.011+r*.317,r*.717,rng.choice((SHELL,RUST,CLIFF)))
        else:
            # A low, fluted shell with a ridged, fan-shaped rim.
            origin=x,y+.012,z
            with m.place(origin,i*2.318,r*1.436):
                for k in range(13):
                    def v(j):
                        a=(j-6.5)*.191
                        return sin(a),.123 if j%2 else .023,cos(a)
                    m.face(SHELL if k%2 else RUST,[(.0,.061,.0),v(k),v(k+1)],shade=(.581,1.,.928))
    for i in range(16):
        x=((-1)**i)*rng.uniform(2.81,7.721)
        z=rng.uniform(1.396,1.612)
        p=(x,bank_height(x,z),z)
        q=add(p,(.467,.0,.067))
        m.branch(KELP,p,q,.011,.007,4)
        for j in range(5):
            a=add(p,(j*.086,.0,j*.011))
            v=add(a,(.067,.034,.081*(-1)**j))
            m.face(KELP,[a,add(a,(.063,.018,.0)),v],reverse=bool(j%2))
    return m


def breaker():
    """One low row of rocks. Four instances follow the original groyne."""
    m=Part()
    rng=Random(386)
    for i in range(4):
        x=.716*sin(i*1.188)
        z=-2.173*i
        slabs(m,rng,(x,-.518,z),1.669,1.171+.476*sin(i*1.881),1.693,.726*i,SLAB if i%2 else CLIFF)
        for j in range(6):
            radius=rng.uniform(.279,.666)
            stone(m,rng,(x+(-1)**j*rng.uniform(1.179,1.846),rng.uniform(-.179,.286),z+.827*sin(j*2.811)),
                  (radius*.846,.671*radius,radius*1.332),7)
    return m


def dunes():
    m=Part()
    rng=Random(717)
    for i in range(14):
        x=(i-6.5)*.411
        z=.31*sin(i*2.138)
        stone(m,rng,(x,.231,z),(.81,.771+.531*cos(1.178*i),.947),6)
        for k in range(4):
            p=add((x,.386,z),(.192*k,.07*sin(k),.336*cos(k)))
            tuft(m,rng,p,rng.uniform(.416,.841),7)
        if i%3==1:
            fern(m,(x,.613,z),.941,2.514*i,True)
    return m


def skerry():
    """A projecting, wave-cut shelf and two shoulders of broken rock."""
    m=Part()
    rng=Random(9320)
    for row in range(3):
        for j in range(7):
            x=(j-3)*2.138
            z=(row-1)*1.883+.729*sin(2.681*j+row)
            rise=.82+.48*(2-row)+4.27*ease((6.-abs(x))/7.)*(1.-.43*row)+rng.uniform(.01,1.53)
            p=slabs(m,rng,(x,-.613,z),2.138,rise,2.174,rng.uniform(-.816,.729),
                    rng.choice((CLIFF,SLAB,ORE)))
            if j%2==0:
                tuft(m,rng,p,.818,8)
            if j%3==0 and row==1:
                palm(m,add(p,(.0,-.54,.0)),rng.uniform(.81,1.231),1.15*j,True)
    for i in range(12):
        x=(i-5.5)*1.481
        p=x,.026+cos(i*.812)*.076,3.26+sin(i*2.481)*.61
        stone(m,rng,p,(1.561,1.176+.638*cos(i*2.471),1.664),5)
    return m


def palms():
    m=Part()
    palm(m,(.0,-.917,.0),1.514,.337)
    palm(m,(-1.342,-.861,1.112),1.212,-2.416,True)
    rng=Random(142)
    with m.place((.0,-.917,.0),.337,1.514):
        apex=(.95,4.16,.305*sin(4.))
        for j in range(5):
            a=j*2.459
            p=add(apex,(.19*cos(a),-.174+.043*sin(a),.183*sin(a)))
            m.profile(('94802f',0),p[0],p[2],[(p[1]-.149,.039),(p[1]-.057,.133),(p[1]+.051,.124),(p[1]+.149,.043)],6)
        for j in range(11):
            a=j*2.411
            h=rng.uniform(.917,1.471)
            size=rng.uniform(1.263,2.114)
            with m.place(apex,a):
                def mid(t):
                    return .267*t*t,.468*sin(3.141*t)-h*t,size*t
                col=tint(KELP,rng.uniform(1.014,1.496))
                for k in range(8):
                    t=k/8
                    root=mid(t)
                    point=mid(t+.129)
                    for side in (-1,1):
                        tip=add(point,((.176-.104*t)*side,-.261+rng.uniform(-.044,.073),.161))
                        central=add(root,((.171-.136*t)*side,-.094,.133))
                        for reverse in (True,False):
                            m.face(col,[root,point,tip,central],shade=(.574,.771,1.131,1.),reverse=reverse)
    for j in range(5):
        a=tau*j/5
        tuft(m,rng,(.516*cos(a),-.193,.49*sin(a)),1.016,7)
    return m


def steps():
    """A double flight of steps flanked by lamps and an inlaid landing."""
    m=Part()
    m.box(BASALT,(0,.461,0),(8.16,3.611,5.11),bevel=.251)
    m.box(FRIEZE,(0,2.114,0),(8.262,.267,5.21),repeat=16)
    m.box(SLATE,(0,2.269,0),(8.517,.126,5.413))
    for j in range(13):
        h=2.329-.198*j
        z=2.886+j*.298
        for side in (-1,1):
            x=side*1.08
            m.box(AGATE,(x,(h-.933)*.5,z),(2.147,h+.933,.326),bevel=.034)
            m.box(BASALT,(side*2.584,(h-.624)*.5,z),(.673,h+1.741,.331))
            m.box(PLATE,(side*2.584,h+.541,z),(.711,.094,.341))
    for s in (-1,1):
        for j in range(3):
            x=2.584*s
            z=3.143+j*1.631
            y=2.411-j*1.113
            m.box(SLATE,(x,y-.701,z),(.93,2.831,.921),bevel=.109)
            m.profile(AGATE,x,z,[(y+.614,.49),(y+.777,.361),(y+.984,.261),(y+1.25,.23)],8)
            m.profile(PLATE,x,z,[(y+.704,.429),(y+.813,.418)],8)
            sconce(m,x,y+1.321,z,.654)
        for j in range(3):
            z=-1.818+1.831*j
            x=s*3.667
            m.box(SLATE,(x,2.719,z),(.361,.969,.381),bevel=.056)
            urn(m,x,3.174,z,.576,True)
        for h in (2.532,2.916):
            m.box(PATINA,(s*3.667,h,0),(.181,.114,3.816))
    return m


def canopy():
    """Stone rest house with an open central bay facing the water."""
    m=Part()
    m.box(AGATE,(0,.061,0),(5.611,.169,4.117),bevel=.161)
    for x in (-2.316,2.316):
        for z in (-1.523,1.523):
            m.box(BASALT,(x,.356,z),(.69,.544,.671),bevel=.119)
            m.profile(AGATE,x,z,[(.424,.399),(.731,.342),(.997,.197),(3.311,.161),(3.597,.349)],10)
            for y,r in [(.634,.381),(.871,.309),(3.111,.211),(3.441,.331)]:
                m.profile(BRONZE,x,z,[(y-.04,r),(y+.04,r)],10)
            m.box(SLATE,(x,3.711,z),(.793,.336,.791),bevel=.118)
            for s in (-1,1):
                a=(x+s*.873,3.721,z)
                m.branch(PLATE,(x,3.027,z),a,.102,.159,6)
    m.box(SHADE,(0,3.921,0),(6.214,.234,4.547))
    m.box(FRIEZE,(0,4.126,0),(6.227,.237,4.638),repeat=18)
    m.box(ROOF,(0,4.321,0),(6.614,.241,4.983))
    m.box(BRONZE,(0,4.454,0),(6.714,.094,5.173))
    corners=[(s*3.411,4.518,t*2.629) for s,t in ((-1,1),(1,1),(1,-1),(-1,-1))]
    crest=[(s*1.437,5.731,t*1.329) for s,t in ((-1,1),(1,1),(1,-1),(-1,-1))]
    for i,a in enumerate(corners):
        j=(i+1)%4
        b=corners[j]
        m.face(ROOF,[a,b,crest[j],crest[i]])
        m.branch(BRONZE,a,b,.061,.063,6)
        m.branch(PLATE,a,crest[i],.073,.06,6)
        urn(m,a[0],4.497,a[2],.726,True)
    m.box(AGATE,(0,5.811,0),(2.951,.247,2.769))
    m.profile(PATINA,0,0,[(5.934,1.392),(6.239,1.411),(6.641,1.293),
                           (6.997,.988),(7.274,.412),(7.441,.239)],24,flutes=.081)
    urn(m,0,7.311,0,1.167)
    for s in (-1,1):
        flower(m,(s*1.971,4.061,2.433),.28,9)
        for j in range(3):
            x,z=s*1.288,1.399
            m.branch(GOLD,(x,3.88,z),(x+.198*cos(tau*j/3),2.733,z+.198*sin(tau*j/3)),.016,.015,5)
        sconce(m,s*1.288,2.747,1.399,.493)
    return m


def lamp():
    m=Part()
    m.box(BASALT,(0,.394,0),(1.692,2.477,1.637),bevel=.211)
    m.box(FRIEZE,(0,1.556,0),(1.721,.286,1.689),repeat=4)
    m.box(SLATE,(0,1.784,0),(1.833,.156,1.781))
    m.profile(RED,0,0,[(1.851,.714),(2.216,.564),(2.926,.416),(3.641,.316),(3.727,.596)],12)
    for y,r in ((2.169,.611),(2.281,.629),(3.597,.377)):
        m.profile(BRONZE,0,0,[(y,r),(y+.074,r)],12)
    m.profile(PLATE,0,0,[(3.711,.477),(3.788,.752),(3.931,.844),(3.981,.734)],12,caps=True)
    m.profile(GOLD,0,0,[(3.812,.787),(3.901,.863)],12)
    for i in range(10):
        a=tau*i/10
        m.profile(BRONZE,.837*sin(a),.837*cos(a),[(3.851,.061),(4.133,.051),(4.255,.014)],5)
    return m


def torch():
    m=Part()
    for j in range(7):
        a=tau*j/7
        reach=1. if j==0 else .329+.417*sin(a)**2
        base=(.319*sin(a),1.139,.319*cos(a))
        mid=(.241*sin(a),1.316+.17*reach,.214*cos(a))
        tip=(.34*sin(a),1.387+.684*reach,.217*cos(a))
        m.branch(FLAME,base,mid,.232,.17,6)
        m.branch(FLAME,mid,tip,.171,.013,6)
    return m


def parts():
    return {"TideBank":beach(),"TideShells":foreshore(),"TideBreak":breaker(),
            "TideDunes":dunes(),"TideSkerry":skerry(),"TidePalms":palms(),
            "TideFlight":steps(),"TideHouse":canopy(),"TideLamp":lamp(),"TideFire":torch()}
