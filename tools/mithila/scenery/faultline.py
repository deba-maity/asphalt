"""The breaks in the earth from Kumbhakarna's first step.

The same stone can be scenery, a handhold, and a tumbling projectile.
Build the bottom as carefully as the crown and keep the whole object
within the existing circular clearance of a fallen slab.
"""
from math import cos, sin, tau
from random import Random

from contact import contact
from mesh import Part, add, tint
from suvela import BASALT, CLAY, SLATE, chipped, wall

CHALK=('bca298',14)
LOAM=('a78371',14)
SEAM=('583829',14)
DEPTH=('3e2823',14)


def shard(m,rng,p,axes,paint,count=7,full=False):
    """Rifts follow the bedding across the facets of a single solid."""
    spine=[]
    for i in range(count):
        a=tau*(i+rng.uniform(-.21,.21))/count
        skew=.937+.046*sin(3.117*a)+.029*cos(4.369*a)
        spine.append((sin(a)*skew,cos(a)*skew,.072*sin(a*2.81)+.181*cos(a)))
    rings=[(-.81,.547,.645),(-.26,.916,.763),(.467,.941,.889),(.871,.492,1.)]
    if full:
        rings=[(-.82,.526,.612),(-.71,.671,.69),(-.526,.917,.748),
               (-.369,.988,.628),(-.281,.921,.668),(-.247,.977,.717),
               (.037,.99,.866),(.312,.901,.84),(.352,.86,.73),
               (.593,.828,.936),(.802,.613,.946),(.914,.41,.981)]
    w,h,d=axes
    last=[]
    for j,(rise,r,light) in enumerate(rings):
        row=[]
        for i,(u,v,step) in enumerate(spine):
            a=r+.027*sin(1.116*i-j*.742)
            y=h*(rise+step*.732+.027*sin(i*2.43))
            dx=w*(a*u+.087*rise)
            dz=d*(a*v-.143*rise)
            if full:
                # The exposed front breaks away down the middle. Sugriva
                # stands in the recess with his palms on the two shoulders.
                y+=h*u*.144
                if dz>0:
                    dz*=.423+.384*min(1.,(abs(dx)/.591)**1.93)
            row.append(add(p,(dx,y,dz)))
        if last:
            ink=paint
            if full:
                if j==4:ink=SEAM
                elif j==8:ink=CHALK
                elif j>=10:ink=LOAM
            wall(m,last,row,ink,previous,light)
        else:
            base=add(p,(-.144*w,-.984*h,.088*d))
            for k in range(count):
                m.face(paint,[base,row[(k+1)%count],row[k]],shade=(.694,.786,.779))
        last,previous=row,light
    tip=add(p,(.267*w,1.04*h,-.176*d))
    for k in range(count):
        m.face(LOAM if full else paint,[tip,row[k],row[(k+1)%count]],shade=(1.064,.991,.953))


def stone():
    m=Part()
    rng=Random(775)
    shard(m,rng,(.0,.072,.0),(1.109,.981,.989),SLATE,19,True)
    # Wedges of the same stone follow the tilted strata. Leave the front
    # face clear for Sugriva when he braces to lift it from the outcrop.
    for i in range(13):
        a=i*2.399
        r=rng.uniform(.159,.293)
        p=(.821*sin(a),.114+.386*cos(i*1.17),.604*cos(a)-.196)
        if p[2]>.06 and abs(p[0])<.529:continue
        shard(m,rng,p,(r,r*.763,r*.874),tint(BASALT,1.063+.113*sin(i)))
    for s in (-1,1):
        shard(m,rng,(s*.517,.0,.464),(.124,.176,.117),BASALT,9)
    return m


def shadow():
    m=Part()
    contact(m,(.0,.0,.0),(1.683,1.516),.729,solid=.476,count=14)
    return m


def fracture(m,rng,start,goal,power,steps,branches):
    p=start
    last=[]
    for j in range(steps+1):
        t=j/steps
        x=(1.-t)*start[0]+t*goal[0]
        z=(1.-t)*start[2]+t*goal[2]
        h=power*(1.-.935*t**3)*rng.uniform(.63,1.16)
        p=(x,start[1],z+.39*h*sin(1.793*j))
        bank=h*rng.uniform(.431,.917)
        row=[add(p,(dx,height,h*side)) for dx,height,side in [
            (.0,-.018,-1.473),(-.06,bank*.713,-1.171),(.06,bank*.581,-.793),
            (.0,.0,-.55),(.0,.0,.49),(.02,bank*.774,.927),(.0,bank,1.14),(.0,-.032,1.71)]]
        if last:
            for k,ink in enumerate([CLAY,SLATE,SEAM,DEPTH,SEAM,BASALT,CLAY]):
                m.face(ink,[last[k],last[k+1],row[k+1],row[k]])
        if branches and j%3==1 and j<steps-1:
            side=1. if j%2 else -1.
            end=add(p,(rng.uniform(.211,.631),.0,rng.uniform(.537,1.166)*side))
            fracture(m,rng,p,end,h*.286,5,False)
            chipped(m,rng,add(p,(.0,.0,1.24*h*side)),.23,bank*1.43,.19,CLAY)
        last=row


def fissure():
    m=Part()
    rng=Random(817)
    fracture(m,rng,(.0,.011,.0),(4.866,.011,.31),.316,14,True)
    for j in range(17):
        x=rng.uniform(.51,4.713)
        z=x*.063+(.44 if j%2 else -.44)
        size=rng.uniform(.037,.139)
        chipped(m,rng,(x,.011,z),size,size*.619,size*.81,BASALT)
    return m


def dust():
    """Sections of curled earth in the wake of a footfall.

    A local metre in radius expands from 1.92 to just under 15 metres.
    UV.x follows each arc. UV.y is the distance over its rolling crest.
    """
    m=Part()
    rng=Random(571)
    for band in range(2):
        count=21 if band else 29
        for j in range(count):
            r=(.891 if band else .994)+rng.uniform(-.041,.046)
            breadth=rng.uniform(.037,.117)
            scale=rng.uniform(.061,.17)
            length=rng.uniform(.548,1.295)
            colour=tint(CLAY,rng.uniform(.864,1.314))
            offset=j+rng.uniform(-.183,.219)
            last=[]
            for k in range(6):
                u=k/5
                a=tau*(offset+u*length)/count
                height=scale*(.46+.61*sin(u*3.14159))
                edge=.016*sin(a*51)+.012*cos(a*69)
                row=[]
                for radius,h in [(r-breadth,.0),(r-breadth*.263,.745),(r,.923),(r+breadth*.322,.0)]:
                    row.append(((radius+edge)*sin(a),h*height,(radius+edge)*cos(a)))
                if last:
                    for i in range(3):
                        v=(k-1)/5
                        m.face(colour,[last[i],row[i],row[i+1],last[i+1]],
                               [(v,i/3),(u,i/3),(u,(i+1)/3),(v,(i+1)/3)])
                last=row
    return m


def chip(axes,tone):
    m=Part()
    shard(m,Random(677),(.0,.0,.0),axes,tone,6)
    return m


def parts():
    return {"FaultBlock":stone(),"FaultShade":shadow(),"FaultGap":fissure(),"FaultDust":dust(),
            "FaultChip":chip((1.141,.759,.886),SLATE),"FaultBark":chip((1.381,.364,.417),('8d6346',3)),
            "FaultGold":chip((.916,.559,.819),('efb653',4)),"FaultFlint":chip((.991,.531,.686),SEAM)}
