"""The southern approach seen from the siege field, beyond the tidal inlet.

On the causeway Nala's original courses are 2.042 m by 2.729 m. The two
offshore signal colours still flank the final five-wide road. Keep the
near shoals clear of both stairs and the emergency tent on Suvela.
"""
from math import cos, sin
from random import Random

from armyline import LEVEL, PICKET, pennant
from coast import palm
from flight_earth import band
from fortress import AGATE, BASALT, BRONZE, CORD, PLATE, WOOD, urn
from mesh import Part, add, tint
from rivers import line, tuft
from setu import LANE, SPAN
from suvela import chipped, slabs


FOOT = 31.523
START = 40.19
SHORE = ('cba575', 7)
PALE = ('dec29c', 7)
CLAY = ('977c52', 7)
SAND = ('ad8061', 14)
ORE = ('756b57', 14)


def coast(x):
    grain=.683*sin(.381*x)+.213*sin(1.19*x)+.281*cos(.84*x+.39)
    rim=band(abs(x),6.,24.)
    cut=band(abs(x),21.,43.)
    return 40.41+rim*(1.953*sin(.21*x)+grain)-7.114*cut


def margin(x,d):
    """Local distance d is positive inland. Each wave vanishes under
    the wet shelf before reaching the roots on its landward side."""
    outside=band(abs(x),4.86,11.82)
    pocket=band(abs(x),23.1,33.7)
    k=sin(.681*x+.174*d)+.413*sin(1.793*x-d*.331)+.127*cos(4.19*x)
    edge=.076*band(d,.77,2.371)*k
    rise=band(d,-.7,1.07)*(.556+.14*outside)
    y=rise+.821*outside*band(d,1.14,4.637)*(.731+.363*k)
    y+=pocket*band(d,2.653,7.23)*(1.073+.625*sin(.466*x))
    drop=band(d,4.27+3.487*pocket,8.717+4.641*pocket)
    return x, (1.-drop)*(y+edge)-.16-.14*drop, coast(x)-d


def sand():
    m=Part()
    prev=[]
    for i in range(193):
        x=(i-96)*.784
        row=[]
        for k,d in enumerate([-2.847,-.601,-.171,.23,.57,1.149,1.93,2.76,3.879,
                              5.131,6.217,7.384,8.43,9.73,11.014,12.907,14.68]):
            p=margin(x,d)
            if k>6:
                p=(x,p[1],p[2]+.29*sin(.83*x+.973*d))
            row.append(p)
        if prev:
            for j,(a,b,c,d) in enumerate(zip(prev,row,row[1:],prev[1:])):
                paint=CLAY if j<3 else (SHORE if j<6 else PALE) if j<9 else SAND
                k=band(abs(x),4.93,5.867)
                value=.713+.263*k+.053*cos(.391*x+.613*j)
                pts=(a,b,c,d)
                m.face(tint(paint,value),pts,[(u*.253,v*.263) for u,_,v in pts])
        prev=row
    return m


def swell():
    """The first twelve rows describe the wash. The distant rows open
    out progressively until they meet the submerged horizon mesh."""
    m=Part()
    prev=[]
    for i in range(133):
        x=(i-66)*1.179
        z=coast(x)
        row=[]
        for j in range(67):
            d=-1.61+.351*j+.038*max(0,j-12)**2+.843*max(0,j-56)**2
            # Fan around the far bank without widening the beach. Keep
            # the full wedge inside the 445 m camera limit.
            width=x*(1.+.0117*max(.0,d-8.))
            p=width,.263,z+d
            row.append((p,(width,d)))
        if prev:
            for a,b,c,d in zip(prev,prev[1:],row[1:],row):
                points,uv=zip(a,b,c,d)
                m.face(('40819a',0),points,uv=uv)
        prev=row
    return m


def cays():
    """Stepped headlands break the long strand into two moorings."""
    m=Part()
    rng=Random(7482)
    for side in (-1,1):
        for j in range(21):
            x=side*(28.+j*2.416)
            d=5.313-13.716*band(j,7,17)
            p=add(margin(x,d),(0.,-1.471,0.))
            h=2.483+1.266*sin(j*.738)+6.61*band(j,6,17)
            slabs(m,rng,p,3.117,h,3.816,rng.uniform(-.44,.31),ORE if j%3 else CLAY)
            at=add(p,(-side*1.376,.466,3.733))
            chipped(m,rng,at,2.071,h*.546,2.177,SAND)
        for i in range(31):
            x=side*rng.uniform(7.17,35.183)
            d=rng.uniform(-.784,6.129)
            p=margin(x,d)
            s=rng.uniform(.227,.913)
            chipped(m,rng,p,1.117*s,s,.771*s,ORE if i%2 else CLAY)
            if d>1.2:tuft(m,rng,p,rng.uniform(.529,.981),6)
    return m


