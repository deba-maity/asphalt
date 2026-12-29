"""Layered headcloths and differentiated watch helmets."""
from math import pi, sin, cos
import numpy as np
from couture import open_sheet
from armour import arc
from action import tint


# Main dye, shadow in the folds, highlight yarn and the side of the knot.
CLOTH = {
    'HermitageLancer':('8c332a','491b1a','b85436',-1.),
    'HermitageShield':('80243d','380d24','b53a46',1.),
    'HermitageSlinger':('a34b2b','611c19','cd6734',1.),
    'BannerBearer':('ab4a22','732322','e98433',-1.),
    'Attendant01':('125452','0c3531','2b7463',1.),
    'Attendant04':('1a4960','132438','416c73',-1.),
}


def cloth(m,g,name,mats):
    from armour import badge
    old,gold,light,stone,strap,edge=mats
    main,shade,yarn,side=CLOTH[name]
    def dye(label,h):
        return m.material('Twill | '+label,tint(h),.076,.669)
    silk=dye('dye',main)
    lining=dye('fold',shade)
    thread=dye('selvage',yarn)
    phase,levels,rise,ear={
        'HermitageLancer':(.11,6,.113,.91),'HermitageSlinger':(1.332,5,.104,1.63),
        'HermitageShield':(.56,7,.117,1.38),'Attendant01':(2.1,6,.115,1.4),
        'Attendant04':(.671,5,.107,1.66),'BannerBearer':(2.34,7,.124,1.04)
    }[name]
    def line(j,a):
        f=j/levels
        # Consecutive turns share a seam, even at the crossover above the ear.
        turn=side*a-.26*phase
        tuck=.152*sin(turn+(f-.5)*3.4)+.046*cos(2.*a+.64*j+phase)
        return f*pi*.5+(1.-f)*(.039+tuck+.076*sin(turn))
    def band(j,a,v):
        u=-.084+1.174*v if j<levels-1 else -.084+1.083*v
        theta=line(j,a)*(1.-u)+line(j+1,a)*u
        sweep=.51*sin(a*3.+j+.61*phase)+.21*cos(a*6.+phase)
        roll=.0092*(.68+.32*sweep)*sin(pi*v)**.72+.006*(1.-v)
        roll+=.00142*sin(12.*v+.73*sin(4.*a)+j)*sin(pi*v)
        h=.144+((rise+roll)*sin(theta)-.029*(1.-cos(a))*cos(theta))
        fold=.0063*max(0.,sin(a*side))**4+.015*sin(2.*theta)**2
        width=(.106+roll+fold)*cos(theta)
        return np.array([width*sin(a)+.008*side*sin(theta)**2,h,
                         (.129+roll)*cos(theta)*cos(a)-.009-.009*sin(theta)])
    ts=np.linspace(-pi,pi,104)
    for j in range(levels-1,-1,-1):
        mat=lining if j==2 else silk
        open_sheet(g,mat,[[band(j,t,v)for t in ts] for v in np.linspace(0.,1.,13)])
        for v in (.008,.139,.343):
            g.wire(thread if v>.01 else lining,[band(j,t,v)for t in ts],
                   .00172 if not v else .00073,6)
        if j in (0,3):
            g.wire(gold if j==0 else old,[band(j,t,.211)for t in ts],.00133,6)
        if j==0:
            g.wire(lining,[band(0,t,.012)+np.array([-.006*sin(t),.001,-.006*cos(t)])for t in ts],.008,11)
    # Pass the last turn over the brow at an angle and tuck it in at the back.
    def last(t,u):
        v=t*side
        a=.355+.181*sin(v+.173*phase)-.126*cos(v-.6*phase)+.332*u
        a+=.074*sin(2.*v+.532*phase)+.053*sin(2.*t+u*.51)
        lift=.019+.009*sin(pi*u)**.52+.00191*sin(u*15.+.51*sin(v*3.))
        lift*=min(1.,(pi-abs(t))*.92)
        roll=.005*max(.0,sin(v))**4+.015*sin(2.*a)**2
        h=.144+(rise+lift)*sin(a)-.029*(1.-cos(t))*cos(a)
        return np.array([(.106+lift+roll)*sin(t)*cos(a)+.008*side*sin(a)**2,h,
                         (.129+lift)*cos(t)*cos(a)-.009-.009*sin(a)])
    if name not in ('HermitageSlinger','Attendant04'):
        open_sheet(g,silk if name=='HermitageShield' else thread,
            [[last(t,u) for t in ts]for u in np.linspace(.0,1.,21)])
        for u in (.0,.08,.187,.784,.936,1.):
            g.wire(gold if u in (.08,.936) else lining,[last(t,u)for t in ts],
                   .0016 if u in (.0,1.) else .00087,7)
    # Tie the end back over the ear and fold the two short tails separately.
    knot=band(1,side*ear,.39)
    g.oval(lining,knot,[.02,.018,.024],16,9)
    for j in (-1,0,1):
        def twist(t):
            return knot+[side*(.023*cos(t)+.001*j),.014*sin(t)-.007*j,.012*sin(t)+.009*j]
        arc(g,silk if j else thread,[twist(t) for t in np.linspace(-1.7,1.72,14)],
            [.004,.009,.006,.004],12,19)
        g.wire(lining,[twist(t)+[.006*side,.002,-.003] for t in np.linspace(-1.36,1.26,23)],.0017)
    for j in range(2):
        def tail(x,v):
            ang=.114*j
            return knot+np.array([side*(.006+.013*sin(pi*v)+.007*x+.009*v*j+.007*sin(4.*x+2.*v)*v),
                (.083+.052*j+.021*sin(phase*3.))*(-v)+.01*v*x+.007*sin(pi*x),
                (.034*x-.083-.014*j)*v+.018*sin(pi*v)+ang*v*.14])
        open_sheet(g,silk if j else thread,[[tail(x,v)for x in np.linspace(-1.,1.,13)]
                   for v in np.linspace(0.,1.,23)])
        for x in (-1.,1.):
            g.wire(lining,[tail(x,v)for v in np.linspace(0.,1.,23)],.00173)
        for v in (.91,.979):
            g.wire(gold,[tail(x,v)for x in np.linspace(-1.,1.,13)],.00146)
    if name in ('HermitageSlinger','Attendant04'):
        jewel=band(1,-side*(.206+.109*phase),.47)
    else:
        jewel=last(-side*.219,.491)
    jewel[2]+=.0028
    badge(g,mats,jewel,.021 if name=='BannerBearer' else .016,'lotus',False)


