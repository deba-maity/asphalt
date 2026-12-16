"""Reusable architectural and river modules for the four walks through Mithila."""
from pathlib import Path
import math
import random
import sys
import json
from collections import defaultdict
import numpy as np
import cv2
from PIL import Image
HERE=Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import author_courtyard as art
import bake_ground_light as lighting
import terraces

TAU=math.tau
rng=random.Random(67073)
ART=art.ART
s=art.Set()
art.SURFACES.update({
    "bluecloth":("jade-brocade.webp","8fcafd"),
    "suncloth":("saffron-silk.webp","ffcc75"),
    "lotuscloth":("pomegranate.webp","ff9fa9"),
    "greencloth":("jade-brocade.webp","aeffba"),
    "bluewood":("mango-bark.webp","548888"),
    "canvas":("saffron-silk.webp","fff0cc"),
    "indigo":(None,"314b62"), "aqua":(None,"368a87"), "wood":(None,"693d29"),
    "woodlight":("mango-bark.webp","c7864b"), "rose":(None,"dc4f57"),
    "wicker":("lotus-frieze.webp","a47448"), "shade":(None,"352320"),
    "brass":(None,"d59949"), "lemon":(None,"edae27"), "copper":(None,"a5542d"),
    "fresh":(None,"6a8729"),"lake":(None,"227e73"),"fire":(None,"fff4ba")
})
def module(name):
    s.place()
    s.zone=name