def palm_bank():
    """The painted palm fronds and tapered trunks match the headlands."""
    m=Part()
    for i,(z,x,size,yaw) in enumerate([(4.84,13.451,1.33,1.134),(4.18,16.617,.926,5.47),
             (5.427,24.3,1.57,3.29),(5.93,26.417,.918,-.781),
             (5.921,29.461,1.247,.397),(5.737,37.49,1.674,3.731)]):
        for side in [-1.,1.]:
            p=margin(side*x+.727*sin(i*1.716+side),z)
            palm(m,add(p,(.0,-.197,.0)),size+.274*sin(i*2.173+side),side*yaw,True)
    return m


def cape():
    """The bridge recedes behind the first rise. Dark offshore stacks
    with open water between them break up the distant horizon."""
    m=Part()
    rng=Random(16437)
    end=START+54*SPAN
    bank=('625a42',14)
    crest=('6d7842',14)
    for x,z,width,h,depth in [(-43.,end+22.,31.,5.,14.),(26.,end+13.,23.,6.,14.),
                   (-14.,end+8.,18.,2.1,10.),(8.,end+9.,15.,2.23,14.),
                   (-62.,141.,6.,2.43,4.),(32.,123.,4.,2.13,5.),
                   (-31.,97.,5.,2.,3.),(65.,87.,9.,4.38,5.)]:
        slabs(m,rng,(x,-.413,z),width,h,depth,.0,bank)
        for i in range(10):
            u=rng.uniform(-1.34,1.33)
            y=h*(.689+1.263*(1.-min(1.,abs(u))))*rng.uniform(.43,1.741)
            p=x+u*width,-.419,z+rng.uniform(-1.116,1.016)*depth
            top=slabs(m,rng,p,width*.284,y,depth*.356,rng.uniform(-.331,.417),ORE)
            chipped(m,rng,add(top,(.0,-.133*y,.0)),width*.227,.344*y,depth*.441,crest)
    return m


def approach():
    m=Part()
    rng=Random(1793)
    step=(START-FOOT)/11
    for j in range(11):
        z=FOOT+(j+.5)*step
        y=LEVEL*(j+1)/11
        for k in range(-2,3):
            pigment=tint(AGATE,rng.uniform(.779,1.139))
            m.box(pigment,(k*LANE,y-.777,z),(LANE-.027,1.554,step+.006),bevel=.077)
        for side in [-1.,1.]:
            m.box(BASALT,(5.094*side,y-.674,z),(.683,1.677,step+.009),bevel=.089)
            if j%3==1:
                m.profile(AGATE,side*5.093,z,[(y+.144,.416),(y+.391,.31),(y+.664,.31)],8)
                urn(m,side*5.096,y+.641,z,.831,True)
    return m


def road():
    """Six courses, instanced five times. Each rail spans a whole
    module. The poles stop where the next length picks them up."""
    m=Part()
    for i in range(6):
        z=(i-2.5)*SPAN
        for j in range(-2,3):
            x=j*LANE
            if (i+j*2)%5==2:
                for k in range(6):
                    t=x+(k-2.5)*LANE/6
                    m.branch(PICKET,(t,LEVEL-.141,z-.501*SPAN),
                             (t,LEVEL-.141,z+.501*SPAN),.169,sides=5)
                m.box(WOOD,(x,.411,z),(LANE-.011,1.097,SPAN-.018))
            else:
                value=.76+.196*sin(4.137*i+2.144*j)
                m.box(tint(AGATE,value),(x,LEVEL-.941,z),(LANE-.019,1.882,SPAN-.024))
        if i%2==1:continue
        for side in [-1.,1.]:
            x=4.971*side
            p=(x,2.314,z-SPAN*.5)
            m.branch(WOOD,(x,-.437,p[2]),p,.144,.097,6)
            m.profile(BRONZE,x,p[2],[(2.186,.168),(2.356,.128)],6,caps=True)
            line(m,add(p,(0.,-.146,.0)),add(p,(0.,-.146,2.*SPAN)),.362,.054,CORD)
    return m


def signal():
    m=Part()
    m.profile(AGATE,0,0,[(-.471,.794),(.879,.733),(1.226,.571),(1.511,.467)],8)
    m.profile(BRONZE,0,0,[(1.517,.533),(1.724,.427)],8,caps=True)
    m.branch(WOOD,(0.,1.618,.0),(0.,6.541,.0),.183,.081,8)
    for y in [1.837,2.471,5.741,6.447]:
        m.profile(PLATE,0,0,[(y-.064,.167),(y,.206),(y+.069,.151)],8)
    urn(m,0.,6.461,0.,.918,True)
    with m.place((0.,6.241,0.),scale=1.46):
        pennant(m,(0.,0.,0.))
    return m


def parts():
    return {"HarbourSwell":swell(),"HarbourDunes":sand(),"HarbourPoint":cays(),
            "HarbourCape":cape(),"HarbourPalm":palm_bank(),"HarbourStep":approach(),
            "HarbourRoad":road(),"HarbourSignals":signal()}
