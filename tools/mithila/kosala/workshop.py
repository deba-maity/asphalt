"""Bake the timber boats, palace furniture and forest sets."""
from kiln import *
import banyan
import wildwood
import antelope
import council
import march
import hillside
import offering
import shelter
import stores
import hamlet
import balcony
import transport
import finery
import pasture
import heirlooms
import court
import regency
import market
import bedroll


def cylinder(m,point,height,rad,material=brass):
    p=array(point)
    m.turn(p,[(0,rad*1.67),(.06,rad*1.67),(.083,rad*1.29),(.122,rad*1.22),
              (.18,rad*1.58),(.26,rad),(.34,rad*1.13),(height-.32,rad*.88),
              (height-.23,rad*1.53),(height-.15,rad),(height-.1,rad*1.71),
              (height,rad*1.72)],material,2,14)


def throne():
    m=Mesh('throne')
    for x in [-.69,.69]:
        for z in [-.61,.61]:
            cylinder(m,(x,0,z),1.02,.066,gold)
            m.bulb((x,1.045,z),(.095,.107,.095),copper,2)
        m.box((x,.895,0),(.14,.128,1.42),gold,2)
        m.box((x,.74,0),(.088,.31,1.36),red,1)
    m.box((0,.374,0),(1.55,.31,1.39),brass,2)
    m.box((0,.54,0),(1.28,.19,1.21),'a42121',3)
    m.box((0,.37,.694),(1.52,.159,.023),red)
    m.box((0,1.063,-.61),(1.42,1.35,.18),'7a2220',3)
    m.bulb((0,1.67,-.598),(.70,.565,.079),brass,2,26,13)
    m.bulb((0,1.67,-.52),(.56,.436,.064),red,3,24,12)
    for n in range(24):
        a=n*tau/24
        d=array([sin(a),cos(a),0])
        o=array([0,1.702,-.454])
        m.beam(o+d*.105,o+d*.377,.042,gold,.005,7,2)
    m.bulb((0,1.702,-.436),(.172,.172,.064),gold,2,16,10)
    for i in range(9):
        x=-.64+.16*i
        m.bulb((x,.38,.722),(.047,.047,.03),gold,2,7,4)
    m=Mesh('paduka')
    # A narrow-waisted, slightly upturned sandal with a raised toe knob.
    for sign in [-1,1]:
        center=sign*.119
        for k,(a,b) in enumerate([(.006,.039),(.041,.047)]):
            rim=[(-.16,.029),(-.137,.052),(-.076,.053),(-.047,.041),(.012,.04),(.068,.063),(.129,.061),(.152,.042),(.161,.015)]
            for side in [-1,1]:
                edge=[(center+side*w,a,z) for z,w in rim]
                m.grid([edge,[(x,b,z) for x,_,z in edge]],gold if k else oak,2 if k else 1,side==1)
            for y in (a,b):
                m.grid([[(center+side*w,y,z) for z,w in rim] for side in [-1,1]],'af6b32' if k else umber,1,y==a)
            for z,w in (rim[0],rim[-1]):
                m.box((center,(a+b)/2,z),(2*w,b-a,.008),copper,2)
        m.turn((center-sign*.022,.045,.087),[(0,.015),(.046,.012),(.052,.021),(.06,.022),(.066,.013),(.067,0.)],gold,2,12)
        for z in [-.104,-.078]:m.box((center,.048,z),(.089,.0016,.007),gold,2)


def palace():
    court.make()
    m=Mesh('runner')
    for k in range(13):
        a=k*tau/13
        m.beam((0,.02,0),(.74*cos(a),.02,.74*sin(a)),.123,'bd6250',.019,6,3)
    m.bulb((0,.024,0),(.36,.039,.36),gold,2)


def branch(m,x,y,z,angle,xy,colour):
    tip=(x+xy*cos(angle),y+xy*sin(angle),z)
    m.beam((x,y,z),tip,.033,colour,.017,7,2)
    for sign in [-1,1]:
        leaf_tip=(tip[0]+.102*cos(angle+sign*.43),tip[1]+.12*sin(angle+sign*.43),z)
        m.beam(tip,leaf_tip,.042,cream,.01,7)


def insignia():
    m=Mesh('kovidara')
    m.turn((0,0,0),[(0,.12),(.39,.12),(.41,.06),(4.6,.04),(4.7,.12),(4.91,.004)],oak,1,10)
    m.beam((-.95,4.44,0),(.95,4.44,0),.05,brass)
    for i in range(12):
        m.grid([[(x,4.388-(i+k)*.184,.081*sin(x*4+i*.46)) for x in np.linspace(-.86,.86,12)] for k in [0,1]],
                gold if i in [0,11] else '712053',3,True)
    m.beam((0,2.48,.109),(0,3.66,.109),.057,gold,.029,8,2)
    for sign in [-1,1]:
        for j in range(5):
            angle=.26+j*.264
            branch(m,0,3.08+j*.092,.13,angle if sign>0 else pi-angle,.54,gold)
    m=Mesh('signal')
    m.beam((0,0,0),(0,2.52,0),.035,oak)
    m.panel((0,2.51,0),(1.02,2.31,.07),(1.09,2.27,.04),(0,2.08,0),'e78c27',3)


def cottage():
    shelter.make()
    m=Mesh('woodpile')
    for i in range(8):
        m.beam(((i%4)*.21-.315,.113+.217*(i//4),-1.61),((i%4)*.21-.315,.113+.217*(i//4),rng.uniform(1.34,1.71)),.112,oak,.104,9)
    for z in (-1.1,1.2):m.cable([(.481*cos(a),.234+.245*sin(a),z) for a in np.linspace(0,tau,21)],.026,cream,5)
    m=Mesh('sheaf')
    for j in range(31):
        a=j*2.4
        r=.191*(j/30)**.5
        m.beam((r*cos(a),.01,r*sin(a)),(r*1.8*cos(a),rng.uniform(.4,.69),.051+r*1.8*sin(a)),.028,rng.choice(['88a148','c6a534','6d8e47','caaa49']),.008,5,3)
    m.turn((0,0,0),[(.15,.284),(.19,.288),(.21,.242)],cream,n=14)
    m=Mesh('fruit')
    m.turn((0,0,0),[(0,.09),(.13,.31),(.15,.31),(.117,.25),(.04,.06)],oak,1,18)
    for i in range(14):
        r=.22*(i/14)**.5
        m.bulb((r*cos(i*2.4),.18-r*.2,r*sin(i*2.4)),(.064,.071,.061),rng.choice(['e39b34','698642','b65f31']),0,7,5)
    m=Mesh('cord')
    for i in range(6):
        m.cable([(.277*cos(a),.024+i*.031,.277*sin(a)) for a in np.linspace(0,tau,23)],.021,'847539',6)


if __name__=='__main__':
    transport.ferry()
    transport.coach()
    transport.horse()
    throne()
    palace()
    insignia()
    cottage()
    finery.make()
    pasture.make()
    heirlooms.make()
    regency.make()
    market.make()
    bedroll.make()
    banyan.make()
    wildwood.make()
    antelope.make()
    council.make()
    march.make()
    hillside.make()
    offering.make()
    stores.make()
    hamlet.make()
    balcony.make()
    save()