def brush(g,name,mats,red,dark):
    old,gold,light,gem,strap,thread=mats
    captain=name=='RakshasaCaptain'
    # Keep the roots together at the socket, then rake the fibres clear
    # of the narrow peak and let them break into separate ends at the back.
    for i in range(31):
        v=i/15.-1.
        u=sin(i*4.31)
        rake=(.042 if captain else .023)*(1.-v*v)
        x=.054*v
        arc(g,red if i%4 else dark,[
            [.26*x,.241,-.006],[.62*x,.286+.009*u,-.013],
            [x,.309+rake+.003*u,-.057+.027*v*v],
            [1.08*x,.29+rake+.007*u,-.129+.018*u],
            [.93*x,.253+.029*u,-.157-.041*(1.-v*v)],
            [.51*x+.014*sin(7.*v),.208+.029*u,-.204+.02*u]],
            [.004,.0072,.0069,.0048,.0038,.00011],7,27)
    for i in range(5):
        g.oval(gold if i%2 else old,[0,.252+.0058*i,-.009],[.029,.005,.039],17,9)
    g.oval(gem,[0,.266,.029],[.006,.011,.007],16,10)


def sentinel(g,name,point,mats,plate,dark):
    old,gold,light,gem,strap,edge=mats
    if name=='PalaceGuard':
        # Visible above the shoulders of the close file.
        for j in range(15):
            w=(j-7.)/7.
            p=point(w*.173,.817,.001)
            arc(g,plate if j%2 else dark,
                [p,p+[.008*w,.049,-.012],p+[.046*w,.082-.031*w*w,-.097],
                 p+[.028*w,.039-.033*w*w,-.18],p+[.029*w,-.054,-.234+.016*w]],
                [.0039,.0094,.0068,.00021],8,28)
        for i in range(6):
            g.oval(old if i%2 else gold,[.0,.232+.0037*i,-.017],[.022,.004,.031],16,9)
    if name in ('GateSentry','Footman01','Footman02','Footman03'):
        # Stamped copper eyebrows. The tiny notches mark his place in the file.
        slot={'GateSentry':4,'Footman01':1,'Footman02':2,'Footman03':3}[name]
        for side in (-1.,1.):
            for i in range(slot):
                a=side*(.347+.172*i)
                arc(g,old,[point(a+side*.139*t,.135+t*.343,.0036) for t in np.linspace(.0,1.,11)],
                    [.003,.007,.0003],8,14)
                g.oval(gem,point(a+side*.063,.202,.009),[.003,.0049,.003],10,6)
            for j in range(2):
                path=[point(side*(.145+1.213*u),.163+j*.046+.136*sin(u*pi),.0046)
                      for u in np.linspace(.0,1.,37)]
                g.wire(light if j else old,path,.0016 if j else .0033)
