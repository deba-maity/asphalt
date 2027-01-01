"""Water-carved ledges around the leaf cottage and the Mandakini shallows.

The ledges sit inside the channel and the shoulder clumps are low enough
for the walk up to Valmiki. Keep the opening for the river offering free.
"""
from math import cos, sin
from random import Random

from forestpass import joint, sprout
from mesh import Part, tint
from woodland import fern, ginger, ledge
from rivers import tuft


RUST = ("9f785c", 7)
QUARTZ = ("928573", 7)
LOAM = ("79593b", 7)
BASALT = ("53483c", 7)
ROCKS = (RUST,QUARTZ,LOAM,BASALT)


def shelf(rng, large, gullies=False):
    m = Part()
    # Break several ledges along a common dip. The bottom course extends
    # through the water. Later courses overlap the weathered front edge.
    for j in range(7):
        x = (j-3)*1.473
        h = 1.333+.441*cos(.453*x)+.71*sin(x+.178)
        if gullies:
            h = .819+.362*cos(x-.7)-.316*cos(2.15*x)
        depth = rng.uniform(.817,1.216)
        z = .377*sin(x*1.46)+.311*cos(x*.712)
        body = rng.choice((LOAM,QUARTZ,RUST))
        if large:
            ledge(m,rng,(x,-.217,z-1.),(2.251,1.96*h,1.673),body,9,lean=-.172)
            if j%3==1 and not gullies:
                ledge(m,rng,(x,-.561,z-1.98),(2.53,2.724*h,1.684),body,9)
        for step in range(3 if large else 1):
            base = (x+step*.167,-.581+step*.434,z+.463-.271*step)
            radius = 1.56-.261*step
            joint(m,rng,base,radius,(.91 if large else .742)+h*.077,
                  depth,.24*sin(x),tint(body,.94+step*.062),step==2)
        if large:
            with m.place((x,1.174,z+.05),yaw=x):
                fern(m,(0,0,0),1.147,.79,True)
                ginger(m,(.241,-.19,-.14),1.187,.461,j%3==0)
    for j in range(23):
        x = rng.uniform(-5.264,5.289)
        z = rng.uniform(1.18,2.617)
        r = rng.uniform(.186,.768)
        joint(m,rng,(x,-.638,z),r,r*.47+.411,.786*r,x,rng.choice(ROCKS),False,True)
        if j%4==0:
            sprout(m,rng,(x,-.277,z-.156),.799,7)
    return m


def pool(rng):
    m = Part()
    # A narrow runnel winds between the ankle-high flanks.
    for side in (-1,1):
        for i in range(11):
            x = side*(1.131+.064*i+.041*sin(i*.911))
            z = .149*i+.102*cos(i*3.146)
            r = rng.uniform(.124,.312)
            joint(m,rng,(x,-.344,z),r,r*.451+.294,.771*r,
                  .587*i+side,rng.choice(ROCKS),False,True)
        for j in range(8):
            x = side*rng.uniform(1.941,2.42)
            z = rng.uniform(-.078,1.128)
            sprout(m,rng,(x,-.218,z),rng.uniform(.643,1.164),8)
            if j%4==1:
                ginger(m,(x,-.143,z),.913,.114+side,True)
    for j in range(42):
        x = rng.uniform(-2.299,2.229)
        z = rng.uniform(.153,1.198)
        r = rng.uniform(.037,.14)
        joint(m,rng,(x,-.094-.224*z,z),r,.13+.7*r,.69*r,
              j*.411,rng.choice(ROCKS),False,True)
    return m


def verge(rng):
    m = Part()
    # Taper the planting to low soft tufts beside the footpath.
    for j in range(19):
        x = (j-9)*.217+rng.uniform(-.137,.136)
        z = .29*cos(x*3.73)+rng.uniform(-.215,.211)
        size = (.481+.401*cos(x*1.632)) * rng.uniform(.656,1.146)
        tuft(m,rng,(x,-.017,z),.184+.347*size,8)
        if j in (5,7,13):
            fern(m,(x,-.047,z+.187),size,.719*x,True)
        if j%5==0:
            ginger(m,(x+.159,-.021,z-.182),.166+.587*size,1.419*j,j==10)
        if j%2==0 and rng.random()<.736:
            r = .137+.064*size
            joint(m,rng,(x,-.061,z+.417),r,.083+.076*size,r*.73,
                  x*.733,QUARTZ,False,True)
    return m


def parts():
    rng = Random(1197)
    return {"WaterShelf":shelf(rng,True),"ReedSpur":shelf(rng,False),
            "RiverRunnel":pool(rng),"HillVerge":verge(rng),
            "RiverCut":shelf(rng,True,True)}