def string_flowers(a,b,count=20,sag=.5,size=.065):
    a,b=np.array(a),np.array(b)
    last=a
    for i in range(1,count+1):
        t=i/count
        at=a*(1-t)+b*t-np.array([0,sag*4*t*(1-t),0])
        color="lemon" if (i//3)%2 else "rose"
        if i%6==0: color="creamflower"
        s.limb(color,last,at,size*(.8 if i%2 else 1.04),size,6)
        if i%6==0:
            s.limb("fresh",at,at+[.018,-.18,.03],.05,.002,5)
        last=at

def lattice(x,y,z,w,h):
    art.screen(s,x,y,z-.028,w,h,"wood",True)

def shade_cloth(fabric):
    # A continuous sloped awning and a scalloped border with a gold selvage.
    # Use the whole textile across the canopy to avoid repeats at the seams.
    for i in range(12):
        def line(t,level):
            x=(t-.5)*3.13
            fall=.096*math.sin(t*math.pi)**2+.032*math.sin(t*math.pi*6)**2
            if level==0:return (x,3.223,3.417)
            if level==1:return (x,3.052-fall*.68,3.864)
            if level==2:return (x,2.973-fall*.36,4.241)
            y=2.869-fall*.36-.065*math.sin(t*math.pi*6)**2
            return (x,y-(level-3)*.035,4.226)
        for j in range(4):
            a,b=i/12,(i+1)/12
            pts=[line(a,j+1),line(b,j+1),line(b,j),line(a,j)]
            uv=[(a*2,(j+1)*.27),(b*2,(j+1)*.27),(b*2,j*.27),(a*2,j*.27)]
            key="gold" if j==3 else fabric
            s.face(key,pts,uv)
            s.face(key,pts[::-1],uv[::-1],shade=.68)
    for k in [-1.,1.]:
        s.limb('woodlight',(k*1.31,2.65,3.384),(k*1.31,2.943,4.215),.026,.026,5)
        s.lathe('brass',k*1.31,4.199,[(2.701,.013),(2.76,.058),(2.817,.034),(2.96,.011)],6)


def villa(fabric,upper=False):
    s.box("stone",(0,1.78,0),(6.8,3.56,6.8),(3,2))
    for y,h,w,mat in [(.16,.32,7.04,"terracotta"),(.37,.1,7.14,"ivory"),(.68,.48,6.96,"relief"),
                       (3.27,.31,6.95,"carving"),(3.55,.15,7.36,"ivory"),(3.71,.18,7.64,"terracotta")]:
        s.box(mat,(0,y,0),(w,h,w),(4,1))
    for side in range(4):
        s.place(angle=side*TAU/4)
        for x in (-2.16,2.16):
            lattice(x,1.98,3.46,1.07,1.55)
        s.box("wood",(0,1.29,3.45),(1.86,2.58,.2))
        for i in [-1,1]:
            s.box("bluewood",(i*.40,1.26,3.57),(.75,2.36,.10))
            s.box("brass",(i*.54,1.32,3.64),(.05,2.06,.04))
            s.box("carving",(i*.99,1.32,3.54),(.18,2.64,.26))
        s.box("carving",(0,2.74,3.59),(2.47,.25,.41))
        string_flowers((-1.2,2.91,3.84),(1.20,2.91,3.84),18,.33)
        shade_cloth(fabric)
        if upper:
            s.box("stone",(0,5.20,2.42),(5.1,2.78,.32),(3,2))
            for xx in (-1.62,0,1.62):
                lattice(xx,5.22,2.61,.93,1.41)
            s.box("carving",(0,4.06,3.42),(6.95,.44,.15),(3,1))
        else:
            s.box("carving",(0,4.,3.27),(6.7,.43,.26),(3,1))
            for xx in (-3.24,0,3.24):
                s.lathe("ivory",xx,3.27,[(3.83,.16),(4.42,.18),(4.68,.005)],8)
    s.place()
    if upper:
        s.box("carving",(0,6.55,0),(5.85,.46,5.85),(4,1))
        s.box("terracotta",(0,6.83,0),(6.18,.15,6.18))
        s.lathe("stone",0,0,[(6.91,2.29),(7.14,2.6),(7.52,2.3),(8.2,1.6),(8.63,.24)],20,4)
        s.lathe("gold",0,0,[(8.6,.18),(8.84,.27),(9.51,.001)],10)

def stall(mat,goods):
    for a in (-1,1):
        for b in (-1,1):
            s.lathe("woodlight",a*1.83,b*1.04,[(0,.07),(2.64,.055),(2.72,.12),(2.89,.01)],8)
    s.box("woodlight",(0,.4,0),(3.84,.73,2.1),(4,1))
    s.box("brass",(0,.79,0),(3.98,.09,2.14))
    s.box(mat,(0,.48,1.07),(3.25,.67,.045),(3,1))
    s.box("gold",(0,.19,1.12),(3.25,.04,.023))
    for i in range(12):
        x0=-2.15+4.3*i/12;x1=x0+4.3/12
        cloth=mat if i%2==0 else "canvas"
        for side in (-1,1):
            def pt(x,t): return (x,3.01-.57*t-.16*math.sin(t*math.pi),side*1.44*t)
            for t in (0,.5):
                p=[pt(x0,t+.5),pt(x1,t+.5),pt(x1,t),pt(x0,t)]
                s.face(cloth,p);s.face(cloth,p[::-1],shade=.65)
            s.face(cloth,[pt(x1,1),pt(x0,1),((x0+x1)*.5,2.15,1.44*side)])
        if goods=="cotton":
            x=(x0+x1)*.47
            fabric=["suncloth","bluecloth","greencloth","lotuscloth"][i%4]
            # Finish both exposed ends of the bolts and leave a small inset core.
            s.limb(fabric,(x,.983,-.59),(x,.983,.85),.15,.15,10)
            for sign,z in ((-1.,-.568),(1.,.827)):
                def edge(distance):return (x,.983,z+sign*distance)
                s.limb("gold",edge(-.016),edge(.024),.153,.153,10)
                s.limb(fabric,edge(.024),edge(.032),.153,.039,10)
                s.limb("shade",edge(.031),edge(.033),.041,.001,10)
    if goods=="pots":
        for i in range(9):
            v=rng.uniform(.23,.55)
            s.lathe("copper",-1.40+(i%3)*1.40,(i//3-1)*.6,[(.83,.2),(.93,.26),(.99+v*.5,.22),(1+v,.13),(1.06+v,.18),(1.06+v,.139),(1.02+v,.11)],10)
    if goods=="fruit":
        for j in range(4):
            x=(j-1.5)*.94
            s.lathe("wicker",x,.32,[(.84,.28),(1.06,.43),(1.12,.41)],12)
            for i in range(13):
                a=TAU*i/9; r=.28 if i<9 else .11; h=1.09 if i<9 else 1.22
                s.lathe(["lemon","fresh","rose","creamflower"][j],x+r*math.cos(a),.32+r*math.sin(a),[(h-.11,.02),(h,.11),(h+.09,.055),(h+.1,.01)],6)
    string_flowers((-1.82,2.47,1.26),(1.82,2.47,1.26),24,.41,.055)

def ferry():
    for k in range(9):
        x=(k-4)*.33
        s.box("woodlight",(x,-.085,0),(.317,.16,4.06-.12*abs(k-4)),(.52,4))
    for k in (-1,1):
        s.box("wood",(0,-.21,1.33*k),(3.14,.18,.2))
        s.box("wood",(1.51*k,.11,0),(.09,.39,3.36))
        for z in (-1.53,1.53):
            s.lathe("darkgold",k*1.40,z,[(-.13,.096),(.58,.092),(.61,.12),(.66,.01)],10)
        for j in range(3):
            s.lathe("wicker",k*1.40,-1.53,[(.31+j*.056,.095),(.34+j*.056,.109),(.37+j*.056,.097)],10)
    s.box("carving",(0,-.003,0),(1.06,.02,3.3),(1,3))
    s.place()

def flare():
    s.lathe("fire",0,0,[(.0,.008),(.08,.065),(.15,.042),(.28,.001)],8)
    s.lathe("gold",0,0,[(-.085,.054),(0,.137),(.03,.137),(.024,.005)],12)

def reed():
    # Bamboo bore, dark finger holes and paired rings. Centred on the hand socket.
    s.lathe("brass",0,0,[(-.257,.018),(-.244,.019),(.23,.015),(.257,.015),(.257,.011)],16)
    s.lathe("shade",0,0,[(.246,.001),(.246,.011),(.257,.011)],16)
    for y in (-.25,-.211,-.036,.2,.243):
        r=.0181-.0075*y
        s.lathe("rose",0,0,[(y-.005,r),(y+.005,r)],16)
        s.lathe("gold",0,0,[(y-.008,r+.0001),(y-.005,r+.0001)],16)
    for y in (-.178,-.103,-.073,-.01,.03,.077,.119,.154):
        r=.017-.0075*y
        s.limb("shade",(0,y,r-.003),(0,y,r+.00045),.005,.005,8)

def drum():
    # The drum's body is centred on the origin. A rig socket carries it while walking.
    s.lathe("woodlight",0,0,[(-.26,.15),(-.15,.193),(.02,.2),(.19,.188),(.26,.15)],16)
    for side in (-1,1):
        s.lathe("ivory",0,0,[(side*.25,.152),(side*.261,.152),(side*.262,.001)],16)
        s.lathe("gold",0,0,[(side*.224,.178),(side*.25,.158)],16)
    for j in range(12):
        a=j*TAU/12
        s.limb("creamflower",(.166*math.sin(a),-.244,.166*math.cos(a)),(.21*math.sin(a+.22),0,.21*math.cos(a+.22)),.007,.007,5)
        s.limb("creamflower",(.166*math.sin(a),.244,.166*math.cos(a)),(.21*math.sin(a+.22),0,.21*math.cos(a+.22)),.007,.007,5)

def crown(scale):
    # Three layers of broad, inclined sprays under the sunlit canopy.
    shade_rng=random.Random(4781)
    art.tree(s,0,0,scale)
    for j in range(36):
        angle=TAU*j*.618034
        c,sn=math.cos(angle),math.sin(angle)
        radius=scale*(.58+1.39*shade_rng.random())
        height=scale*(3.39-.72*radius/scale+.52*shade_rng.random())
        side=scale*np.array([-sn,0,c])*shade_rng.uniform(.63,1.14)
        start=np.array([radius*c,height,radius*sn])
        mid=start+np.array([.47*c,-.39,.47*sn])*scale
        end=start+np.array([.80*c,-.86,.80*sn])*scale
        dye=shade_rng.uniform(.58,.89)
        for a,b,low,top,v in [(start,mid,.6,1.,1.),(mid,end,1.,.74,.5)]:
            s.face('leaves',[a-side*low,a+side*low,b+side*top,b-side*top],[(0,v),(1,v),(1,v-.5),(0,v-.5)],dye)

def fountain():
    s.lathe("carving",0,0,[(-.18,1.68),(.12,1.67),(.18,1.54),(.43,1.62),(.47,1.56),(.47,1.38),(.11,1.32),(.11,0)],40,10)
    s.lathe("gold",0,0,[(.43,1.64),(.47,1.65),(.51,1.52),(.45,1.41)],40,10)
    s.lathe("stone",0,0,[(.1,.6),(.39,.48),(.47,.29),(1.12,.19),(1.25,.63),(1.36,.75),(1.44,.75),(1.48,.16),(1.82,.12)],28,7)
    s.lathe("gold",0,0,[(1.31,.72),(1.35,.78),(1.46,.78),(1.47,.71)],28,7)
    s.lathe("brass",0,0,[(1.78,.14),(1.94,.24),(2.15,.07),(2.35,.001)],21,7)

def water_arc():
    s.lathe('water',0,0,[(.315,1.40),(.319,0.)],40,10)
    for i in range(7):
        a=i*TAU/7
        for j in range(10):
            def edge(t):
                r=.19+1.03*t
                return (math.sin(a)*r,1.98+.47*t-2.13*t*t,math.cos(a)*r)
            s.limb("water",edge(j*.1),edge((j+1)*.1),.028-.001*j,.027-.001*j,5)

def wheel():
    # A timber water wheel centered on the transverse axle.
    for j in range(14):
        a=TAU*j/14
        b=a+TAU/14
        for d in (-.29,.29):
            s.limb("wood",(0,0,d),(1.44*math.sin(a),1.44*math.cos(a),d),.038,.059,6)
            s.limb("brass",(1.36*math.sin(a),1.36*math.cos(a),d),(1.36*math.sin(b),1.36*math.cos(b),d),.072,.073,6)
        s.limb("woodlight",(1.43*math.sin(a),1.43*math.cos(a),-.47),(1.43*math.sin(a),1.43*math.cos(a),.47),.123,.117,6)
    s.limb("copper",(0,0,-.74),(0,0,.77),.164,.156,16)

def pieces():
    for name,unit in [("Fig",lambda:crown(1.45)),("Mango",lambda:crown(1.09)),
                      ("Arch",lambda:art.gallery(s,(0,0,0),0,1,6.6)),("House",lambda:villa("suncloth")),
                      ("Manor",lambda:villa("bluecloth",True)),("Tower",lambda:art.city_pavilion(s,(0,0,0),0,5.1)),
                      ("Dome",lambda:art.kiosk(s,0,0,3.6)),("Ghat",lambda:art.column(s,0,0)),
                      ("Urn",lambda:art.flower_urn(s,0,0,1.36)),("Lamp",lambda:art.court_lamp(s,0,0)),
                      ("Ferry",ferry),("Ember",flare),("Drum",drum),("Pipe",reed),
                      ("Rock",lambda:art.boulder(s,0,0,(1.3,1.56,.86))),
                      ("Sweets",lambda:stall("suncloth","fruit")),("Pots",lambda:stall("lotuscloth","pots")),
                      ("Silks",lambda:stall("bluecloth","cotton")),("Flag",lambda:art.pennant(s,0,0,0,3.55,0)),
                      ("Ring",lambda:s.ground("inlay",-2.6,-2.6,2.6,2.6,.014))]:
        module(name)
        unit()
    module("HouseFar")
    terraces.street_silhouette(s,"suncloth",False)
    module("ManorFar")
    terraces.street_silhouette(s,"bluecloth",True)
    module("Fountain")
    fountain()
    module("Spring")
    water_arc()
    module("Wheel")
    wheel()
    module("Stand")
    for side in (-1,1):
        s.box("woodlight",(0,.77,side*.56),(.21,1.77,.16),(1,3))
        s.box("gold",(0,1.47,side*.56),(.32,.48,.19))
        for dx in (-1,1):
            s.limb("wood",(0,1.23,side*.56),(dx*.86,-.14,side*.56),.077,.139,5)
    module("Shoal")
    for i in range(7):
        art.boulder(s,rng.uniform(-1.74,1.73),rng.uniform(-.53,.47),(rng.uniform(.39,.83),rng.uniform(.23,.47),.58),-.25)
    module("Grass")
    for j in range(8):
        art.plant(s,rng.uniform(-1.23,1.23),rng.uniform(-.41,.41),-.035,rng.uniform(.24,.53),rng.randrange(2))
    module("Pad")
    for j in range(13):
        x,z=rng.uniform(-1.6,1.6),rng.uniform(-.95,.95)
        s.lathe('fresh',x,z,[(-.012,.095),(.012,.232),(.014,.01)],9)
        if j%4==0:s.lathe('rose',x,z,[(.0,.037),(.076,.143),(.154,.046),(.13,.01)],10,5)
    module("Bed")
    for j in range(15):
        art.plant(s,rng.uniform(-1.35,1.35),rng.uniform(-.69,.69),0,rng.uniform(.32,1.12),rng.randrange(4))
    module("Step")
    s.lathe("mossrock",0,0,[(-.46,1.),(-.032,1.02),(.001,.89),(.001,.0)],12,3)
    s.lathe("ivory",0,0,[(.003,.70),(.004,.58)],12,3)
    module("Weir")
    s.box("stone",(0,-.24,0),(4,.46,1.04),(3,1))
    s.box("relief",(0,-.03,0),(4.36,.054,.94),(3,1))
    for side in (-1,1):
        s.box("brass",(side*2.15,.04,0),(.12,.11,1.03))
    module("Rails")
    s.box("relief",(0,.37,0),(5.78,.74,.29),(3,1))
    s.box("ivory",(0,.80,0),(5.88,.15,.37),(3,1))
    for side in (-1,1):
        s.lathe("stone",side*2.89,0,[(0,.31),(.84,.29),(.92,.33),(1.16,.14),(1.24,.001)],10)
    module("Flowers")
    for k in [-1,1]:
        s.lathe("woodlight",k*3.55,0,[(0,.095),(4.73,.055),(4.88,.13),(5.26,.001)],9)
    for j in range(3):
        string_flowers((-3.55,4.61-j*.14,0),(3.55,4.61-j*.14,0),54,1.02+j*.25,.08)
    module("Basin")
    for side in range(4):
        s.place(angle=TAU*side/4)
        s.box("carving",(0,.12,6.75),(13.94,.24,.42),(7,1))
        s.box("ivory",(0,.27,6.75),(13.95,.07,.49))
    s.place()
    s.ground("water",-6.65,-6.65,6.65,6.65,.158)
    s.lathe("stone",0,0,[(.0,1.5),(.51,1.28),(.61,.69),(1.86,.47),(2.21,1.55),(2.34,1.56),(2.3,.08)],24,8)
    s.lathe("gold",0,0,[(2.3,.23),(2.64,.15),(2.93,.22),(3.4,.01)],12)
    for i in range(36):
        a=rng.uniform(0,TAU);r=rng.uniform(2,6.38)
        x,z=r*math.sin(a),r*math.cos(a)
        s.lathe("fresh",x,z,[(.18,.19),(.24,.29),(.197,.01)],9)
        if i%3==1:
            s.lathe("rose",x,z,[(.21,.02),(.34,.19),(.41,.08),(.31,.001)],10,5)
    for name,cloth in [("River","bluecloth"),("Sun","suncloth"),("Lotus","lotuscloth"),("Leaf","greencloth")]:
        module(name)
        s.lathe("darkgold",0,0,[(0,.18),(.24,.18),(.28,.059),(4.91,.049),(5.16,.104),(5.39,.002)],10)
        s.limb("brass",(-.81,4.75,.06),(.81,4.75,.06),.063,.063,8)
        for j in range(9):
            def corner(i,t):
                u=i/9
                return (-.71+1.42*t,4.74-u*2.40,.12+.12*math.sin(u*5+t*2))
            for i in range(6):
                a,b=i/6,(i+1)/6
                pts=[corner(j+1,a),corner(j+1,b),corner(j,b),corner(j,a)]
                uv=[(a,(j+1)/9),(b,(j+1)/9),(b,j/9),(a,j/9)]
                key=cloth if j not in (0,8) else "carving"
                s.face(key,pts,uv);s.face(key,pts[::-1],uv[::-1])
        sides={"River":7,"Sun":12,"Lotus":6,"Leaf":4}[name]
        for i in range(sides):
            a=TAU*i/sides
            tip=(math.sin(a)*.50,3.49+math.cos(a)*.49,.31)
            p=(0,3.49,.34)
            s.limb("ivory",p,tip,.085,.014 if name!="River" else .062,6)
            s.limb("brass",(p[0],p[1],-.032),(tip[0],tip[1],-.018),.085,.017,6)
    art.skyline(s)
    s.blockers.clear()
    # Bake each module in isolation. Overlapping modules here are prototypes, never a single building.
    def separate(scene,artwork):
        for zone,groups in scene.zones.items():
            if zone in ("Step","DistantHillPainting","Bed","Grass","Spring","Pad"): continue
            item=art.Set()
            item.zones[zone]=groups
            lighting.vertex_light(item,artwork)
        terraces.batch(scene,art.SURFACES)
    art.vertex_light=separate
    s.save("promise-kit")

if __name__=="__main__":
    pieces()
