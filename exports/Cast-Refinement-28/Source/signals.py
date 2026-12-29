"""Field leaders at the edge of the search. Each signals a different order."""
from math import pi, cos, sin
import numpy as np

from action import euler
from atelier import tint
from garrison import clench
from royal_pose import hand


def gesture(rig,name,lift,sway):
    """Solve the arm positions before easing the crook of each elbow."""
    rig.shift('neck_01',[.0,-.011,.003])
    rig.shift('Head',[.0,-.005,.002])
    if name=='Shatabali':
        # Turn to the flank, then hold the line with an open palm.
        rig.turn('Tail04',euler(-5.3))
        rig.turn('Tail05',euler(-7.2+1.3*sway))
        rig.worldturn('spine_03',euler(1.37+1.13*lift,-6.1+3.*lift,1.6-1.47*sway))
        hand(rig,'l',[.332+.084*lift,1.131+.384*lift,.201+.149*lift],
             [.513,1.109,.148],[-.819,.163+.397*lift,.281],
             .213-.149*lift,.346+.241*lift,7.1+19.1*lift,-1.37-2.41*lift)
        hand(rig,'r',[-.321-.041*lift,1.047-.012*sway,.186+.019*lift],
             [-.511,1.103,-.213],[.15,.271,.94],.313+.081*lift,.473,.89,-4.91)
        return 1.7-4.37*lift,6.71+14.9*lift-4.31*sway,1.4-2.44*lift
    if name=='Vinata':
        # Sweep one hand east, keeping the near elbow out of the sash.
        rig.worldturn('spine_03',euler(2.13-3.96*lift,2.76+9.31*lift,-.88+1.7*sway))
        hand(rig,'r',[-.29-.111*lift,1.165+.171*lift,.276+.087*lift],
             [-.473,1.093,-.085],[-.168-.45*lift,.787-.067*lift,.062+.073*sway],
             .381-.291*lift,.284+.533*lift,2.1+12.1*lift,3.9-6.1*lift)
        hand(rig,'l',[.264+.023*sway,1.124-.109*lift,.257-.072*lift],
             [.473,1.032,-.252],[.051,.811-.347*lift,.803],.286+.113*lift,.399,
             1.83,-2.73)
        return 2.61-4.93*lift,4.71-19.8*lift-2.21*sway,-1.33+1.43*sway
    # Pramathi raises his fist as he looks out from the shore.
    rig.turn('Tail04',euler(-4.6))
    rig.turn('Tail05',euler(-6.2+.84*sway))
    rig.worldturn('spine_03',euler(1.91+3.9*lift,4.83-11.8*lift,-1.1+1.21*sway))
    hand(rig,'l',[.244+.106*lift,1.134+.441*lift,.254+.048*lift],
         [.533,1.081,.083],[-.043+.187*lift,.613-.529*lift,.433-1.179*lift],
         .431+.287*lift,.364-.297*lift,1.3+5.3*lift,-4.3+2.8*lift)
    clench(rig,'l',lift)
    hand(rig,'r',[-.331-.013*lift,1.043+.041*lift,.172+.062*lift],
         [-.531,1.094,-.227],[.164,.413,.831],.483-.217*lift,.449+.298*lift,
         2.6,-3.14)
    return 2.04-9.31*lift,4.28+9.27*lift-3.64*sway,1.77-1.13*lift


def brow(g,circ,mats,name):
    """Emblems of the north, the dawn and the flame."""
    M = g.model
    old,metal,light,gem,_,_ = mats
    north = name=='Shatabali'
    dawn = name=='Vinata'
    if north:
        gem = M.material('Polar sapphire',tint('274b68'),.167,.212)
    elif dawn:
        gem = M.material('Rising sun',tint('d44d19'),.24,.216)
    else:
        gem = M.material('Carnelian',tint('9c251c'),.173,.215)
    for i in range(-16,17):
        a = i*pi/17.
        h = .493+.156*sin(a)
        g.oval(metal,circ(a,h,.006),[.009,.0114,.007],11,8)
        g.oval(light if i%2==0 else gem,circ(a,h,.01),.0063,13,9)
        for d in (-1.,1.):
            p = [circ(a-.096+.192*u,h+d*.32*sin(pi*u),.007)
                 for u in np.linspace(.0,1.,13)]
            g.wire(metal,p,.00171,6)
    for i in range(-10,11):
        if not i:
            continue
        d = 1. if i>0 else -1.
        a = i*.213
        height = (1.181 if north else .782 if dawn else 1.654)+.494*cos(a)-.291*(i%2)
        if north:
            peak = circ(a,height+1.,.001)
            for f in [-1.,1.]:
                g.wire(light if f>0. else metal,
                       [circ(a+.121*f,1.,.002),peak,circ(a,.914,.004)],.00219,8)
            g.oval(gem,peak+[.0,-.011,.0],.0043,10,7)
        elif dawn:
            p = [circ(a,1.+v*height,.001) for v in np.linspace(.0,1.,11)]
            g.wire(metal,p,np.linspace(.0031,.00196,11),7)
            g.oval(light,p[-1],.0046,10,7)
        else:
            for f in [-1.,1.]:
                p = [circ(a+d*(.157*sin(u*2.6)+.119*f*sin(u*pi)),1.+height*u,.001)
                     for u in np.linspace(.0,1.,19)]
                g.wire(metal if f<0. else light,p,np.linspace(.00314,.00141,19),7)
    centre = circ(.0,.939,.015)
    if north:
        for i in range(8):
            angle = i*pi*.25
            radius = .045 if i%2 else .056
            if i in (3,4,5):
                radius *= .556
            along = np.array([sin(angle),cos(angle),-.138])
            delta = np.array([cos(angle),-sin(angle),.0])
            for d in (-1.,1.):
                g.wire(metal if d<.0 else light,
                       [centre+.015*along+d*.0072*delta,centre+radius*along,
                        centre+.011*along],.00227,7)
    elif dawn:
        for i in range(4):
            radius = .029+.0049*i
            g.wire(light if i%2 else metal,
                   [centre+[radius*sin(t),radius*cos(t),-.0041*i]
                    for t in np.linspace(-pi*.566,pi*.566,41)],.0029,9)
        for i in range(-6,7):
            t = i*.244
            d = np.array([sin(t),cos(t),-.19])
            p = [centre+d*.043,centre+d*(.067-.014*(i%2))]
            g.wire(metal,p,[.00364,.00128],8)
            g.oval(gem,p[1],.0033,9,7)
    else:
        for i in range(3):
            for d in (-1.,1.):
                p = [centre+[(.026-.0047*i)*d*sin(pi*u)+.011*u*sin(2.*pi*u),
                             u*(.074-.014*i),.003*u-.001*i] for u in np.linspace(.0,1.,19)]
                g.wire(metal if i%2==0 else gem,p,np.linspace(.00411,.00136,19),8)
    g.oval(metal,centre,[.021,.023,.011],21,16)
    g.oval(gem,centre+[.0,.0,.005],[.016,.017,.01],19,16)
    for j in range(13):
        t = j*pi*2./13.
        g.oval(light,centre+[.019*sin(t),.021*cos(t),.005],.00391,10,7)
